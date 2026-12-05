# Screen states

| Width | Layout |
| --- | --- |
| 320px | Single column with 16px side gutters. The header controls wrap if required; the title gets a full row. Code scrolls inside its block. |
| 768px | Same hierarchy with a wider reading measure. Navigation stays in one row when it fits. |
| 1024px and above | Keep the header, content, and footer aligned as their width limit grows from `74ch` to `96ch`. |

Read the utility bar, title, and content in that order. Main text, links, code, and table headers retain their roles in both themes. Keyboard focus adds an outline and reveals the skip link. Theme changes and anchor jumps are immediate.
