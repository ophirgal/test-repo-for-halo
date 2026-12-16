# Structure — QA-20261216-S4 guestbook entry screen

## What changes
- After this story a visitor can sign the guestbook with their name as well as a message.
- Screens added: none.
- Screens changed: `Guestbook` (`/guestbook`) — the form gains a `Name` field above the message field; the `Send` button stays the submit.
- Screens that only show the change in their components: none. Every other screen stays as it is today.
- Devices: desktop, landscape, 1280×800

## Personas
- **Visitor** — wants to leave a short note and be recognised by it; today every entry is anonymous, with no way to say who wrote it.

## User interaction
```mermaid
flowchart LR
  Guestbook[Guestbook]
  Guestbook -->|types name and message, presses Send: valid| Guestbook
  Guestbook -->|presses Send: name or message invalid| Guestbook
```

## Screen inventory
| screen | purpose | main elements | states | based on |
|---|---|---|---|---|
| Guestbook | sign the guestbook, read latest entries | new `Name` label and text field above `Your message`; name shown on each entry in `Latest messages` | default, name error | test-repo-for-halo-7ad879b52d/guestbook/page.py |

## Open branches
- Is the "entry screen" a new page or the existing `/guestbook` form? Assumed the existing page gains a name field: it already holds the message field, the submit button and the list, so a second page would duplicate it.
- Is the name required, and how long may it be? Assumed required, one line, up to 50 characters, with an error in the same style as the message errors (`name error` state); an empty name could instead fall back to "Anonymous".
- Where does the name show? Assumed before the message text on each entry in `Latest messages`; older entries without a name show the message only.
- Devices: the product names no viewport and has no phone layout (its stylesheet only narrows the list for a small window), so the default desktop 1280×800 is assumed.
