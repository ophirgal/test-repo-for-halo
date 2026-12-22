# Plan: /new page toggle — Chat first and default, Design before Development

## Context

The story asks for a small change to Halo's New page (`/new`): rename the
toggle's "Claude" option to "Chat", make it the first option and the one New
opens on, and put "Design" before "Development". A Chat session's row in the
sidebar should use the message icon Halo already uses. The developer also
asked, in the planning chat, that the story type's value change from `claude`
to `chat`, in this story.

Two repositories change: `harel-pdlc-frontend` and `harel-pdlc-backend`.
The agent does not: it never reads this story type (its own story types are a
backlog's `development` / `design`), and the agent wire contract does not carry
it, so `agent-wire.json` does not move. Both documents were searched for the
literal: `agent-wire.json` holds `"claude"` only as `PHASE_CLAUDE` (the
session phase, not the story type) and the model ids, and
`docs/api/openapi.json` holds no `claude` at all (no enum, no example). So
`docs/api/openapi.json` and the frontend's vendored contract do not move.

## The change — harel-pdlc-backend

1. **`internal/domain/feature.go`**: `StoryTypeClaude StoryType = "claude"`
   becomes `StoryTypeChat StoryType = "chat"`. Rename every use of the Go
   constant: `feature.go`, `decision.go`, `internal/httpapi/story_create.go`,
   `internal/store/postgres_archive_sweep.go`, `internal/store/postgres_kpi.go`.
   Also update `story_create.go`'s 400 message to
   `type must be "development", "design" or "chat"`. `KnownStoryType` then
   refuses `claude`, so a create with `"type":"claude"` is a 400.
2. **`internal/store/migrations.sql`**: append a dated, idempotent statement,
   in the file's style (a comment, then a `Reversal:` line):
   `UPDATE features SET story_type = 'chat' WHERE story_type = 'claude';`
   Its reversal is the opposite UPDATE. The file is replayed on every start,
   and a second run changes nothing. `features.story_type` is the only place
   the value is stored: no other table has a story-type column (the archive
   sweep and the KPI query read `features.story_type`), and the
   Temporal input of a Chat session (`ClaudeSessionInput`) carries only the
   feature id and the task queue, so a running session is not affected.
3. **Tests:** rename the constant in the tests that use it
   (`internal/httpapi/claude_session_test.go`, which posts
   `"type":"claude"` and must post `"chat"`;
   `internal/workflow/claude_session_test.go`;
   `internal/store/postgres_kpi_test.go`;
   `internal/store/postgres_archive_sweep_test.go`). Add one store test that a
   row stored as `claude` reads back as `chat` after the migration's replay,
   following how `postgres_decisions_test.go` replays `migrations.sql`.
4. **Docs (same change, per `AGENTS.md`):** say `chat` instead of `claude`
   for the story type in `docs/workflows/claude-session.md` (line ~37),
   `docs/api/endpoints.md` (`POST /api/features`, `POST /{id}/start`),
   `docs/api/frontend-api-contract.md` (`POST /api/features`) and
   `docs/architecture/persistence.md` (`story_type` values).

## The change — harel-pdlc-frontend

1. **`src/lib/types.ts`**: `StoryType = 'development' | 'design' | 'chat'`.
   tsc (`npm run lint`) then shows every place that compares with `'claude'`.
   Today those are `newItemModel.ts`, `StoryTypeBadge.tsx`,
   `workspaceModel.ts` (`itemVisibleInView`, `parseStoryType`) and
   `WorkspaceConversation.tsx`. Change each one to `'chat'`.
2. **`src/halo/workspace/newItemModel.ts`**
   - Change the labels' key to `chat: 'Chat'`.
   - `newFlows()` returns the flows in the new order: `chat`, `product`,
     `design`, `development`. Who sees which flow does not change.
   - Update the header comment to match.
3. **`src/halo/preferences/defaultWorkItem.ts`**
   - `WORK_ITEMS` becomes `['chat', 'product', 'design', 'development']`, the
     toggle's new order, as its comment says it is ("New's toggle order").
   - `read()` maps a stored `'claude'` to `'chat'`. One line, with a comment
     saying it is the value saved before the rename. Without it, every person
     who picked Claude would hit a `console.error` (relayed to the API logs)
     on every render.
   - Fix the comments to say that with nothing stored New opens on Chat.
   - In `DefaultWorkItemPreference.tsx`, only the comment changes.
4. **`src/halo/workspace/NewEpicPage.tsx`**
   - Change the `FLOW_COPY` key `claude` to `chat`.
   - No logic change: with nothing stored, New opens on `flows[0]`, which is
     now Chat.
   - Update the comments that say Product is the default.
5. **`src/halo/sidebar/HaloSidebar.tsx`** (the row icon, around line 964):
   - A story row with `type === 'chat'` shows lucide `MessageSquare` with
     `className="halo-type-icon"` and `aria-hidden`.
   - `MessageSquare` is the icon already used in `Workspace.tsx`,
     `WorkspaceFeedbackDialog.tsx` and `DevTracker.tsx`. Halo's only other
     message icon is `MessageCircleQuestion`, a question mark, not a chat.
   - Every other row keeps `<WorkItemTypeIcon kind={workItemKind(item)} />`.
   - The existing `.halo-type-icon` rule handles size and stroke, and the icon
     takes the text colour. No new CSS.
6. **Docs:** say `chat` instead of `claude` for the story type in
   `docs/architecture.md` (~line 834), plus any `docs/` page whose `Source of
   truth` covers the files above.

## Decisions

- **The rename covers the story type's value only.** The status value
  `claude_idle` (the frontend only types it; no chip, filter or label shows
  it), the session phase and role `claude`
  (`agent.PhaseClaude`, `RoleClaude`, on the agent wire), and code names such
  as `ClaudeSessionWorkflow`, `ClaudeSessionPane` and `IsClaudeSession` stay
  as they are. Renaming them would change the agent contract and Temporal
  workflow names. No one sees them, and they are not the story type.
- **No dual value.** The backend accepts only `chat` after the change, and
  the migration moves every row. So this backend and this frontend run only
  as a pair. An old frontend's Chat create gets a 400 from the new backend,
  and a new frontend refuses an old backend's `claude` rows (`parseStoryType`
  throws). The commit message in each repository and the implementation
  log say this as a fact, for whoever deploys.
- **A saved Default Work Item still wins.** Only an explicit click in User
  Preferences writes `halo:defaultWorkItem`, and New never stores the last
  flow used. Someone who picked one keeps opening New on it; Chat is the
  default for everyone else.
- **The icon change is sidebar-only.** `WorkItemTypeIcon` and `workItemKind`
  stay as they are, so All Items, the Infra page and the sidebar's
  "Archive story" label do not change.

## Tests

- **Backend:** `make fmt vet test` (the gates in its `CLAUDE.md`), including
  the renamed tests and the new migration-replay test.
- **Frontend unit**, `npm run test:unit`:
  - `tests/unit/newItemModel.test.ts`: the new orders, for example
    `newFlows(both, 'po-dev')` → `['chat', 'product', 'design', 'development']`,
    PO → `['chat', 'product']`, dev → `['chat', 'design', 'development']`.
    Rename "Claude" to "Chat" in the test titles.
  - `'claude'` → `'chat'` in the fixtures of `workspace.test.ts`,
    `workspace-work-list.test.ts` and `notifications.test.ts`.
- **Frontend component** (Playwright):
  - `e2e/new-item.component.spec.ts`: the segments read
    `['Chat', 'PRD and Stories', 'Design', 'Development']`, and Chat is
    checked by default.
  - Any spec that relied on PRD and Stories (or Development) being picked by
    default now clicks that option first. Look in `new-item`,
    `halo-workspace*`, `halo-workspace-create-epic-gate` and `halo-access`.
  - `e2e/halo-access.component.spec.ts`: `['Chat', 'Design', 'Development']`.
  - `e2e/workspace-claude-session.component.spec.ts`: its stubs say
    `type: 'chat'`, and it posts `type: 'chat'`.
  - `e2e/sidebar.component.spec.ts`: one assertion that a `chat` story row
    shows the message icon (`svg.lucide-message-square`) and a development
    row keeps the bookmark (`.halo-type-icon--story`).
- Also run `npm run lint`. For the component layer, run only the touched
  specs (`npm run test:pod -- <specs>` in the pod).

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

- **The story type's value is renamed too (`claude` → `chat`).** The
  developer asked for this in the planning chat. It adds the backend change
  and a data migration.
- **Screenshots are in Halo, not in the GitHub MR.** The developer chose
  Halo's Screenshots panel. The build cannot edit the MR description, and
  the screenshot folder is never committed.
- **The change reaches User Preferences too.** The toggle and the Default
  Work Item preference share their labels and their order, so that
  preference also reads Chat · PRD and Stories · Design · Development.
- **Some "Claude" wording stays.** The "CLAUDE" badge and the Chat session's
  placeholder and lead copy ("Ask Claude…", "An open chat with Claude…") are
  not changed.

## Left out

- The agent and the agent wire contract: they do not carry this value.
- `claude_idle`, the `claude` phase and role, and the Go and TS identifiers
  named after Claude (see Decisions).
