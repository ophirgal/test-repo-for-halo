# Structure — Greeting settings

## What changes

- After this story the user can change the name the greeting addresses and pick a greeting style, then save both; today the greeting is fixed to "Hello World".
- Screens the story adds: **Greeting settings**.
- Existing screens it changes: none. Removed: none.
- Existing screens that only show the change in the components they have today: **Greeting page** (`/`), whose heading shows the saved name in the saved style.
- Every other screen (Jungle page, Guestbook, Not found) stays as it is today.

System type: existing -- the new screen joins the Hello World site served by `serve.py` (`docs/index.html` at `/`, `docs/jungle.html` at `/jungle`, the guestbook page)
Devices: desktop, landscape, 1440×900; phone, portrait, 375×844

## Personas

- **Site visitor (the story's "user")** — wants the greeting to address them by their own name and in a tone they like; today the greeting always says "Hello World" and offers no way to change it.

## User interaction

```mermaid
flowchart LR
    Greeting(["Greeting page"]) -- "opens the settings address" --> Settings["Greeting settings"]
    Settings -- "edits name, picks a style, presses Save" --> Settings
    Settings -- "after a successful save, follows the link back" --> Greeting
```

## Screen inventory

| screen | purpose | main elements | states | based on |
| --- | --- | --- | --- | --- |
| Greeting settings | change the greeting name and style | page heading "Greeting settings"; labelled name text field; style picker (radio group); Save button; inline message slot; link back to the greeting | default; loading (saving, Save disabled); error (name invalid); error (save failed); saved (confirmation message) | new |

## Open branches

- **How the user reaches the screen.** The document assumes the screen has its own fixed address (for example `/settings`) and the Greeting page gets no new link, so the existing page stays untouched; a "Settings" link on the Greeting page would make it a changed screen.
- **Which styles the picker offers.** The document assumes three styles, shown as a radio group because the list is short: Friendly ("Hello, {name}!"), Formal ("Good day, {name}."), Casual ("Hey {name}"); the story names no styles.
- **Name rules.** The document assumes the name is required, trimmed, and at most 40 characters, with the error shown beside the field; the story sets no limit.
- **After Save.** The document assumes Save keeps the user on the screen with a "Saved" confirmation and the link back to the greeting, rather than redirecting at once, so the user sees the save succeeded.
- **Whose settings.** The document assumes one shared greeting for the site, since the product has no sign-in; per-person settings would need accounts the product does not have.
