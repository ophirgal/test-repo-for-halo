# Structure — Claims list CSV export

## What changes
- After this story, a claims-team member can download the claims list as a CSV file with exactly three columns, in this order: `claim_id`, `amount_ils`, `opened_at_utc`, and an English header row (columns.png).
- Screens added: none (the download is a browser file save, not a screen).
- Screens changed: `Claims list` gets an "Export CSV" control.
- Screens that only show the change in the components they have today: none. Every other screen stays as it is today; none is on this journey.
- Devices: desktop, landscape, 1280×800

## Personas
- **Claims-team member**: needs the claims list as a file for use outside the product. Pain point today: the list cannot be exported, so the data has to be copied by hand.

## User interaction
```mermaid
flowchart LR
    A[Claims list] -->|Clicks Export CSV, file downloads| A
```

The download completes on the same screen: the browser saves `claims.csv`, and the user stays on `Claims list`. While the file is prepared, or if it fails, the screen shows that as a state (see below).

## Screen inventory
| screen | purpose | main elements | states | based on |
|---|---|---|---|---|
| Claims list | browse claims; export them as CSV | "Export CSV" button in the list header; inline error message | default, exporting (button busy, disabled), error (export failed, retry), empty (no claims, button disabled) | not found |

## Open branches
- **Where is the claims list today?** No checkout holds a claims screen and columns.png shows only the columns, so the row is `not found`; if a screenshot comes later, the design gets rebuilt from it. Following the standing instruction not to ask, the document assumes a plain list page with a header where the button goes.
- **What does the export cover: all claims or the current filtered view?** The story says "the claims list", so the export covers every row the list shows now, which is the simplest reading.
- **Which devices?** There is no claims screen to read a layout from, so the document uses the default `desktop, landscape, 1280×800`, which fits a back-office team tool.
- **What is the file called, and how are values formatted?** The document assumes `claims.csv`. Only the three columns, their order and the English header are fixed. The amount and timestamp formats are left to implementation.
- **What happens when there are no claims?** The document assumes the button is disabled, rather than downloading a file with only the header, so the user doesn't get an empty file.
