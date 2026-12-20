# Structure — Single-page logo designer

## What changes
- After this story a non-designer can start from a template, edit a logo made of text and one icon from a built-in set, and download it as SVG and PNG, all on one page.
- Screens added: `Template picker`, `Logo editor`.
- Existing screens changed: none.
- Existing screens that only show the change: none. No other screen exists for this tool, so nothing else is affected.

System type: customer -- designer's answers: "Non-designers, start from templates" and "Desktop first, usable on mobile". It is a public, self-service tool with a phone layout and no staff sign-in.
Devices: desktop, landscape, 1280×800 (m); tablet, portrait, 768×1024 (s); phone, portrait, 360×800 (xs)

## Breakpoints
| breakpoint | range | columns | gutter | margin | drawn as |
| --- | --- | --- | --- | --- | --- |
| xs | 360-599 | 4 | 16 | 16 | phone |
| s | 600-1023 | 8 | 16 | 24 | tablet |
| m | 1024-1439 | 12 | 24 | 32 | desktop |
| l | 1440-1919 | 12 | 24 | 48 | none |
| xl | 1920+ | 12 | 32 | 64 | none |

## Personas
- **Non-designer making a logo**: someone who needs a simple logo for a small project or business. They have no design skills and no design software, and don't want to start from a blank canvas. They need a good-looking starting point, a few plain controls whose effect they see straight away, and files they can use (SVG, PNG) without making an account.

## User interaction
```mermaid
flowchart LR
    TP[Template picker] -->|picks a template| LE[Logo editor]
    LE -->|edits name, tagline, icon, font, colours| LE
    LE -->|chooses Change template| TP
    LE -->|downloads SVG or PNG| DL([File saved by the browser])
```

## Screen inventory
| screen | purpose | main elements | states | based on |
| --- | --- | --- | --- | --- |
| Template picker | choose a starting layout | page title, grid of template cards (preview, name), brand-name field shown in the previews | default, confirm replace (when returning with edits) | new |
| Logo editor | edit the logo and export it | live preview canvas; side panel: brand name, tagline, icon picker (built-in set, search), font select, text and icon colours, background colour, layout (icon left / above / none), size slider; Change template; Download SVG, Download PNG | default, icon picker open, icon search empty, empty name (placeholder preview), export error | new |

## Open branches
- **Picker as its own view or an overlay?** This document treats the template picker as the page's first view, and "Change template" brings the user back to it. That keeps the single page to two clear views.
- **What carries over when the template changes?** Assumed: the brand name and tagline carry over, while icon, font and colours reset to the new template's defaults. A confirmation is shown when there are edits that would be lost.
- **PNG size options?** Assumed: one fixed PNG export at 1024 px wide with a transparent background, to keep the panel small. Other sizes can wait for a later story.
- **Work kept between visits?** Assumed: no. Following your answer, nothing is saved, so a reload starts again from the template picker.
- **How many templates and icons?** Assumed: about 8 templates and a built-in set of about 50 icons, searchable by name. The exact sets are content to decide before development.
