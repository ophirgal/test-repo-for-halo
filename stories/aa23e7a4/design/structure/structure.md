# Structure — Enhanced dev flow's RHS Panel

## What changes
- After this story, a developer sees the story's running app and works in its shell inside the right-hand panel, without leaving Halo for another browser tab.
- Screens added: `Preview tab` (a minimal in-panel browser on the app served from the story's pod), `Terminal tab` (an in-panel shell).
- Screens changed: `Artifacts tab` — the development story's panel gains a tab bar (Artifacts · Preview · Terminal); the Preview card's port links open the Preview tab; the Terminal card leaves the panel.
- Screens that only show the change in their components: none. Screens removed: none (the standalone terminal and open-preview pages stay as they are).
- Every other screen (the story pane's chat and steps, the epic's and design story's panels) stays as it is today, drawn rounded where the journey passes through it.

System type: existing -- the story changes the development story's artifacts panel, `DevStoryArtifactsPanel` in `harel-pdlc-frontend-539650d6a7/src/halo/workspace/conversation/WorkspaceConversation.tsx`
Devices: desktop, landscape, 1280×720

## Personas
- **Developer driving a story** (may drive the story): builds and checks the story's change; today must leave Halo for a separate tab to see the running app or open a shell, losing the chat and the artifacts beside it.
- **Viewer without drive rights** (project access only): follows a story's artifacts and may look at its running app; may not open a shell, so sees no Terminal tab (as today they see no Terminal card).

## User interaction
```mermaid
flowchart LR
  S([Story pane]) -->|opens a development story| A[Artifacts tab]
  A -->|starts the preview from its card| A
  A -->|clicks Preview tab, or a port link on the Preview card| P[Preview tab]
  A -->|clicks Terminal tab| T[Terminal tab]
  P -->|picks another port, reloads, or goes back| P
  P -->|opens in a new window| O([Open preview page])
  P -->|app stops serving| A
  P -->|clicks Terminal tab| T
  T -->|clicks Artifacts tab| A
  T -->|clicks Preview tab| P
```

## Screen inventory
| screen | purpose | main elements | states | based on |
| --- | --- | --- | --- | --- |
| Artifacts tab | the story's artifacts, as today, under a tab bar | tab bar (Artifacts · Preview · Terminal); Preview tab disabled with a hint while nothing is served; Preview card's port links switch to the Preview tab; Terminal card removed | default; preview not served (Preview tab disabled); preview running (Preview tab enabled); no drive rights (no Terminal tab) | harel-pdlc-frontend-539650d6a7/src/halo/workspace/conversation/WorkspaceConversation.tsx |
| Preview tab | browse the app the story's pod serves, inside the panel | tab bar; browser bar: back, forward, reload, port picker, address of the current page, open in new window; the app's page in a frame | default; loading; error (page could not load); stopped (app stopped serving while open) | new |
| Terminal tab | a shell in the story's workspace, inside the panel | tab bar; black terminal with a modestly coloured prompt; status line (Running / Starting / Off) with Stop | default; starting; off (Start shell); error (not available); archived (Stop only) | harel-pdlc-frontend-539650d6a7/src/halo/terminal/TerminalPage.tsx |

## Open branches
- Where does the preview start, since the Preview tab is disabled until something is served? Assumed: the Preview card (Start, Stop, log, ask to fix) stays in the Artifacts tab, so the tab stays disabled until a port runs.
- Which panels get the tabs? Assumed: the development story's panel only, as the story names; the epic's and design story's panels keep their Preview and Terminal cards.
- Does the shell start when the Terminal tab opens? Assumed: it attaches to a running shell, else shows Off with Start, so a click on the tab never starts a pod on its own.
- Can the preview be framed in the page at all? Assumed: yes, through the same signed-in preview route the card uses today; if the app forbids framing, the Preview tab's error state offers Open in new window.
