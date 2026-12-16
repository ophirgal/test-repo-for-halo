# Structure — Dog drawing page (410511cf)

## What changes
- After this story a visitor can open a page that shows an original drawing of a dog; today the site has no such page.
- Adds: `Dog page` (new static page at `/dog`, same family as `/jungle`).
- Changes: none. Shows the change in its components only: none.
- Every other screen (`/` greeting, `/jungle`, `/guestbook`, Not found) stays as it is today.
System type: existing -- the site already serves static pages (`docs/index.html`, `docs/jungle.html`); the new page joins them.
Devices: desktop, landscape, 1440×900; phone, portrait, 375×812

## Personas
- **Product owner (approver)** — asked for "something with a drawing of a dog"; needs to see the page in both widths and approve it before it is built. Pain: the request is open to interpretation.
- **Page visitor** — anyone opening the page in a browser on a computer or phone; needs to see the whole dog at a glance, with no sideways scrolling on a phone.

## User interaction
```mermaid
flowchart LR
    Entry(["Visitor opens a site address"]) -- "/dog" --> Dog[Dog page]
    Entry -- "/ (unchanged)" --> Home(["Greeting page"])
    Entry -- "any other address" --> NF(["Not found"])
```

## Screen inventory
| screen | purpose | main elements | states | based on |
| --- | --- | --- | --- | --- |
| Dog page | show an original dog drawing | page heading; centred inline-SVG dog illustration; short caption | default | new |

## Open branches
- **What the page is.** The story names only "a drawing of a dog"; assumed one static page at `/dog` with an original inline-SVG dog and a short heading, following the `/jungle` pattern, since no goal or interaction is named.
- **Style of the drawing.** Assumed a friendly, flat cartoon dog (original, no known character), in a calm palette with heading contrast ≥ 3:1, matching the site's playful demo pages.
- **Interaction.** Assumed none (look only, like `/jungle`); no animation, sound or link from `/`, since the story asks for none.
