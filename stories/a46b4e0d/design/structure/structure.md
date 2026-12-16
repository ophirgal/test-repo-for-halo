# Structure — QA-20261216-S4 guestbook entry screen

## What changes
- After this story a visitor can sign the guestbook with their name, or leave it empty and show as "Anonymous".
- Screens added: none.
- Screens changed: `Guestbook` (`/guestbook`) — the form gains an optional `Name` field above the message field; each entry shows its name.
- Screens that only show the change in their components: none. Every other screen stays as it is today.
- Devices: desktop, landscape, 1280×800

## Personas
- **Visitor** — wants to leave a short note and, if they like, be recognised by it; today every entry is anonymous, with no way to say who wrote it.

## User interaction
```mermaid
flowchart LR
  Guestbook[Guestbook]
  Guestbook -->|presses Send, name filled or empty: message valid| Guestbook
  Guestbook -->|presses Send: message empty or too long| Guestbook
```

## Screen inventory
| screen | purpose | main elements | states | based on |
|---|---|---|---|---|
| Guestbook | sign the guestbook, read latest entries | new optional `Name` label and text field above `Your message`; name, or "Anonymous", on each entry in `Latest messages` | default, message error (name kept in field) | test-repo-for-halo-7ad879b52d/guestbook/page.py |

## Open branches
- Is the "entry screen" a new page or the existing `/guestbook` form? Assumed the existing page gains a name field: it already holds the message field, the submit button and the list, so a second page would duplicate it.
- How long may a name be? Assumed one line, up to 50 characters, enforced by the field itself so no name error state is needed (per the designer's change request).
- Where does the name show? Assumed before the message text on each entry; older entries saved without a name show "Anonymous", the same as an entry left empty.
- Devices: the product names no viewport and has no phone layout (its stylesheet only narrows the list for a small window), so the default desktop 1280×800 is assumed.
