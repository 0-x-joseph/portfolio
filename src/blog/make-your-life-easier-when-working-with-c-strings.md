% How to Make Your Life Easier When Dealing with Strings in C

If you've written any real C, you know the pain: `strlen` walks the whole string every time, `strcat` can silently overflow your buffer, and every time a string grows you're back to `malloc`, copy, `free`, and hoping you got the `+ 1` for the null terminator right.

There's a better way, and it's been battle-tested inside one of the most widely used databases in the world.

## Overview

**SDS (Simple Dynamic Strings)** is a small string library written by Salvatore Sanfilippo, the creator of Redis. It started as his personal helper for everyday C programming, then moved into Redis, where it is used everywhere: keys, values, client buffers, and the cluster message bus. It was later extracted as a standalone library.

SDS gives you heap-allocated strings that are:

- **Simple to use**: concatenate, trim, slice, and compare with one function call each
- **Binary safe**: a string can contain `\0` bytes in the middle
- **Fast**: getting the length is O(1), and appending is amortized O(1)
- **Compatible with normal C strings**: you can pass an SDS string straight to `printf`, `write`, or any function that takes a `char *`

In this post I'll explain how SDS works under the hood, show how to use it, and walk through how I made it compliant with 42's Norminette so students can use it in their projects: [42SDS on GitHub](https://github.com/0-x-joseph/42sds).

## Architecture

### The trick: a header hidden before the pointer

Most string libraries wrap the buffer in a struct:

```c
struct string {
    char   *buf;
    size_t len;
};
```

This works, but now you have two allocations, and you can't pass the string to `printf` without writing `str->buf`.

SDS does something smarter. It makes **one allocation**, puts a small header at the start of it, and returns a pointer to the bytes **right after the header**:

```
+------------------+-------------------------------+------+
| Header           | String bytes ...              | \0   |
| (len, alloc)     |                               |      |
+------------------+-------------------------------+------+
                   ^
                   `-- pointer returned to you (t_sds)
```

To the rest of your program, an SDS string is just a `char *`. That's literally the type:

```c
typedef char *	t_sds;
```

But SDS knows that a header is sitting just before the pointer. In 42SDS the header looks like this:

```c
typedef struct s_sdshdr
{
	uint64_t	len;	/* bytes currently used */
	uint64_t	alloc;	/* bytes allocated for the string (excluding header and \0) */
	char		buf[];	/* the string itself (flexible array member) */
}	t_sdshdr;
```

To reach the header from a string, SDS just steps back by the size of the header:

```c
size_t	sdslen(t_sds s)
{
	t_sdshdr	*sh;

	sh = (t_sdshdr *)(void *)(s - sizeof(t_sdshdr));
	return (sh->len);
}
```

That one line of pointer arithmetic is the whole secret. Everything else follows from it.

### What the header buys you

- **O(1) length**: `sdslen` reads `len` from the header instead of scanning for `\0` like `strlen` does.
- **Binary safety**: since the length is stored, a `\0` in the middle of the data doesn't end the string. You can store raw network packets or file contents.
- **Free space tracking**: `alloc - len` tells SDS how much room is left (`sdsavail`), so it can append without reallocating.
- **Single allocation**: the header and data live in the same block, which is better for cache locality and means one `malloc` and one `free`.

### Still a normal C string

SDS **always** keeps a `\0` after the last byte, even though it doesn't need it to know the length. That's what lets you use an SDS string anywhere a C string is expected, for reading:

```c
printf("%s\n", s);      /* works */
write(1, s, sdslen(s));  /* works, and binary safe */
s[0] = 'h';              /* direct indexing works too */
```

### Growing without pain

When you append, SDS calls `sds_make_room_for`. If there's already enough free space, it does nothing. Otherwise it allocates a bigger block using a **preallocation policy**:

- If the new length is **under 1 MB**, it allocates **double** what's needed.
- If it's **over 1 MB**, it adds **1 MB** of extra space.

```c
if (newlen <= SDS_MAX_PREALLOC)	/* 1 MB */
	newlen *= 2;
else
	newlen += SDS_MAX_PREALLOC;
```

This means that if you append to a string in a loop, most appends don't allocate at all, which makes appending amortized O(1).

Shrinking works the other way: `sdstrim`, `sdsrange`, and `sdsclear` modify the string **in place** and keep the buffer. The freed bytes become available space for the next append. If you really want the memory back, call `sds_remove_free_space`.

### How the original Redis version differs

The original SDS goes one step further: it has **five header types** (`sdshdr5`, `sdshdr8`, `sdshdr16`, `sdshdr32`, `sdshdr64`) and picks the smallest one that fits the string. A short string gets a 3-byte header instead of 17. A one-byte `flags` field sitting right before the string (`s[-1]`) tells SDS which header type it's looking at.

42SDS uses a single 16-byte header. It costs a few more bytes per string, but the code is much simpler, and it removes the `switch` on the header type that Norminette doesn't allow (more on that below).

## Example

Let's see SDS in action. Every example below compiles and runs against 42SDS.

### Creating and concatenating

```c
#include <stdio.h>
#include "sds.h"

int	main(void)
{
	t_sds	s;

	s = sdsnew("Hello");
	s = sdscat(s, ", ");
	s = sdscat(s, "1337!");
	printf("%s (len = %zu)\n", s, sdslen(s));
	sdsfree(s);
	return (0);
}
```

```
Hello, 1337! (len = 12)
```

Note the pattern `s = sdscat(s, ...)`. Any function that might need more room can return a **new pointer**, so you always assign the result back. Forgetting this is the most common SDS bug.

### Binary safety

```c
t_sds	s;

s = sdsnewlen("A\0B", 3);
printf("sdslen = %zu, printed as \"%s\"\n", sdslen(s), s);
sdsfree(s);
```

```
sdslen = 3, printed as "A"
```

SDS knows the string is 3 bytes long. `printf` stops at the first `\0` because it treats it as a C string, which is exactly what you'd expect.

### Trimming, slicing, and joining

This is the kind of code you write all the time in a shell project like minishell:

```c
t_sds	line;
t_sds	cmd;
char	*words[3] = {"ls", "-la", "/tmp"};

line = sdsnew("   echo hello world  \n");
line = sdstrim(line, " \n");	/* [echo hello world] */
sdsrange(line, 5, -1);		/* [hello world]      */
sdstoupper(line);		/* [HELLO WORLD]      */
cmd = sdsjoin(words, 3, " ");	/* [ls -la /tmp]      */
sdsfree(line);
sdsfree(cmd);
```

- `sdstrim` removes any characters from the set at both ends.
- `sdsrange` keeps the characters from index `start` to `end`, inclusive. Negative indexes count from the end, so `-1` is the last character.
- `sdsjoin` builds one string from an array, with a separator between each element.

All of these work in place, without allocating a new string.

### Reading a whole file with no intermediate buffer

This is where SDS really shines. With `sds_make_room_for` and `sds_incr_len`, you can let `read` write directly into the string's free space:

```c
#define CHUNK 4096

t_sds	read_file(int fd)
{
	t_sds	buf;
	size_t	oldlen;
	ssize_t	nread;

	buf = sdsempty();
	while (buf)
	{
		oldlen = sdslen(buf);
		buf = sds_make_room_for(buf, CHUNK);	/* guarantee CHUNK free bytes */
		if (!buf)
			return (NULL);
		nread = read(fd, buf + oldlen, CHUNK);	/* write right after the data */
		if (nread <= 0)
			break ;
		sds_incr_len(buf, nread);		/* tell SDS the string grew */
	}
	return (buf);
}
```

No temporary buffer, no manual `strjoin`, no leaks if you forget a `free` in the middle. Compare that to the usual get_next_line juggling.

### Cheat sheet

| Function | What it does |
| --- | --- |
| `sdsnew(str)` / `sdsnewlen(ptr, len)` | Create from a C string / from raw bytes |
| `sdsempty()` / `sdsdup(s)` | Create an empty string / copy one |
| `sdsfree(s)` | Free a string (safe with `NULL`) |
| `sdslen(s)` / `sdsavail(s)` | Length / free space, both O(1) |
| `sdscat(s, str)` / `sdscatlen(s, ptr, len)` / `sdscatsds(s, t)` | Append |
| `sdscpy(s, str)` | Replace the content, reusing the buffer when possible |
| `sdstrim(s, cset)` / `sdsrange(s, start, end)` | Trim / keep a slice, in place |
| `sdstoupper(s)` / `sdstolower(s)` | Change case in place |
| `sdscmp(s1, s2)` | Binary-safe compare |
| `sdsjoin(argv, argc, sep)` | Join an array of C strings |
| `sdsclear(s)` | Make empty but keep the buffer |
| `sds_make_room_for(s, n)` / `sds_incr_len(s, n)` | Reserve space / commit bytes written into it |

## Pros

- **Fewer bugs**: no manual length math, no forgotten `+ 1` for the null terminator, no overflowing `strcat`.
- **Fast length**: O(1) instead of scanning the whole string.
- **Fast appends**: preallocation makes most appends free of allocation.
- **Binary safe**: works for text, network data, and file contents alike.
- **Works with existing code**: an SDS string is a `char *`, so `printf`, `write`, and `s[i]` just work.
- **One allocation per string**: better cache locality and simpler memory management.

## Cons

- **You must reassign**: `s = sdscat(s, ...)`. Forget it once and you're using a freed pointer.
- **Shared pointers are dangerous**: if two variables point to the same SDS string and one of them grows it, the other now points to freed memory.
- **Never use `free()`**: the pointer you hold is not the start of the allocation. Always use `sdsfree()`.
- **Editing the buffer by hand breaks the length**: if you write a `\0` into the middle with `s[2] = '\0'`, `sdslen` still returns the old length until you call `sdsupdatelen(s)`.
- **Memory overhead**: every string carries a 16-byte header in 42SDS, plus preallocated free space.
- **Every growth copies (42SDS only)**: since `realloc` isn't allowed at 42, growing always allocates a new block and copies, while `realloc` can sometimes grow a block in place.

## Making SDS 42 compliant

At 42, all code must pass **Norminette**, a style checker with strict rules. Among other things:

- **No function-like macros**: `#define` is only allowed for constants.
- **Functions are limited to 25 lines**, 4 parameters, and 5 local variables.
- **At most 5 functions per file.**
- **No `for`, `switch`, `do...while`, or `goto`.**
- **Declarations and assignments go on separate lines**, at the top of the function.
- **Strict naming**: snake_case, `t_` for typedefs, `s_` for structs.

On top of that, most 42 projects restrict which libc functions you can call. `realloc` and the `printf` family are usually off limits, and you're expected to use your own **libft**.

The original SDS breaks almost every one of these rules. Here's what I changed, without changing how the library behaves.

### 1. Macros became small functions

The original SDS reaches the header through function-like macros using token pasting:

```c
#define SDS_HDR_VAR(T,s) struct sdshdr##T *sh = (void*)((s)-(sizeof(struct sdshdr##T)));
#define SDS_HDR(T,s) ((struct sdshdr##T *)((s)-(sizeof(struct sdshdr##T))))
```

Norminette doesn't allow these, so I replaced them with small accessor functions that do the pointer arithmetic explicitly: `sdslen`, `sdsavail`, `sdsalloc`, `sdssetlen`, `sdsinclen`, and `sdssetalloc`.

```c
size_t	sdsavail(t_sds s)
{
	t_sdshdr	*sh;

	sh = (t_sdshdr *)(void *)(s - sizeof(t_sdshdr));
	return (sh->alloc - sh->len);
}
```

These functions are tiny, so when you compile with optimization (`-O2`, plus `-flto` to optimize across files) the compiler can inline them and you don't pay for the function calls.

### 2. One header instead of five

The five header types depend on `switch` statements over the `flags` byte, plus macros to generate code for each type. I kept a single 64-bit header, which removed the need for both and made every function shorter and easier to read.

### 3. No `realloc`

`sds_make_room_for` and `sds_remove_free_space` originally use `realloc`. I rewrote them with `malloc`, `ft_memcpy`, and `sdsfree`:

```c
newsh = malloc(newlen + hdrlen + 1);
if (!newsh)
	return (sdsfree(s), NULL);
ft_memcpy(newsh + hdrlen, s, len + 1);
sdsfree(s);
s = (char *)(newsh + sizeof(t_sdshdr));
```

### 4. Respecting the 25-line and 5-function limits

Long functions were split into `static` helpers. For example, the growth calculation moved out of `sds_make_room_for` into `_sds_make_room_for_len`, and the index normalization in `sdsrange` moved into `_sdsrange_newlen`. Most functions now live in their own file.

### 5. Norm-friendly names and types

- `sds` became `t_sds`, and the header struct became `s_sdshdr` / `t_sdshdr`.
- camelCase functions became snake_case: `sdsMakeRoomFor` → `sds_make_room_for`, `sdsIncrLen` → `sds_incr_len`, `sdsRemoveFreeSpace` → `sds_remove_free_space`.
- libc calls (`memcpy`, `memmove`, `memcmp`, `strchr`) were replaced with their libft versions.

### 6. Removing what 42 projects can't use

Functions built on varargs and the `printf` family (`sdscatprintf`, `sdscatfmt`), along with a few others not needed in typical 42 projects (`sdssplitargs`, `sdscatrepr`, `sdsfromlonglong`), were removed to keep the library small and compliant.

## Wrapping up

SDS shows how much a good design can simplify C: one hidden header turns `char *` into a string that knows its length, grows on its own, and still works with every C function you already use. If you're at 42 and tired of writing `ft_strjoin` and freeing in every corner, give [42SDS](https://github.com/0-x-joseph/42sds) a try, and check that your project's rules allow external libraries first.

**Further reading**

- [SDS on GitHub](https://github.com/antirez/sds), the original library and its excellent README
- [42SDS on GitHub](https://github.com/0-x-joseph/42sds)
