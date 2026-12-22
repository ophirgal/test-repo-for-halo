# Plan — Small /new page toggle UI change (story 3329cbc6)

## Context
On Halo's New page (`/new`) the flow toggle reads today: PRD and Stories · Development · Design · Claude. It opens on the person's saved Default Work Item, else the first flow offered. The story asks for:
- "Claude" renamed **Chat**, shown **first**, and made the **default**.
- **Design** before **Development**.
- Chat items in the sidebar show Halo's existing **message icon**.
- Playwright screenshots in the frontend MR.

New toggle order: **Chat · PRD and Stories · Design · Development**. Each person sees only the flows their role allows, in that order.

## ⚠ Blocker: the code is not in a writable repo
- This story's only target repo is `ophirgal/test-repo-for-halo`, and it holds no Halo frontend code: Python packages, static docs and plan folders only.
- The /new page is in `harel-pdlc-frontend` (read at `/Users/ophirgal/dev/halo/harel-pdlc-frontend`, branch `develop`). That repo is not in this story's write scope.
- Before the build, the story owner must add `harel-pdlc-frontend` as a target repo. Without it the build makes no frontend change, opens no MR and takes no screenshots.

## Changes (harel-pdlc-frontend)
1. `src/halo/workspace/newItemModel.ts`
   - `NEW_FLOW_LABELS.claude = 'Chat'`.
   - `newFlows` is what the /new toggle renders, in order (`NewEpicPage.tsx` takes `flows` from it).
     - Push `'claude'` first (when `project.read` is allowed), then `'product'`, then `'design', 'development'`.
     - Update the header comment.
2. `src/halo/workspace/NewEpicPage.tsx`: Chat is the default (see Decisions). Pick the flow in this order:
   1. the flow chosen on the toggle;
   2. else `'claude'` when offered;
   3. else the saved Default Work Item when offered;
   4. else `flows[0]`.

   Update the comment above it.
3. `src/halo/sidebar/HaloSidebar.tsx` (row icon, ~line 964)
   - For a story row whose `type === 'claude'` (`WorkspaceStoryNode.type`), render lucide `<MessageSquare className="halo-type-icon" aria-hidden="true" />`. Every other row keeps `<WorkItemTypeIcon kind={workItemKind(item)} />`.
   - `halo-type-icon` gives it the same size as the other row icons. No colour rule is added, so it takes the row's text colour (the plan's choice; the story names no colour).
   - `WorkItemTypeIcon` / `workItemKind` stay unchanged, so All Items and Infra keep their icons.

## Decisions
- **The internal value stays `'claude'`.** Only the label changes. `StoryType`, the API, the stored `halo:defaultWorkItem` values and the backend are untouched.
- **Chat is the default for everyone it's offered to,** as the story says. This takes precedence over a Default Work Item saved in User Preferences. Consequence: while Chat is offered (to every member with `project.read`), that preference no longer affects what /new opens on. Open question for the developer; see the reply.
- **"Its sidebar icon"** is read as the per-row icon of Chat-type items in the sidebar's work list. The sidebar has no Chat nav entry to put an icon on.
- **The message icon** is lucide `MessageSquare`. It is the only plain message icon in the frontend: it is used in `Workspace.tsx` and `WorkspaceFeedbackDialog.tsx`, and the only other `Message*` icon is `MessageCircleQuestion`, a question mark.

## Tests
- `tests/unit/newItemModel.test.ts`: update the `newFlows` expectations to the new order. Assert `NEW_FLOW_LABELS.claude === 'Chat'`.
- `e2e/new-item.component.spec.ts`:
  - Expected segments become `['Chat', 'PRD and Stories', 'Design', 'Development']`; dev view `['Chat', 'Design', 'Development']`.
  - The default checked radio is **Chat**.
  - The saved-default tests (~lines 182–205) now expect Chat. They are rewritten to cover what remains:
    - a stored default still applies when Chat isn't offered;
    - the toggle choice still sticks.
- Other specs that assert the old order or the `'Claude'` toggle label: `e2e/halo-access.component.spec.ts`, `e2e/halo-workspace-create-epic-gate.component.spec.ts`. Grep `'Claude'` under `e2e/` to find any others.
- Sidebar: in a sidebar component spec, stub a `claude`-type story and assert that its row renders the message icon and a development story's row keeps the bookmark.
- Run only the touched specs. Ask before running the full suite.

## Screenshots for the MR
- Use the repo's Playwright component setup (`playwright.config.ts`, the `e2e/` stubs such as `stubWorkspace`) to capture:
  1. `/new` with all four flows, Chat selected.
  2. The sidebar with a Chat item showing the message icon.
- Put both in the frontend MR description. Do not commit the image files.

## Left out
- The User Preferences "Default Work Item" segment order (`WORK_ITEMS` in `defaultWorkItem.ts`): the story names only the /new toggle. Only its comment, which calls that order "New's toggle order", is corrected.
- The All Items table's icon, the `CLAUDE` badge (`StoryTypeBadge.tsx`) and the Chat page copy ("An open chat with Claude…").
- Backend, agent and the stored enum values.
