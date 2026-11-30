# HALO-167 — Sidebar item separation: shorter dividers, and one before the no-epic stories

## Context

In the combined **PO and Dev** view the sidebar list (`My work items`) draws a
line that opens each epic's section except the first (`li.has-divider`). Two
problems with how it looks now:

1. The line runs the full width of the list, which looks heavy.
2. Stories under no listed epic come last, as a flat tail, but nothing
   separates them from the last epic's section. They look like part of that
   epic.

What the story asks for: make the line shorter, and add the same line between
the last epic section and the no-epic stories.

Only `McK-Private/harel-pdlc-frontend` changes (target `develop`). No backend,
contract, or infra change.

## Where the code is

- `src/halo/sidebar/sidebarModel.ts` — `sidebarRows()` sets each row's
  `divider`. Today the rule is `mode === 'po-dev' && row.kind === 'epic' && index > 0`.
- `src/halo/workspace/workspaceModel.ts:326` — `workListRows()` (reused, not
  changed). In `po-dev` it gives each epic, then its stories (`child: true`),
  then the stories under no listed epic (`child: false`).
- `src/halo/sidebar/HaloSidebar.tsx:685` — renders `<li className="has-divider">`
  (no change).
- `src/halo/sidebar/HaloSidebar.css:422-427` — `.halo-sidebar__list li.has-divider`
  draws the line with `border-top` across the full width of the `li`.

## Changes

### 1. Divider before the no-epic stories (`sidebarModel.ts`)

Keep the layout from `workListRows`. Add one more case to the `divider` rule
for `po-dev`: the **first** row with `kind === 'story' && !child` gets a
divider when `index > 0`. That means an epic section comes before it. Since
`workListRows` puts every epic section first, the no-epic block always starts
right after a section.

```ts
const rows = workListRows(epics, stories, mode);
return rows.map((row, index) => {
  const prev = rows[index - 1];
  const opensSection = row.kind === 'epic'
    || (row.kind === 'story' && !row.child && (prev?.kind === 'epic' || (prev?.kind === 'story' && prev.child)));
  return { item: ..., divider: mode === 'po-dev' && index > 0 && opensSection };
});
```

(The no-epic story's previous row is either an epic with no listed stories or
a child story. That makes the check "the previous row is not itself a no-epic
story".) Update the header comment so it says the no-epic block is opened by
a line as well. PO and Dev stay flat. If the list has only no-epic stories,
there is still no divider, because of `index > 0`.

### 2. Shorter line (`HaloSidebar.css`)

Replace the full-width `border-top` on `li.has-divider` with a pseudo-element
inset from both sides. Keep the spacing (`margin-top` / `padding-top`):

```css
.halo-theme .halo-sidebar__list li.has-divider {
  position: relative;
  margin-top: var(--space-2);
  padding-top: var(--space-4);
}

.halo-theme .halo-sidebar__list li.has-divider::before {
  content: '';
  position: absolute;
  top: 0;
  left: var(--space-3);
  right: var(--space-3);
  border-top: var(--halo-border-width) solid var(--outline-variant);
}
```

Use only tokens from `src/index.css` (`--space-3` = 12px per side, so the line
starts just inside the rows' text inset of 10px), and no inline styles, as
CLAUDE.md requires. The inset is the one value a reviewer may want to adjust.
`--space-4` makes it shorter still. The row's status-pill hover renders in a
layer the list cannot clip, so `position: relative` on the `li` does not
affect it. Confirm this in the browser check below.

### 3. Tests

- `tests/unit/sidebarModel.test.ts`
  - Add: in `po-dev`, `[e1, s1(child), orphan1, orphan2]` gives dividers
    `[false, false, true, false]`.
  - Add: an epic with no listed stories followed by an orphan. The orphan gets
    a divider.
  - Add: `po-dev` with only orphan stories (no epics) has no divider.
  - The existing tests stay as they are (epics-only dividers and flat PO/Dev
    are unchanged).
- e2e component specs that state "no line before the no-epic story" are now
  wrong and need updating:
  - `e2e/workspace-view-mode.component.spec.ts:428-430` → the `Standalone audit log`
    `li` **has** `has-divider`. Change the comment to "a line opens the
    no-epic stories, as one opens each epic's section".
  - `e2e/halo-workspace.component.spec.ts:83-84` → `toHaveCount(1)`, and that
    `li` contains `Remove target branch from repositories`. Update the comment.
- Check that these stay unchanged (no no-epic rows in their fixtures):
  `e2e/sidebar.component.spec.ts:69`, `e2e/workspace-work-list.component.spec.ts:90`,
  `e2e/halo-workspace.component.spec.ts:131`. If one of them turns out to have
  a no-epic tail, update its count the same way.
- Optional, if it costs little: in `e2e/sidebar.component.spec.ts`, assert that
  the divider is shorter than the row, by comparing the `::before` width
  through `getComputedStyle(el, '::before')` with the `li` width.

### 4. Docs (AGENTS.md docs-sync rule)

`docs/journeys/workspace.md` lists `HaloSidebar.css` and `sidebarModel.ts` as
source of truth. Update:
- line ~45: "In the PO and Dev view a short divider opens each epic section,
  and the stories under no epic that close the list (`sidebarRows`)".
- line ~129-133: "…a divider opening each epic's section… a story under no
  listed epic closes the list, flat, after a divider of its own."

## Verification

Run in `harel-pdlc-frontend`:
- `npm run lint`
- `npm run test:unit` (`sidebarModel.test.ts`)
- `npm test` (Playwright component project, including the specs above)
- `npm run build`
- Look at it: start the app (`run` skill or `dev.sh`) in PO and Dev view with
  at least two epics and one no-epic story, and take a screenshot of the
  sidebar. Expected: inset lines between the epic sections and before the
  no-epic stories. Hovering a status mark still shows the pill unclipped.
