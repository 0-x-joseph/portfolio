# Portfolio typography

The home page and project lists should be easy to scan, and long posts such as the CineBox write-up should be comfortable to read. Use a clear distinction between the headings that orient readers, the prose they read, and the code they inspect.

| Role | Family | Size | Weight | Line height |
| --- | --- | --- | --- | --- |
| Page title | IBM Plex Sans | 1.875–2.75rem, fluid | 600 | 1.2 |
| Section heading (`h2`) | IBM Plex Sans | 1.5rem | 600 | 1.2 |
| Subheading (`h3`) | IBM Plex Sans | 1.25rem | 600 | 1.2 |
| Smaller headings (`h4`–`h6`) | IBM Plex Sans | 1.125rem / 1rem | 600 | 1.2 |
| Prose and lists | Source Serif 4 | 1.0625–1.125rem, fluid | 400; 700 for emphasis | 1.7 |
| Navigation and theme control | IBM Plex Sans | 0.9375rem | 500 | Inherited |
| Footer | IBM Plex Sans | 0.9375rem | 400 | Inherited |
| Inline code and code blocks | System monospace | 0.875em | Inherited | Inherited |

Keep 1rem side gutters at mobile widths and let long titles wrap across the full reading column below the navigation. Keep the theme control label on one line with a minimum 44×44px hit area. Center the reading column, header, and footer together, and let the width limit grow from `74ch` to `96ch` on wider screens. Keep long code lines scrollable within their blocks. Use the same type roles in both themes.

Serve Latin WOFF2 assets locally with their OFL notices. Use `font-display: swap` so text appears immediately in Georgia or the system sans if the custom faces are delayed or unavailable. Characters outside the bundled subsets can fall back to system fonts.
