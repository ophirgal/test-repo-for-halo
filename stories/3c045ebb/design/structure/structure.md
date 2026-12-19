# Structure — Greeting card screen (3c045ebb)

## What changes
- After this story a visitor can write a greeting card and send it to someone. Today the site has no way to do this.
- Screens added: `Greeting card` (write and send) and `Card sent` (confirmation).
- Existing screens changed: none. Removed: none. Existing screens that only show the change in their current components: none.
- Every other screen stays as it is today. `Home page` is drawn rounded where the journey leaves to it.
System type: existing -- the card screen joins the public site that `serve.py` serves (`/` in `docs/index.html`, `/jungle` in `docs/jungle.html`, `/guestbook` in `guestbook/page.py`)
Devices: desktop, landscape, 1440×800; phone, portrait, 375×844

## Personas
- **Sender (site visitor)**: anyone who opens the site, with no sign-in, like `/guestbook`. Wants to write a short personal greeting, see how the card will look, and send it without much effort. Needs to know right away when an entry is wrong or the card didn't go out, and not lose what they wrote.
- **Recipient**: the person the card is for. They see the card where it is delivered, not on a screen of this site, so they have no row here. They need the sender's name and the message to be clear.

## User interaction

```mermaid
flowchart LR
    GC[Greeting card] -- "Send (entries valid, card sent)" --> CS[Card sent]
    CS -- "Send another card" --> GC
    CS -- "Back to the site" --> Home([Home page])
```

## Screen inventory

| screen | purpose | main elements | states | based on |
| --- | --- | --- | --- | --- |
| Greeting card | write a card and send it | heading; card preview (one fixed design) that updates as the visitor types; To name field; recipient email field; message field with character counter; From name field; Send button | default; invalid input (message beside each field, entries kept); sending (Send disabled, progress shown); send failed (message above the form, entries kept, Send retries) | new |
| Card sent | confirm the card went out | heading "Card sent"; recipient name and email; small copy of the sent card; Send another card button; Back to the site link | default | new |

## Open branches
1. **How the card is delivered.** The site sends nothing today. This document assumes email to the recipient's address because it's the simplest way to reach someone outside the site, so the recipient email is required. If you'd rather use a shareable link, that field would go away and `Card sent` would show the link instead.
2. **Card designs.** This document assumes one fixed card design with no picker, because the story asks only for sending a card. If you want a choice of designs, a design picker would be added to `Greeting card`.
3. **Field limits.** This document assumes every field is required and the message is capped at 500 characters, checked when the visitor presses Send, in the same way as the guestbook's empty and too-long messages. A different cap only changes the counter and the error wording.
4. **Entry point.** This document assumes the screen has its own address (`/card`) and the home page gets no link, so `Home page` stays as it is. Adding a link would make `Home page` a changed screen with its own row.
