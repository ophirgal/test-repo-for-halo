# HLD — HALO-159: One-click Publish to Jira from the stories card

## 1. System Overview

- **What.** The epic's second and third PO gates (approve stories, then publish) become one gate: the stories card offers **Publish to Jira** (primary) and **Request changes** (secondary). One click, with no confirm dialog, signals the publish. The epic goes straight to `epic_publishing`, then `epic_published` (locked).
- **Problem.** Today the stories travel `epic_stories_defining` → *approve-stories* → `epic_stories_approved` → *publish* (plus a "Yes, publish" confirm) → `epic_publishing`. The middle state adds a click, gives epics a state to get stuck in, and adds an extra step to the "Need you" list.
- **Responsibilities by repo.**
  - Backend: the single gate, workflow semantics, API contract, workspace attention, docs.
  - Frontend: the combined card, the progress view and the contract mirror.
  - Infra: the e2e harness walking the new journey.
  - Agent and marketplace: prompt and skill text that still describes three steps.
- **What does not change.** What the publish writes to Jira and Confluence, who may approve, the PRD gate, rewind, and the gate-closed reasons (spec Non-Goals; FR13).
- **Spec vs. code.** The spec's description of the code (spec §1) was checked and holds:
  - `WorkspaceConversation.tsx:1012-1040` (Step 3 card) and `:1063-1085` (stories card with the "next step" sentence at `:1069`);
  - `StatusEpicStoriesApproved` (`internal/domain/feature.go:110-115`);
  - `epicStoriesApprovalGate` (`internal/httpapi/epic.go:1311`);
  - `harel-agent/src/halo_agent/prompts/epic.md:7-10`.

  The code also shows that the three-step wording appears in more places than the spec names. The design covers all of them:
  - `harel-agent/src/halo_agent/prompts/epic_stories.md:9-10`;
  - `harel-pdlc-marketplace/plugins/po-toolkit/skills/epic-prd/SKILL.md:18` and `plugins/harel-po/skills/epic-prd-he/SKILL.md:28`;
  - the infra e2e harness, which calls `approve-stories` (`e2e/pdlc_e2e/api.py:276`, `drivers.py:213`, `tests/live/conftest.py:174`, `tests/live/test_live_epic.py:61`).

## 2. Architecture Overview

- **Epic workflow** (`harel-pdlc-backend/internal/workflow/epic.go`, `runEpicReview`, about lines 572-790):
  - The stories review loop (`review(storiesTurn, approveStoriesChannel, approvePRDChannel, approveChannel)`, about line 739) today drops the publish signal (`SignalApprove`).
  - After the change, a publish signal received during the stories review ends the review and goes straight to `MarkEpicPublishing` → `finalizeEpic` (`PublishEpicStories`). It skips `ApproveStories` and the publish wait.
  - The change is versioned on that path only, with a new `workflow.GetVersion` change id read where a publish signal arrives during the stories review. Histories recorded before the change, which dropped such a signal, replay unchanged. This is the same "read only on that path" pattern as `epicStoriesPRDEditChange` (`epic.go:55-59`).
  - Runs already waiting at the publish wait (`epic_stories_approved`) keep that wait. It already accepts `SignalApprove`, which covers FR11.
- **Epic HTTP gate** (`internal/httpapi/epic.go`):
  - `epicApprovalGate` (the `canPublish` predicate, about line 1338) becomes the one gate. It is open in the stories stage when the stories are publishable, from `epic_stories_defining` / `epic_prd_approved` / `escalated` (stories stage), exactly where `epicStoriesApprovalGate` opens today, and from `epic_stories_approved` (FR11 / A4).
  - Its closed-gate reasons are today's stories-gate reasons (turn running, no stories, invalid stories, backlog not synced, spend cap, stopped). The sentence "Approve the user stories first…" disappears.
  - `publishEpic` (about line 599) keeps its live backlog read (`epicPageReadable`) and signals `SignalApprove`.
  - `approveEpicStories`, its route (`server.go:493`), its apidoc entry (`apidoc.go:173`) and the epic view's `canApproveStories` / `storiesApprovalBlockedReason` fields are removed.
- **Workspace attention** (`internal/httpapi/workspace.go:34-35, 386-410`): one reason, `publish_epic`, labelled as a single step ("Publish to Jira or request changes"). `approve_epic_stories` is removed.
- **Monitoring blueprint** (`internal/monitoring/blueprint.go:376-383`): one stories gate for new runs. `ApproveStories` stays as an optional station so old histories still map.
- **Frontend** (`harel-pdlc-frontend/src/halo/workspace/conversation/WorkspaceConversation.tsx`, `conversationModel.ts`, `EpicWorkCard.tsx`, `submitLatch.ts`, `src/halo/workspace/workspaceModel.ts`, `src/lib/api.ts`, `src/lib/types.ts`, `contracts/openapi.json`, `src/lib/api.generated.ts`): one stories card driven by `canPublish` / `publishBlockedReason`. The Step 3 card, the confirm dialog, the Approve stories mutation and the separate publish step in the progress view are removed.
- **E2E harness** (`harel-pdlc-infra/e2e/`): walks PRD → backlog → `publish`, waiting on `canPublish`.
- **Agent prompts** (`harel-agent/src/halo_agent/prompts/epic.md`, `epic_stories.md`) and **marketplace skills** (`epic-prd`, `epic-prd-he` SKILL.md): wording only.
- **Unchanged and consumed as is:**
  - `PublishEpicStories` (`internal/workflow/activities_epic_publish.go:72`), already idempotent by persisted refs;
  - `resumeEpicChat` (`epic.go:815`);
  - rewind (`rewind.go`), stop (`stop.go`) and archive, which keep handling `epic_stories_approved` for transitional rows;
  - the `auth.CapEpicApprove` gate on `/publish` (FR10).

## 3. Data Flow Design

**Happy path (new run).**
1. The PO approves the PRD (unchanged). The agent drafts the backlog, and the epic is `epic_stories_defining`.
2. `GET /api/epics/{id}` returns `canPublish=true` once the stories are publishable. The card shows Publish to Jira and Request changes.
3. The click sends `POST /api/epics/{id}/publish` (sync). The handler runs:
   - the pure gate;
   - one live backlog read and parse (409 on a page that is gone, unreadable or off-template, as today);
   - `SignalApprove` to the workflow, then `202 {"status":"publishing"}`.
4. Async, in the workflow: the stories review receives the publish signal, then runs `MarkEpicPublishing` (`epic_publishing` plus a system message), then `PublishEpicStories` (Jira Epic, Stories, links, the `AI-Factory` label, PRD/backlog page updates, as today), which ends at `epic_published`. Then product-memory extraction and the run critic run, as today.
5. The UI polls. While `epic_publishing`, the card reads "Publishing the stories" and the button is disabled with a spinner.

**Request changes.** The UI opens the composer (the existing request-changes affordance). `POST /messages` regenerates the stories in the review loop, as today. Nothing reaches Jira.

**Transitional epic at `epic_stories_approved`** (FR11):
- The running workflow is parked at the publish wait.
- `canPublish` is true and the combined card shows. The click sends `SignalApprove` to the existing wait, which publishes.
- A message reopens the break down as today (`ReopenEpicBreakDown`). The next publish then goes through the new review path.

**Failed publish.**
1. `onEpicChatFailure` sets `chat_failed` with the reason, and the existing Retry banner shows.
2. Retry (`resumeEpicChat`) restores `epic_stories_defining`, or `epic_stories_approved` for an epic that failed from there (A4), and restarts the run.
3. The combined card returns, and one click republishes. `PublishEpicStories` skips the Epic and every Story whose ref is persisted (FR7).

**Double click / second PO.**
- The UI single-submit latch sends one request.
- A second request that lands before `MarkEpicPublishing` sends a second signal. It is buffered and never received (the review has ended), so it causes no second publish.
- Once `epic_publishing`, the gate answers 409 "The stories are being published."

## 4. Component Breakdown

| Component | Responsibility | Inputs / Outputs | Repo |
| --- | --- | --- | --- |
| Epic workflow stories stage | Accept the publish signal during the stories review, versioned on that path; keep the publish wait for resumed or transitional runs | Signals `approve`, `userMessage`, `extendBudget` → activities `MarkEpicPublishing`, `PublishEpicStories` | harel-pdlc-backend |
| Single publish gate + handler | `canPublish` / `publishBlockedReason` as the one stories gate; remove `approve-stories` | Epic row and gate inputs → epic view JSON; `POST /publish` → 202/409 | harel-pdlc-backend |
| Workspace attention | One "publish to Jira or request changes" step | Epic + gate → attention item `publish_epic` | harel-pdlc-backend |
| Backend docs + OpenAPI | Journey, endpoint and contract docs describe two gates | `docs/workflows/v2/product-owner-journey.md`, `docs/api/endpoints.md`, `docs/api/frontend-api-contract.md`, `docs/architecture/domain-model.md`, `docs/api/openapi.json` | harel-pdlc-backend |
| Combined stories card + progress | FR1–FR3, FR6, FR8–FR12 in the UI | Epic view → card states (closed / open / read-only / publishing / failed / published) | harel-pdlc-frontend |
| E2E harness | The live epic journey without `approve-stories` | Backend API → test assertions | harel-pdlc-infra |
| Epic agent prompts | Describe one stories gate | Prompt text | harel-agent |
| PO skills | Describe one stories gate | SKILL.md text | harel-pdlc-marketplace |

## 5. Interface Contracts

- **`POST /api/epics/{epicID}/publish`**: same route, capability (`epic.approve`), body (optional `{note}`) and success response (`202 {"status":"publishing"}`). It now opens from the stories review as well as from `epic_stories_approved`.
  - `409` + the gate sentence while closed: turn running, no stories, invalid story, backlog not synced, spend cap, stopped, PRD not approved, being published, locked.
  - `409` on the live backlog read (gone / unreadable / off-template, naming the row) as today.
  - `409 code:"run_ended"` on a gone run, as today.
  - 403 without the capability, as today.
- **`POST /api/epics/{epicID}/approve-stories`**: removed (the router answers 404/405). It is removed from `apidoc.go` and `docs/api/openapi.json`.
- **Epic view (`GET /api/epics/{id}`, list)**: `canPublish` / `publishBlockedReason` are the single stories gate. `canApproveStories` and `storiesApprovalBlockedReason` are removed. `canApprovePrd` and the other fields are unchanged.
- **Workspace summary attention**: reason kind `publish_epic` with a single-step label. Kind `approve_epic_stories` is no longer emitted.
- **Temporal signals**: no new signal. `SignalApprove` gains meaning during the stories review (versioned). `SignalApproveStories` stays declared and handled for histories already in flight, and no API sends it.
- **Statuses**: no status is added or removed. `epic_stories_approved` stays in the enum for transitional rows; new runs never write it.
- **Cross-repo**:
  - the frontend vendors the regenerated `docs/api/openapi.json` (`npm run contract:generate`);
  - the e2e harness reads `canPublish`;
  - no agent wire change (`agent-wire.json` is untouched).

## 6. Key Technical Decisions

1. **Reuse `/publish` and `SignalApprove`; add no new endpoint or signal.** Runs parked at the publish wait already accept it (FR11 needs no migration).
   - *Rejected:* a new endpoint plus a new signal, which in-flight runs would not hear.
   - *Rejected:* an API that sends `approveStories` then `approve` back to back, which keeps the dead middle state alive and relies on signal ordering.
2. **Version the workflow change on the path only.** Read a new change id where a publish signal arrives during the stories review. In-flight runs sitting in the stories review take the new behaviour on their next live publish signal, and old histories that dropped such a signal replay deterministically. `internal/workflow/replay_test.go` is the gate.
3. **Remove `approve-stories` and the `canApproveStories` fields** rather than keeping them as deprecated aliases (spec A5). No screen offers a separate approval, and a dead route would let an API client re-create the middle state.
   - *Trade-off:* a frontend build older than the frontend ticket loses its Approve stories button once the backend lands. Mitigation: the backend and frontend PRs merge together, backend first (§7).
4. **No data migration of `epic_stories_approved` rows.** Their workflow is parked at the publish wait, which already publishes on one click. Rewriting the status would desynchronize row and run.
5. **Keep the canned-epic `publish` step** (`POST /api/dev/canned-epics`). It now loads the transitional `epic_stories_approved` state, which is how FR11 is exercised. Its docs change from "waiting for publish" to "a transitional approved epic".
6. **FR7 is verified, not rebuilt (spec A6).** `PublishEpicStories` already skips a persisted Epic ref and every Story whose ref is persisted, and it re-links without duplicates. The backend ticket adds a test for the partial-failure-then-retry path through the new single gate.

## 7. Risks & Constraints

- **Temporal non-determinism.** An unversioned change to the stories review would break replay of histories that dropped a publish signal during review. Mitigation: path-scoped `GetVersion` plus a replay test over a pre-change history.
- **Merge order.** After the backend lands and before the frontend lands, a develop build serves an old UI that reads `canApproveStories` (now absent). Approve stories is then hidden, and the Step 3 card shows only for transitional epics. The window is short, and develop is not production.
  - The backend PR must merge first. The frontend PR's contract regeneration depends on the backend's committed `openapi.json`.
  - The infra e2e PR depends on the backend too.
- **Orphan tickets (FR7 edge).** A Jira issue created whose key was lost before it was persisted (a crash between create and save) is not recovered on retry. This gap was accepted in HALO-116 and is not widened here (see A-T2).
- **Security / authorization.** Unchanged. `/publish` stays behind `auth.CapEpicApprove` + `epicProject`. The click is still the human approval, so no gate is bypassed.
- **Scale.** No new reads. The pure gate still runs per list poll, and the live backlog read happens only on the click.
- **Gates per repo.**
  - Backend: `make vet`, `make wire-verify`, `make api-verify`, `make build` and the Go tests (`.github/workflows/ci.yml`).
  - Frontend: `npm run lint` (contract assertions), `npm run test:unit`, `npm run contract:verify`, `npm run build` and Playwright component specs.
  - Infra: `make e2e-unit`, `make e2e-collect`.
  - Agent: `python -m halo_agent.wire verify`, pytest.
  - Marketplace: `make test`.
  - Each repo's CLAUDE.md "docs follow the behaviour" rule applies.

## 8. Assumptions

- **A-T1.** In the epic workflow, an in-flight run in the stories review with no publish signal yet received takes the new path on its first live publish signal. This is standard Temporal versioning: no marker in history means the version is decided at the call site. If wrong, replay tests fail in CI, not in production.
- **A-T2.** FR7's "exactly one ticket" is met by the existing ref-based idempotency (spec A6). The HALO-116 lost-key orphan is out of scope. If the PO wants it closed, that is a separate change to the tracker adapter (a search by label/summary before create).
- **A-T3.** The exact card heading and paragraph are chosen in development (spec A1). They must say that the click writes to Jira now and locks the epic, mention Request changes, and must not contain "next step" or "Step 3".
- **A-T4.** The Confluence PRD page of the epic HALO-158 was not read (the spec did not read it either). The design relies on the FR-1…FR-14 the approved spec quotes.
