# Implementation handoff

The shared markup and theme behavior live in `template.html`; color and reading styles live in `style.css`. Build with `make` to update the generated pages, the stylesheet, and its versioned URLs under `public/`.

Prefer the system theme until the reader makes a choice. The old theme key stored reversed labels, so translate those values when reading it. Write new choices to `color-theme`. Test the header, code blocks, tables, and focus order in both themes and at 320px.
