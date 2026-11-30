# HALO-166 — All Items tabs look like the sidebar

## Context

The All Items page (`/projects/<name>/all-items/<tab>`, `WorkspaceAllItems.tsx`) shows every item as a flat table row. Epic rows are told apart by a light-blue background, and the rows come in sort order, so a story is separated from its epic. The sidebar work list does two things differently. Each row has the Jira-style type mark (purple bolt = epic, green bookmark = story; `EpicIcon`/`StoryIcon` in `HaloSidebar.tsx:882-896`). In the combined view each epic is followed by its own stories (`workListRows` in `workspaceModel.ts:327`, wrapped by `sidebarRows` in `sidebarModel.ts`). The story asks for the same on All Items: type icons in place of the blue/plain backgrounds, and stories grouped under their epics.

Scope: **frontend only** (`McK-Private/harel-pdlc-frontend`, work branch `halo/feat/halo-166-20261130-224436`, target `develop`). There are no backend, contract or other-repo changes. The one exception is the optional Not Started parent-key addition in step 2, which is left for the developer to decide at approval. HALO-165 and HALO-167 are clones of this story. Their frontend branches have no commits, so nothing overlaps yet.

## Approach

### 1. Share the type icons (one component, two users)
- New `src/halo/workspace/ItemTypeIcon.tsx`: `ItemTypeIcon({ kind: 'epic' | 'story', label?: string })`. It renders the two SVGs moved over unchanged from `HaloSidebar.tsx` (bolt path, bookmark path). It goes next to `StoryTypeBadge.tsx`, which is shared the same way.
  - Class names: `halo-item-type halo-item-type--epic|story`. Move the three rules at `HaloSidebar.css:603-620` (size, stroke, `#8B5CF6` / `#22A06B`) into the CSS the component imports (`src/halo/workspace/ItemTypeIcon.css`, the same per-component CSS-file pattern as `WorkspaceAllItems.css`). The sidebar's look stays the same.
  - Default is `aria-hidden` (as in the sidebar, where the row text names the item). With `label` it is `role="img" aria-label={label}`. All Items uses the label ("Epic"/"Story") because the kind word leaves the text (step 3).
- `HaloSidebar.tsx`: delete `EpicIcon`/`StoryIcon` and render `<ItemTypeIcon kind={item.kind} />` at line 749.

### 2. Group stories under their epics on all three tabs
The story asks for grouping on all the tabs, Not Started included. Every tab works the same way. Each group is an epic row followed by that epic's stories on the tab. If a shown story's epic is not itself a row on the tab, the epic is still shown above it as a **head row**, the same rule the sidebar's combined view uses (`filterWorkListItems`, `WorkspaceListControls.tsx:240-245`, keeps the epic of a listed story as its head). The epic comes from the full summary tree All Items already receives (`groups`, read with archived included, `Workspace.tsx:83,314`; `flattenWorkspaceTree`). A head row:
- is not counted in the tab count or the summary;
- is not matched by search or filters, because it appears only on behalf of a story that is shown;
- opens the epic like any epic row;
- has the CSS class `is-head` and the test id `all-items-epic-head`.

Stories with no epic that can be found come last, flat.

- New pure, generic helper in `src/halo/workspace/workspaceModel.ts`, next to `workListRows`:
  ```ts
  export type EpicGroupRow<T> =
    | { kind: 'epic'; epic: WorkspaceEpicNode; head: boolean; groupStart: boolean } // head: not one of the tab's items
    | { kind: 'story'; story: T; child: boolean };
  export function groupUnderEpics<T>(
    rows: Array<{ kind: 'epic'; epic: WorkspaceEpicNode } | { kind: 'story'; story: T; epicId: string | null }>, // the tab's rows, filtered and sorted
    epicsById: Map<string, WorkspaceEpicNode>, // every epic in the tree
  ): EpicGroupRow<T>[]
  ```
  - Groups are ordered by where each group first appears in the sorted input: the epic's own position or its first story's, whichever comes first. Inside a group the stories keep their sorted order. Stories whose `epicId` is null or not in `epicsById` follow, flat (`child: false`). That keeps the tab's sort at both levels.
  - `groupStart` is true on every epic row after the first, which matches `sidebarRows`' `divider`.
  - Write it as a generalization of `workListRows`' each-epic-then-its-stories loop. Leave `workListRows` and the sidebar untouched.
- **Active / Archived** (`ItemTable`): input rows come from `shownItems`. A story's `epicId` comes from the tree node, as now.
- **Not Started** (`NotStartedTable`): `WorkspaceNotStartedStory` (`src/lib/types.ts:1533`) has no epic field (checked). But a row whose `featureId` is set and whose `featureProjectId` is null (this project's own story) is the same story as the tree node with `id === featureId`, and that node carries `epicId`. Add `notStartedEpicId(story, treeNodes)` in `workspaceModel.ts` and pass `groups` down to `NotStartedTable`.
  - This covers every local-tracker row (the backend always sets `featureId` there, per the comment above `WorkspaceNotStarted`).
  - It covers every Jira story the factory published from a Halo epic.
  - A Jira story with no Halo story yet (`featureId` null), or one another project owns (its tree `epicId` is null by contract, `workspaceModel.ts:832`), goes in the trailing flat section.
  - On this tab an epic is always a head row. The epic is not a not-started item, and its Status cell shows the epic's Halo status tag with an empty Start cell. The summary (`N stories`) and the tab count do not change.
- **Remaining gap, which needs the developer's agreement before the build:** a Jira Story that has no Halo story yet cannot be placed under its epic from frontend data alone. Grouping those rows would mean adding the Jira parent key (`issue.ParentKey`, which the backend already reads in `internal/httpapi/workspace_not_started.go`) to the not-started wire type, then regenerating the contract. That widens the story to `harel-pdlc-backend` and the vendored contract. This plan does not include it. If the developer wants those rows grouped too, they should say so at approval, and the build adds a `parentKey` field and matches it to tree epics by `ticketRef`.
- `ItemTable` and `NotStartedTable` render the helper's rows. Classes on `<tr>`: `is-child`, `is-group-start`, `is-head`. The existing test ids (`all-items-row-<kind>`, `not-started-row`) stay on the item rows.

### 3. Icon instead of background
- `TitleCell` gets `kind` and shows `<ItemTypeIcon kind label>` before the title, on the title line. The `__title-line` flex row already places a badge after the title, so the icon goes first in that row. The title must still ellipsize while the icon and badge stay whole.
- The line under the title becomes the ticket ref alone (`HALO-121`). The icon now carries the kind, as in the sidebar. A row with no ticket ref has no sub-line. If the reviewer prefers to keep "· EPIC/STORY", only this line changes back.
- `WorkspaceAllItems.css`:
  - Remove `.halo-all-items__row--epic td` and its `:hover` rule (`WorkspaceAllItems.css:192-199`). Every row has the same background, and the hover tint stays.
  - `.halo-all-items__row.is-child` title cell: indent by one icon width plus a gap (`var(--space-4)` + `var(--space-2)`), so a story sits under its epic's title. A table's rows already have borders, so the indent is what makes the grouping visible.
  - `.halo-all-items__row.is-group-start td`: a heavier top border (`--outline` in place of `--outline-variant`). This is the sidebar's section divider.
  - Epic titles stay semibold, as the sidebar's po-dev list does. Story titles in groups use the normal weight only if it reads better. Keep this small.
- Update the stale comment above `TitleCell` (it has two comment blocks; merge them into one).

### 4. Docs (AGENTS.md docs-sync rule)
- `docs/journeys/workspace.md` (lines ~143-153, the View all bullet): replace "Title (with its ticket and kind under it…)… epic rows are shaded" with the type icon, the ticket under the title, every tab grouped epic → its stories, with the epic shown as an uncounted head row when it is not itself on the tab. Not Started rows are grouped through their Halo story. A row with no Halo story, or with no epic that can be found, comes last, ungrouped. Add `ItemTypeIcon.tsx` to the doc's Source-of-truth header if the header lists the sidebar files. Check `docs/index.md` / AGENTS.md's lookup table for the same addition.

## Tests
- `tests/unit/workspace.test.ts` (it already imports `workListRows`): add `groupUnderEpics` and `notStartedEpicId` cases.
  - An epic followed by its stories, in the given order.
  - A story whose epic is not on the tab but is in the tree gets that epic as a head row (`head: true`).
  - A story with no epic that can be found comes last with `child: false`.
  - Group order follows first appearance, so a head group whose story sorts first comes first.
  - `groupStart` is false on the first epic and true on later ones.
  - `notStartedEpicId`: it resolves through `featureId`, and returns null for no `featureId`, another project's story, or a `featureId` not in the tree.
- `e2e/workspace-work-list.component.spec.ts` (stubbed Playwright `component` project):
  - In "View all opens Active and Archived tabs…" (~line 143), replace `small` `toContainText('· EPIC')`. Assert the epic row has `role="img"` named "Epic" and a story row one named "Story". Assert the row order puts the epic's stories right after it, by matching the fixture's epic → stories (`WORKSPACE_EPIC` and its stories). The summary and counts stay as they are.
  - New check that an epic row's `td` background is no longer the blue tint: same as a story row, or transparent.
  - Not Started: rows show the story icon. A row whose `featureId` is a story under the fixture's epic appears under an `all-items-epic-head` row for that epic. A row with no `featureId` is in the trailing flat section. `all-items-count-not-started` and the summary still count stories only.
  - Active: a search that matches a story but not its epic shows the epic as a head row, and the summary counts the story alone.
- Sidebar tests (`sidebarModel.test.ts`, sidebar component specs) must pass unchanged. That proves the icon move kept the sidebar the same.

## Verification
1. `npm run lint` (tsc strict, contract assertions), `npm run test:unit`, `npm test` (component Playwright), `npm run contract:verify` (should be untouched), `npm run build`.
2. Use the `run` skill or `.factory/runbook.md` to open `/projects/<name>/all-items/active` in the native dev stack.
   - Each epic shows its bolt, its stories (bookmark) are indented under it, and no row is shaded blue.
   - Change the sort: epics re-order, and so do stories within each epic.
   - Search a story title: the story shows under its epic as a head row, and the summary counts only the matches.
   - Check Archived.
   - On Not Started, published stories sit under their epics, and Jira-only stories come last.
   - The sidebar's icons look unchanged.

## Critical files
- `src/halo/workspace/WorkspaceAllItems.tsx`, `src/halo/workspace/WorkspaceAllItems.css`
- `src/halo/workspace/ItemTypeIcon.tsx` (+ `.css`), new
- `src/halo/sidebar/HaloSidebar.tsx`, `src/halo/sidebar/HaloSidebar.css`
- `src/halo/workspace/workspaceModel.ts` (`groupUnderEpics`, `notStartedEpicId`)
- `tests/unit/workspace.test.ts`, `e2e/workspace-work-list.component.spec.ts`
- `docs/journeys/workspace.md`
