# Structure — QA-20261216-S4 guestbook entry screen

## What changes
- New for the user: sign a guestbook entry with their name, next to the message.
- Screens added: none.
- Screens changed: `Guestbook` — the form gains a name field; each entry shows its author's name.
- Screens that only show the change in their components: none. Every other screen stays as it is today.
- Removed: none.

Devices: desktop, landscape, 1280×800

## Personas
- **Visitor** — someone on the local site who wants to leave a short note. Today their message is anonymous; they need a way to say who wrote it, without the form getting harder to fill.
- **Reader** — someone opening `/guestbook` to read the latest notes. Today they cannot tell who wrote what.

## User interaction
```mermaid
flowchart LR
  G[Guestbook]
  G -- "types name + message, presses Send: saved" --> G
  G -- "presses Send: empty or too-long input" --> G
```

## Screen inventory
| screen | purpose | main elements | states | based on |
|---|---|---|---|---|
| Guestbook | sign and read the guestbook | name field (label, input) above the message row; author name on each entry in the list | default; name error; message error (with name kept) | test-repo-for-halo-7ad879b52d/guestbook/page.py |

## Open branches
- **Is the name required?** Assumed required, 1–50 characters on one line, reusing the message's empty/too-long error pattern; the story names the field without saying it is optional.
- **Name on old entries?** Entries saved before this change have no name; assumed they show "Anonymous" so the list stays even.
- **Button label?** The story says "submit button"; assumed it keeps today's `Send` label, as only the wording would differ.
- **Devices?** The guestbook names no device or viewport, and its one `max-width: 30rem` rule only narrows the list for a small window; assumed the default desktop 1280×800, no phone layout.
