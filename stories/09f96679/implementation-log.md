# Implementation log — /new toggle: Chat first and default, Design before Development

## What changed

### harel-pdlc-frontend
- New's toggle now reads **Chat · PRD and Stories · Design · Development**.
  "Claude" is renamed **Chat**. Chat comes first, so it is what New opens on
  when no Default Work Item is set (`newItemModel.ts` `newFlows`,
  `NEW_FLOW_LABELS`, `NewEpicPage.tsx` `FLOW_COPY`).
- User Preferences › Default Work Item uses the same order
  (`defaultWorkItem.ts` `WORK_ITEMS`). A value saved as `claude` before the
  rename is read as `chat`.
- The story type is now `'chat'` (it was `'claude'`): `types.ts`, `StoryTypeBadge.tsx`,
  `workspaceModel.ts` (`itemVisibleInView`, `parseStoryType`),
  `WorkspaceConversation.tsx`.
- Sidebar: a Chat session's row shows lucide `MessageSquare`, the message icon
  Halo already uses, with the existing `.halo-type-icon` sizing. Every other
  row keeps `WorkItemTypeIcon` (`HaloSidebar.tsx`).
- Tests: unit tests (`newItemModel`, and the `'chat'` fixtures in `workspace`,
  `workspace-work-list` and `notifications`). Component specs: `new-item`,
  `halo-access`, `halo-workspace`, `halo-workspace-create-epic-gate`,
  `sidebar` and `workspace-claude-session`. Specs that relied on PRD and
  Stories being the default now click it first. `sidebar.component.spec.ts`
  has a new test: a chat row shows the message icon and a story row keeps the
  bookmark.
- Docs: `docs/journeys/workspace.md`, `docs/architecture.md`, `docs/index.md`.

### harel-pdlc-backend
- `domain.StoryTypeClaude = "claude"` is now `domain.StoryTypeChat = "chat"`,
  and every use is renamed. `POST /api/features` now answers
  `type must be "development", "design" or "chat"`.
- `migrations.sql`: an idempotent update moves every `features.story_type`
  row from `'claude'` to `'chat'`. Its reversal is noted beside it.
- Tests: the tests that use the constant are renamed. The HTTP test now posts
  `"type":"chat"`. New test: `TestMigrationRenamesTheClaudeStoryTypeToChat`
  stores a row as `claude`, replays the migrations twice and reads `chat`
  both times.
- Docs: `claude-session.md`, `endpoints.md`, `frontend-api-contract.md`,
  `domain-model.md`, `persistence.md`.
- `agent-wire.json` and `openapi.json` do not change, so `wire-verify` and
  `api-verify` stay green.

**Deploy as a pair.** The backend now accepts only `chat`. With an old
frontend, creating a Chat session gets a 400. With an old backend that still
has `claude` rows, the new frontend throws on those rows (`parseStoryType`).

## What I ran
- Backend:
  - `gofmt -l` is clean. `go vet` passes on the touched packages.
    `make wire-verify api-verify` passes.
  - `go test` passes on `./internal/domain ./internal/httpapi ./internal/workflow ./internal/repoguard`,
    using the local dev Postgres (`halo-deps-postgres-1` on port 5433).
  - The new migration test and the archive-sweep and KPI store tests pass.
  - The full `./internal/store` run has one failure:
    `TestTheSchemaHoldsNoWorkItemsAndOneArtifactPerType`, on the
    `trace_ledger.work_item_id` column. It fails the same way with my change
    stashed: the shared local test database still has that leftover column.
    It is not caused by this change.
- Frontend:
  - `npm run lint` is clean. `npm run test:unit`: 863 passed, 0 failed.
  - Playwright component layer: all 11 specs that open New or that I touched
    pass (129 tests). They ran on the user's installed Chromium headless shell
    (`PLAYWRIGHT_BROWSERS_PATH`); no browser was downloaded.
- Screenshots: taken with a throwaway Playwright spec on the stubbed
  component setup. The spec was deleted and not committed.
  `new-page-chat-default.png` shows New open on Chat, in the new order.
  `sidebar-chat-icon.png` shows a Chat row with the message icon above a story
  row with the bookmark.

## Departures from the plan
- None in the code. As the plan says, the screenshots are on the story in
  Halo, not in the GitHub MR description.
- Not in the plan's spec list, but changed:
  - `sidebar.component.spec.ts` "New opens a page that creates the epic" now
    picks PRD and Stories first.
  - `halo-workspace.component.spec.ts`: its `openNewEpic` helper now checks
    that the name field has focus when New opens, then picks PRD and Stories.
    That click moves focus to the toggle, so one test's focus assertion moved
    into the helper.

## Not verified
- The full backend `go test ./...` and the full frontend component suite were
  not run here. The platform's test layers run them.
- The migration was not run against a real deployed database. It was only
  replayed in the isolated test schema.

## Fix round 1 (review findings)

### Fixed
- **F-7594c7cd: a `claude` row written after the migration.** The migration
  runs only when the schema file's digest changes. A row that a build still
  on the old value writes after it (a rolling deploy, api/worker version
  skew) would stay `claude`. Reads now treat that value as Chat:
  - `domain.LegacyStoryTypeClaude = "claude"` is new.
    `NormalizeStoryType` maps it to `chat`, and so does `scanFeature`. So
    every row the API serves and the workflows read says `chat`, and the new
    frontend's `parseStoryType` never sees `claude`.
    `StoryWorkflowStart` sends the row to `ClaudeSessionWorkflow`.
  - The idle sweep (`ListIdleStories`) and the KPI dataset leave out both
    values.
  - A create still refuses `claude`, as the plan says.
  - Tests:
    - `TestKnownAndNormalizeStoryType` gains the legacy case.
    - New: `TestALegacyClaudeRowWrittenAfterTheMigrationReadsAsChat` (the
      read, and the row left out of the KPI dataset).
    - The idle-sweep test gains a legacy session that it leaves alone.
  - Still open: a browser tab still running the old bundle throws on `chat`
    rows until it reloads. A backend-only rollback reads `chat` rows as
    development stories unless the migration's reversal is run (it is noted
    in `migrations.sql`). Fixing either would mean keeping both values
    everywhere, which the plan's decision rules out.
- **F-80b4f71b:** new test in `new-item.component.spec.ts`: Chat, picked by
  default, posts `{type: 'chat', …}` and Starts with no run mode.
- **F-c5f6fcab:** new test in the same file: a Default Work Item saved as
  `claude` shows Chat checked in User Preferences, New opens on Chat, and no
  `console.error` is logged. I removed the mapping for one run and the test
  failed, so it catches a regression.
- **F-cd6a9787:** the backend docs `claude-session.md` (its Source of truth
  header) and `docs/index.md` now say `chat` / `StoryTypeChat`.
  `persistence.md` and `claude-session.md` also describe the legacy read.
- **F-24bbc56e:** updated `docs/journeys/settings.md`, the access table in
  `docs/journeys/workspace.md` (a row for New › Chat, every member), the
  `StoryType` comment in `types.ts` and the toggle comment in
  `NewEpicPage.css`.

### Left as they are (the developer decided these in planning)
- **F-2ac191e8, screenshots not in the MR:** in planning the developer chose
  Halo's Screenshots panel instead of the MR. They are on the story as
  `new-page-chat-default.png` and `sidebar-chat-icon.png`. The build cannot
  attach images to the GitHub MR.
- **F-1c9661db, the backend rename goes beyond the story:** the developer
  asked for it in planning, and the plan was approved with it.

### What I ran
- Backend:
  - `gofmt` and `go vet` are clean. `make wire-verify api-verify` passes.
  - `go test` passes on `./internal/domain ./internal/httpapi ./internal/workflow`.
  - The store tests for legacy, Claude, idle and KPI pass, against the local
    dev Postgres.
- Frontend:
  - `npm run lint` is clean.
  - `e2e/new-item.component.spec.ts`: 17 passed.

## Fix round 2
- **F-51ad9beb (fixed):** `docs/workflows/claude-session.md` now says Claude
  mode is **Chat**, the first option on New and the one New opens on (Chat ·
  PRD and Stories · Design · Development). It used to call it the fourth
  option. This is a docs-only change and needed no test run.
- **F-2ac191e8, F-1c9661db (left open):** these are the developer's planning
  decisions (screenshots in Halo's panel; the backend rename of the story-type
  value). Round 1 above gives the reasons.
