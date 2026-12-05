# suckless-pandoc-site

Minimal personal website inspired by **suckless.org**.

- Static HTML
- Pandoc + Makefile
- Readable without JavaScript
- Light and dark themes with a blue accent
- Follows the system theme until the reader chooses one

## Requirements

- pandoc
- make

## Build

```bash
make

```

Output is generated in `public/`.

## Deploy

### Vercel

Run `make` locally and commit the updated `public/` files with the source changes. Vercel serves the committed `public/` directory directly.

### GitHub Pages

* Set Pages source to `public/`
* Add a `CNAME` file if using a custom domain

## Philosophy

* Write content, not configuration
* Prefer boring tools
* HTML should be readable without CSS

This repo is meant to last.
