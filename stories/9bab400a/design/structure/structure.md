# Structure — Send a greeting card (9bab400a)

## What changes
- After this story a visitor can write a greeting card and send it to someone; the site has no way to do this today.
- Screens added: `Greeting card` (write and send) and `Card sent` (confirmation).
- Existing screens changed: none. Removed: none. Existing screens that only show the change in their current components: none.
- Every other screen stays as it is today; `Home page` is drawn rounded where the journey leaves to it.
System type: existing -- the card screen joins the public site `serve.py` serves today (`/` from `docs/index.html`, `/jungle` from `docs/jungle.html`, `/guestbook` from `guestbook/page.py`)
Devices: desktop, landscape, 1280×800; phone, portrait, 375×667

## Personas
- **Sender (site visitor)**: anyone who opens the site, no sign-in, as on `/guestbook`. Wants to write a short greeting and send it with little effort; needs to know at once when an entry is wrong or the card did not go out, without losing what they wrote.
- **Recipient**: the person the card is for. Receives it outside this site, so has no screen here; needs the sender's name and the message to be clear.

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
| Greeting card | write a card and send it | heading; card preview (one fixed design, shows the entries after a submit); To name field; recipient email field; message field with limit hint; From name field; Send button | default; invalid input (message beside each wrong field, entries kept); send failed (message above the form, entries kept, Send retries) | new |
| Card sent | confirm the card went out | heading "Card sent"; recipient name and email; copy of the sent card; Send another card button; Back to the site link | default | new |

## Open branches
1. **Delivery.** How does the card reach the recipient? Assumed: by email to an address the sender types, the simplest way to reach someone outside the site; a shareable link instead would drop the email field and add a screen where the recipient opens the card.
2. **Card design.** Should the sender pick a design? Assumed: one fixed design, no picker, since the story asks only to send a card.
3. **Field rules.** Assumed: every field required, message capped at 500 characters, checked on Send by the server as the guestbook checks its message (the site's pages carry no script); so the preview and counter update on submit, not as the visitor types.
4. **Entry point.** Assumed: the screen has its own address (`/card`) and no link is added to `Home page`, so it stays as it is; adding a link would make `Home page` a changed screen with its own row.
5. **Devices.** Assumed: desktop at the 1280×800 default (the site names no desktop viewport) and phone at 375×667, the reference phone width the site's smoke test and the KAN-8 manual check use.
