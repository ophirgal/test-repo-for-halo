# Plan: /new page toggle — Chat first and default, Design before Development

## Context

The story asks for a small change to Halo's New page (`/new`): rename the
toggle's "Claude" option to "Chat", make it the first option and the one New
opens on, and put "Design" before "Development". A Chat session's row in the
sidebar should use the message icon Halo already uses. The frontend MR should
show Playwright screenshots of the change.

Only `harel-pdlc-frontend` changes. No backend, agent or infra change: the
story type stays `claude` on the wire, and only the label shown changes.

## The change — harel-pdlc-frontend

1. **`src/halo/workspace/newItemModel.ts`**
   - `NEW_FLOW_LABELS.claude` = `'Chat'`.
   - `newFlows()` returns the flows in the new order: `claude` first, then
     `product`, then `design`, then `development`. Who sees which flow does not
     change.
   - Update the header comment to match.
2. **`src/halo/preferences/defaultWorkItem.ts`**: `WORK_ITEMS` keeps its
   order. The default comes from `newFlows()` (`flows[0]`), not from
   `WORK_ITEMS`. Only fix its comments: drop "New's toggle order" and say that
   with nothing stored New opens on Chat. In `DefaultWorkItemPreference.tsx`,
   only the comment changes (list Chat). The segment shows "Chat" through
   `NEW_FLOW_LABELS`.
3. **`src/halo/workspace/NewEpicPage.tsx`**: no logic change. With nothing
   stored, it already opens on `flows[0]`, which is now Chat. Update the
   comments that say Product is the default.
4. **`src/halo/sidebar/HaloSidebar.tsx`** (row icon, around line 964): a story
   row with `type === 'claude'` shows lucide `MessageSquare` (the icon already
   used in `Workspace.tsx`, `WorkspaceFeedbackDialog.tsx` and `DevTracker.tsx`;
   Halo's only other message icon is `MessageCircleQuestion`, a question mark,
   not a chat) with
   `className="halo-type-icon"` and `aria-hidden`. Every other row keeps
   `<WorkItemTypeIcon kind={workItemKind(item)} />`. The existing
   `.halo-type-icon` rule handles size and stroke, and the icon takes the
   text colour (`currentColor`). No new CSS.
5. **Docs sync:** if a `docs/` page lists the toggle order, the label or the
   sidebar icon in a `Source of truth` header that covers these files, update
   it (per `AGENTS.md`).

## Decisions

- **"Default" keeps the stored preference.** A person who picked a Default
  Work Item in User Preferences still gets their pick. Chat is the default
  only when nothing is stored, or when the stored pick is not offered to them.
  This is the existing design. Only an explicit click in User Preferences
  writes `halo:defaultWorkItem` (`setDefaultWorkItem` has one caller,
  `DefaultWorkItemPreference.tsx`), and New never stores the last flow used.
- **Only the user-facing label is renamed.** The `claude` value (StoryType,
  the API, localStorage `halo:defaultWorkItem`) stays the same, so no contract
  change and existing stored preferences keep working.
- **The icon change is sidebar-only.** `WorkItemTypeIcon` and `workItemKind`
  stay as they are, so All Items, the Infra page and the sidebar's
  "Archive story" label do not change.

## Tests

- **Unit**, `tests/unit/newItemModel.test.ts`: update the expected orders.
  For example, `newFlows(both, 'po-dev')` →
  `['claude', 'product', 'design', 'development']`, PO → `['claude', 'product']`,
  dev → `['claude', 'design', 'development']`. Rename "Claude" to "Chat" in the
  test titles.
- **Component** (Playwright):
  - `e2e/new-item.component.spec.ts`: segments read
    `['Chat', 'PRD and Stories', 'Design', 'Development']`; Chat is checked by
    default.
  - Any spec that relied on PRD and Stories (or Development) being preselected
    now clicks that radio first. Checking a story-flow spec with no product
    flow: the default is now Chat, not Development. Search for specs that
    reach `/new` and then create without picking a flow, in
    `new-item`, `halo-workspace*`, `halo-workspace-create-epic-gate`
    and `halo-access`.
  - `e2e/halo-access.component.spec.ts`: `['Chat', 'Design', 'Development']`.
  - `e2e/sidebar.component.spec.ts`: add one assertion that a `claude` story
    row's icon is the message icon (`svg.lucide-message-square` in the row)
    and that a development story row keeps the bookmark (`.halo-type-icon--story`).
- Run the unit layer and the touched component specs only
  (`npm run test:pod -- <specs>` in the pod), plus `npm run lint`.

## Screenshots

The build takes two Playwright screenshots against the stubbed component
setup (a throwaway local run, not a committed spec):
- `new-page-chat-default.png`: New with Chat selected, in the order
  Chat · PRD and Stories · Design · Development.
- `sidebar-chat-icon.png`: the sidebar with a Chat session row (message icon)
  above a story row (bookmark).

They are saved to the screenshots folder the build prompt names. The platform
uploads them to the story, where they show in the story's Screenshots group
in Halo, next to the merge requests.

## Departures from the story

- **Screenshots are in Halo, not in the GitHub MR.** The story asks for them
  "in the frontend MR". The build cannot edit the MR description (the platform
  writes it from fixed steps and does not embed screenshots), and the build's
  screenshot folder is never committed. So the screenshots show in the story's
  Screenshots group in Halo. The developer confirmed this (Halo's
  Screenshots panel), so no PNG is committed.
- **The rename reaches User Preferences too.** The toggle and the Default
  Work Item preference share `NEW_FLOW_LABELS`, so that preference also
  reads "Chat". Its options keep their old order (Product, Development,
  Design, Chat), so they no longer match New's toggle. The "CLAUDE" badge,
  the Chat session's placeholder and lead copy ("Ask Claude…", "An open chat
  with Claude…") and code comments stay as they are.
- **A saved Default Work Item still wins.** Someone who picked one in User
  Preferences keeps opening New on it; Chat is the default for everyone
  else.

## Left out

- No backend, agent or wire change, since `StoryType` stays `claude`.
- No migration of stored Default Work Item values.
