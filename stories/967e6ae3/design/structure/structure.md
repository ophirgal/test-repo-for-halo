# Structure — Virtual drum kit

## What changes
- New: anyone from the public can play drums in the browser. Tapping a pad or pressing its key plays that drum's sound right away.
- Screens added: `Drum kit`, a standalone page.
- Existing screens changed: none. Existing screens that only show the change: none. Every other screen stays as it is today.

System type: customer -- designer's answers: "מתופף וירטואלי" for the goal and "הציבור / לקוחות" for the users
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
- **Casual player (public visitor)**: wants to start drumming at once, with no sign-up and no setup. Uses a phone or tablet by touch, or a desktop with the keyboard. Pain point: a delay between the tap and the sound, or a page that stays silent with no explanation.

## User interaction
```mermaid
flowchart LR
    A[Drum kit] -->|tap pad / press key: sound plays| A
    A -->|change volume| A
```

## Screen inventory
| screen | purpose | main elements | states | based on |
| --- | --- | --- | --- | --- |
| Drum kit | play drum sounds by touch or keyboard | grid of drum pads (kick, snare, hi-hat, toms, cymbals); key label on each pad; volume control | default; loading (sounds loading); tap to enable sound (before the first tap); pad hit (pad lit while its sound plays); error (audio not supported) | new |

## Open branches
- **Where the page sits in the product**: the answer to this question was unreadable ("ץךלחמלחי"). The document assumes a new standalone page, as recommended, since the repo has no drum screen and a separate page changes nothing else.
- **Which pads, and how many**: the document assumes a standard set of 8 pads (kick, snare, closed and open hi-hat, 2 toms, crash, ride). It is enough for a basic beat and still fits a phone grid.
- **Recording, loops and kit switching**: left out. The chosen goal is play-and-hear, and these belong to the sequencer option the designer did not pick.
