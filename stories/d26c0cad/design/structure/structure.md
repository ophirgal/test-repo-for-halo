# Structure — Dog drawing page (d26c0cad)

## What changes

- After this story, a visitor can open a page that shows a drawing of a dog. No such page exists today.
- Screens added: `Dog page`, a new static page at `/dog` (decided, see Open branches).
- Existing screens changed: none. Screens removed: none.
- Existing screens that only show the change in their current components: none. Every other screen (`Greeting page` at `/`, `Jungle page`, `Guestbook`, `Not found`) stays as it is today.
System type: existing -- serve.py: "Serves two fixed pages: docs/index.html at / and docs/jungle.html at /jungle". The new page joins this static site.
Devices: desktop, landscape, 1440×900; phone, portrait, 375×812

## Personas

- **Visitor**: anyone who opens the site in a browser on a computer or a phone, with no login (same audience as the jungle page, HALO-92). Wants to see the dog drawing at a glance. Pain points: a drawing that gets cut off or makes the page scroll sideways on a phone.
- **Product owner**: asked for "something with a drawing of a dog" and gave no more detail. Needs to see the drawing on both devices before it is built. Pain point: the request is open, so the result may not match what they pictured.

## User interaction

```mermaid
flowchart TD
    Entry(["Visitor's browser"]) -- "opens /dog" --> Dog["Dog page"]
    Entry -- "opens / (unchanged)" --> Home(["Greeting page"])
    Entry -- "opens any other unknown address" --> NF(["Not found"])
    Dog -- "only looks; nothing to click" --> End(["Visitor leaves"])
```

## Screen inventory

| screen | purpose | main elements | states | based on |
| --- | --- | --- | --- | --- |
| Dog page | show a friendly drawing of a dog | original dog drawing as inline SVG, centred; short heading above it; browser tab title with "Dog"; no links, buttons or forms | default | new |

## Open branches

1. **Where does the dog go?** The ticket gives only the title. The document assumes a new static page at `/dog`, because it leaves every existing page untouched. The jungle page's approved design rules out animals (HALO-92, AC 4), so the dog does not go there.
2. **What does the drawing look like?** The document assumes one original, flat-colour cartoon dog (a sitting dog, front view) as inline SVG, with no photo or animation. This keeps the page self-contained, like the jungle page.
3. **Heading text.** The document assumes a short heading, "Woof!", above the drawing, and the page title "Dog". This gives the page a clear title without adding content the ticket did not ask for.
4. **Links to the page.** The document assumes no link to `/dog` from other pages, so `/` and `/jungle` stay as they are. The page is reached by its address only, the same way as `/jungle`.

Decisions above were made without asking, as the standing product memory "agents-decide-without-asking" instructs.
