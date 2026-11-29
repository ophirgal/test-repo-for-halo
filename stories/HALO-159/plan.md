# Implementation plan — HALO-159: one-click Publish to Jira from the stories card

## Context

HALO-159 (epic HALO-158) merges the epic's second and third PO gates, approve stories and then publish, into one gate. The stories card offers **Publish to Jira** (primary) and **Request changes** (secondary). One click, with no confirm dialog, publishes the epic and its stories and locks the epic. The middle state `epic_stories_approved` stops being a stop on the journey. Epics already parked there, or failed from there, publish in one click. The "Need you" list and the epic status describe one step, and the prompts and docs stop describing three steps. What the publish writes, who may approve, the PRD gate and rewind stay as they are.

The work spans five target repos, each on branch `halo/feat/halo-159-20261129-161820` cut from its frozen target branch:
- `harel-pdlc-backend`, `harel-pdlc-frontend`, `harel-pdlc-infra` and `harel-agent`: `develop`.
- `harel-pdlc-marketplace`: `main`.

`spec.md` (the 13 acceptance criteria, AC1–AC13), `hld.md` (the design) and `work-items.md` (t1–t5) sit beside this file in `stories/HALO-159/`.

## Research findings

**Backend: epic workflow (`internal/workflow/epic.go`)**
- Signal channels are declared at `:572-576`.
- `drop` (`:581-590`) receives and discards a gate signal that does not belong to the current wait.
- `review(fns, approveSig, dropSigs...)` (`:595-646`) loops on user message / own approve / drop / extend.
- The stories stage calls `review(storiesTurn, approveStoriesChannel, approvePRDChannel, approveChannel)` (`:739`). A publish (`SignalApprove`) sent during the stories review is dropped today.
- The `ApproveStories` activity follows (`:744`), then the publish wait (`:750-775`). The publish wait accepts `approveChannel`, and a user message there reopens the breakdown.
- After the loop: `state.Approved = true`, then `MarkEpicPublishing` (`:788`), then `finalizeEpic` (`:792`, `:880`).
- The resume-at-publish-gate path (`storiesApproved`, `epicResumeStoriesApprovedVersion`, `:699-703`) and the canned `publish` gate (`:719-727`) also run `ApproveStories`. Both stay.
- Precedent for a path-scoped version read: `epicStoriesPRDEditChange` (`:56-60`, read at `:307`), plus the other `GetVersion` sites at `:138`, `:222`, `:386`, `:518`, `:777`.
- Signals: `SignalApprove = "approve"` and `SignalApproveStories = "approveStories"` (`internal/workflow/types.go:86-97`). The doc comments there describe three gates.

**Backend: failure and retry path**
- `onEpicChatFailure` (`epic.go:850`) marks `chat_failed`.
- The store records `blocked_from_status` as the status the epic failed in (`internal/store/postgres.go:1759`, `:1778`).
- `resumeEpicChat` (`internal/httpapi/epic.go:815-830`) restores the status as follows:
  - `epic_stories_approved` with `storiesApproved=true` when `StoriesApprovedWhenFailed()` holds (`internal/domain/epic.go:175`);
  - `epic_stories_defining` for any other stories-stage failure, a failed `epic_publishing` included. That run restarts with a proactive breakdown turn.
- This is today's behaviour, and the change keeps it.

**Backend: HTTP gate (`internal/httpapi/epic.go`)**
- `epicView` (`:58-100`) carries `CanPublish` / `PublishBlockedReason` (`:63-67`) and `CanApproveStories` / `StoriesApprovalBlockedReason` (`:90-96`), filled at `:1120-1128`.
- `publishEpic` (`:604-636`) runs, in order:
  1. `loadActiveEpic`;
  2. `loadEpicGateInputs`;
  3. `epicApprovalGate`;
  4. `epicPageReadable(..., EpicPageBacklog)`;
  5. signal `SignalApprove`;
  6. `202 {"status":"publishing"}`.
- `approveEpicStories` (`:643-670`) is the same handler on `epicStoriesApprovalGate` and `SignalApproveStories`.
- `epicStoriesApprovalGate` (`:1311-1340`) holds today's stories-gate rules, in order:
  1. stopped;
  2. stories approved;
  3. `"The stories are being published."`;
  4. chat open;
  5. locked;
  6. `"Approve the PRD first — …"`;
  7. spend cap;
  8. turn running;
  9. `epicStoriesPublishable`.
- `epicApprovalGate` (`:1346-1368`) opens only at `epic_stories_approved` and carries `"Approve the user stories first — publishing sends the approved stories to Jira and locks the epic."` (`:1359`, `:1364`).
- `epicStoriesPublishable` (`:1370+`) is shared by both gates.
- `postEpicMessage` calls `ReopenEpicBreakDown` on `epic_stories_approved` (`:586`).
- Route: `server.go:493` (`auth.CapEpicApprove` + `s.epicProject`).
- API doc entry: `apidoc.go:173`. `apidoc_test.go` walks the live router.

**Backend: workspace and monitoring**
- Workspace attention kinds are at `internal/httpapi/workspace.go:34-35` (`approve_epic_stories`, `publish_epic`).
- `epicFactoryWorking` (`:388-396`) treats `epic_stories_approved` as waiting on the PO.
- `epicWaitingOnPO` (`:403-410`) emits `publish_epic` "Publish the approved user stories to Jira", then `approve_epic_stories` "Review and approve the user stories".
- Monitoring blueprint, epic stations (`internal/monitoring/blueprint.go:376-383`): `namedGate(GateApproveStories, "PO approves the stories")`, `minorAct("ApproveStories", …)`, `gate("PO publishes the stories")`, then `MarkEpicPublishing`.
- `GateApproveStories` is declared at `:53-55` and mapped to a developer action at `:650`.
- `internal/monitoring/state.go:420` comments on the positional gate reading `ApproveStories`.

**Backend: tests and gate**
- Workflow env tests: `internal/workflow/epic_test.go`. Examples are `TestAnApproveDuringThePRDStageIsDropped` `:756`, `TestApprovedStoriesReopenOnAMessageAndPublishOnlyAfterAFreshApproval` `:1062`, `TestARestartWithApprovedStoriesResumesAtThePublishGate` `:1141`, and `TestAPreCriticPublishReplaysWithoutThePORunCritic` `:696` (the `OnGetVersion` pattern). Others: `epic_canned_test.go`, `stop_gates_test.go`, `step_budget_epic_test.go`, `epic_backlog_repair_test.go`, `epic_research_test.go`.
- Replay:
  - `internal/workflow/replay_test.go` replays `testdata/replay/*.json`. It already holds `epic-stories-publish.json` and `epic-stories-escalated-approve-reopen.json`, which use approveStories.
  - Histories are recorded by `//go:build replaygen` files (for example `replay_gen_publish_ask_test.go`) against `temporal server start-dev`.
- FR7 idempotency is already covered at the activity layer:
  - `TestPublishEpicStoriesRetryResumesWithoutDuplicates` (`activities_epic_publish_test.go:781`);
  - `…ResumesBetweenTwoRowsWithoutADuplicate` `:861`;
  - `…RecognizesARetitledStoryByRef` `:1218`.
- HTTP tests: `epic_gate_test.go`, `epic_detail_test.go`, `epic_turn_gate_test.go`, `epic_publish_page_test.go`, `run_ended_test.go`, `workspace_test.go`, `stop_message_test.go`, `epic_archive_test.go`. Monitoring tests: `internal/monitoring/state_test.go`, `blueprint_test.go`.
- Gate (`.github/workflows/ci.yml`, `Makefile:15-29`): `go mod verify`, `make vet`, `make wire-verify`, `make api-verify`, `make test GOTESTFLAGS=-race` (Postgres service, `HALO_TEST_REQUIRE_DB=1`), `make build`, plus a Windows job. There is no `.factory/testing.md`.
- Docs with three-gate text: `docs/api/endpoints.md`, including the canned-epics row at `:796`; `docs/api/frontend-api-contract.md`; `docs/workflows/v2/product-owner-journey.md`; `docs/workflows/v2/streaming-documents.md`; `docs/workflows/v2/decisions-to-revisit.md`. `docs/proposals/single-system-of-record.md` also mentions the gates, but it is a proposal and outside t1's Owns.

**Frontend (`harel-pdlc-frontend`)**

`WorkspaceConversation.tsx`:
- The `approveStories` mutation (`:323-330`) has `storiesLatch` and `approveStoriesGate` (`:343-346`).
- The `gate` derivation is at `:347-355`. Props reach `EpicThread` at `:484-487` and `:774-825`.
- `confirmPublish` state is at `:832`. `approved = epic.status === 'epic_stories_approved'` is at `:871`, `publishInFlight` at `:876`, `approvingStories` at `:878`.
- The escalated notice uses `canApproveStories` (`:967-972`). The approval block condition is at `:1008`.
- The Step 3 card (`:1011-1046`, `data-testid="approval-publish"`) contains the confirm row (`:1029-1037`: `Yes, publish` / `Not yet`).
- The stories card (`:1062-1086`, `data-testid="approval-stories"`) has heading `Step 2 needs your approval` and the "nothing is sent to {tracker} until you publish in the next step" sentence at `:1069`. Its `Approve stories` button is at `:1074-1081`, and `ChangeRequestLink` at `:1082-1084`, `:1245-1252`, with text `Or, tell Halo what to change`.
- The publish confirm copy lives here, not in `decisionCopy.ts`.

`conversationModel.ts`:
- The three-step header is at `:7-22`, with `EpicJourneyStepId` including `'publish_stories'`.
- `COMPOSER_OPEN_STATUSES` is at `:120` and `EpicGate` at `:158-165`.
- `journeyFromEpic` (`:178-273`) contains the breakdown step (`:221-245`) and the separate publish step (`:246-264`).
- Other sites: `epicParkedOnRun` `:336`, `epicEmptyThreadCopy` `:371-381`, `epicMessagesForStage` splitting on `'User stories approved'` (`:432-447`), `EPIC_STAGE_GATES` `:595`, `epicWorkStage` `:599-607`, `visibleWorkSteps` `:696-704`, `epicRewind` `:924`.

Other source files:
- `EpicWorkCard.tsx:91-114`.
- `submitLatch.ts:45-48` (`epicSubmitKey` includes `canApproveStories`).
- `workspaceModel.ts:59-69`, `:490-501`. The label comes from the backend.
- `src/lib/api.ts`: `publishEpic` at `:668-675`, `approveEpicStories` at `:682-687`.
- `src/lib/types.ts:1015-1070`.
- `src/lib/api.contract.ts:368-369` mirrors `Epic` / `EpicDetail` as wholes. `tests/unit/api-contract.test.ts` holds the `NOT_CALLED_BY_THE_SPA` rule.
- Generated, never hand-edited: `contracts/openapi.json`, `src/lib/api.generated.ts`.

Frontend tests and gate:
- Unit tests: `tests/unit/workspaceConversation.test.ts` (`:60`, `:247`, `:261-325`, `:508-546`, `:696-715`, `:854-883`, `:925-961`), `submitLatch.test.ts:17-24`, `feedbackModel.test.ts:14`, `notifications.test.ts`.
- Playwright component specs: `workspace-conversation`, `send-icon-animation`, `halo-workspace`, `halo-capability-controls`, `workspace-epic-extend`, `workspace-run-ended`, `epic-run-timeline`, `work-card-stability`, `notifications`, `workspace-epic-removal`, `workspace-rewind`.
- Fixtures: `e2e/halo-workspace.fixtures.ts` (`:169-172`, `:266-270`, the approve-stories route `:996-1005`).
- Real-backend spec: `e2e/factory/epic-to-tracker.e2e.spec.ts:175-183`.
- Gate (`.github/workflows/ci.yml`): `npm ci`, `npm run lint`, `npm run test:unit`, `npm run contract:verify`, `npm run build`, then the Playwright `component` project in 4 shards. There is no `.factory/testing.md`.
- Docs: `docs/journeys/workspace.md` (`:443-464`, `:838-894`, `:1154-1192`, `:1534-1566`, `:2208`, `:2232-2235`) and `docs/architecture.md:511-522`, `:639`.

**Infra (`harel-pdlc-infra`)**
- `e2e/pdlc_e2e/api.py`: `approve_epic_stories` at `:274-276`; `publish_epic` at `:278-281`, whose docstring is stale.
- `e2e/pdlc_e2e/drivers.py:184-228` (`drive_epic_to_ready`, waits on `canApproveStories` at `:211-218`, calls it at `:219`) and `:416-429`.
- `e2e/tests/live/conftest.py:7-10`, `:171-184`.
- `e2e/tests/live/test_live_epic.py:55-72` (`:61` asserts `canApproveStories`).
- `e2e/README.md:68`, `:177-185`, `:243`.
- `docs/pdlc-journeys.md:120-132` already shows a single publish gate.
- `.factory/testing.md`: `test-gate: make e2e-unit`, `local-test-gate: make e2e-unit`. CI also runs `make e2e-collect` (`ci.yml:50`, `:56`). `scripts/tests/test_e2e_session_fixtures.py:229-234` asserts no bare `/approve"` route.

**Agent (`harel-agent`)**
- `src/halo_agent/prompts/epic.md:7-10`: "which the product owner approves separately and the platform then publishes to Jira".
- `src/halo_agent/prompts/epic_stories.md:9-10`: "the product owner approves the stories and the platform publishes every story to Jira".
- No test pins either sentence (grep over `tests/`).
- Gate (`.factory/testing.md`, `ci.yml:50-54`): `python -m halo_agent.wire verify && python -m pytest -q -m "not integration" --ignore=tests/integration`; `local-test-gate: ./dev.sh test`.

**Marketplace (`harel-pdlc-marketplace`)**
- The Epic breakdown rows to change are `plugins/po-toolkit/skills/epic-prd/SKILL.md:18` and `plugins/harel-po/skills/epic-prd-he/SKILL.md:28`. Both read "the PO approves the stories, and publish creates the Jira Stories".
- Plugins declare no version, and CI fails one that does (`README.md:48-51`), so there is no version bump.
- Gate: `make test` (`Makefile:13`, `ci.yml:39`), including `scripts/test-epic-prd-contract.sh`.

**Unknowns left**
- Whether a factory pod can start `temporal server start-dev` to record the pre-change replay history (see Risks).

## Locked decisions and assumptions

**Locked decisions**
- One gate, and no confirm dialog. Publish to Jira is primary and Request changes is secondary (spec FR1–FR3, A2).
- What the publish writes, authorization (`auth.CapEpicApprove` on `/publish`), the PRD gate, rewind, and the gate-closed conditions and their sentences stay unchanged (spec Non-Goals, FR9, FR13).
- Reuse `POST /api/epics/{id}/publish` and `SignalApprove`. Add no endpoint and no signal (hld §6.1).
- The workflow change is versioned only where a publish signal arrives during the stories review (hld §6.2).
- Remove `approve-stories`, `canApproveStories` and `storiesApprovalBlockedReason`, with no deprecated aliases (hld §6.3, spec A5).
- No data migration of `epic_stories_approved` rows. Their runs keep the publish wait, which already accepts `SignalApprove` (hld §6.4, FR11).
- Keep the canned `publish` step. It now loads a transitional approved epic (hld §6.5).
- FR7 is verified, not rebuilt (spec A6, hld §6.6). The HALO-116 lost-key orphan stays out of scope (hld A-T2).
- `epic_stories_approved` stays in the status enum. `SignalApproveStories` stays declared and handled for in-flight histories (hld §5).
- The attention kind is `publish_epic`, and `approve_epic_stories` is no longer emitted (hld §5).
- `docs/api/openapi.json` and the frontend's generated contract are regenerated, never hand-edited (backend `CLAUDE.md`, frontend `CLAUDE.md`).
- Merge order: the backend first, then the frontend and infra (hld §7).

**Assumptions**
- **A-P1: card copy.** Heading: "Publish the stories to Jira" (in flight: "Publishing the stories"; closed: "Publishing waits"). Paragraph: "Review the N stories. Publish to Jira writes them to Jira now, in build order, and locks this epic. To change anything first, use Request changes." Evidence: spec A1 and hld A-T3 leave the wording to development, within those rules. If it is wrong, it is a copy change only.
- **A-P2: the secondary action's label.** The existing `ChangeRequestLink` affordance stays, with the label "Request changes" on the stories card only (spec A2). Evidence: spec §4 and t2 AC1 name it "Request changes". If it is wrong, a label change only.
- **A-P3: the stories-stage gate key.** The frontend stories stage uses gate key `gate:approve`, labelled "PO publishes the stories", for new runs. `gate:approve-stories` stays readable for old histories. Evidence: the hld §2 blueprint decision. If it is wrong, an old run's timeline misplaces one step, which is cosmetic.
- **A-P4: splitting the thread by stage.** `epicMessagesForStage` keeps splitting on `'User stories approved'` for old threads. For new runs, which never write that marker, it also splits on `'Publishing the user stories to Jira.'`. Evidence: the backend system messages quoted in t1 AC2. If it is wrong, the publishing marker lands in the stories thread, which is cosmetic.
- **A-P5: the retry path for a new-run failure.** A publish failed from `epic_publishing` restores `epic_stories_defining`, and the restarted run drafts a breakdown turn before the card reopens. This is today's `resumeEpicChat` behaviour (`epic.go:820-827`). FR7's "exactly one ticket" holds through the ref-based idempotency, as long as the redraft keeps the story refs. Evidence: `TestPublishEpicStoriesRecognizesARetitledStoryByRef`. If it is wrong, the risk already exists today and is not widened here.
- **A-P6: the change id.** The new change id is `epicStoriesPublishInReviewChange = "epic-stories-publish-in-review"` (new). If it is wrong, it is a naming change only before merge.

## Solution proposal

**The workflow publishes from the stories review.** Extend `review` in `internal/workflow/epic.go` so the stories stage can accept `approveChannel` as a publish:
1. On receiving it, read `workflow.GetVersion(ctx, epicStoriesPublishInReviewChange, DefaultVersion, 1)` at that point only.
2. At version 1, end the review and report "publish now" with the note.
3. At `DefaultVersion`, log and drop it exactly as `drop` does today.

The PRD stage keeps dropping `approveChannel`, and the stories stage still accepts `approveStoriesChannel`, for histories in flight. In the stories loop:
- **Review ended by a publish:** set `approvalNote`, skip `ApproveStories` and the publish wait, and break straight to `state.Approved = true` → `MarkEpicPublishing` → `finalizeEpic`.
- **Review ended by `approveStories`:** keep the old path, which only a pre-change history or a buffered signal can take.

The resume and canned paths keep `ApproveStories` and the publish wait. That wait already publishes on `SignalApprove`, which covers FR11 and A4 with no migration. A second publish signal stays buffered in `approveChannel`, and nothing reads it after the review ends, so `PublishEpicStories` runs once.

**One HTTP gate.** Rewrite `epicApprovalGate` to own today's stories-gate rules:
- the stopped sentence;
- `"The stories are being published."`;
- locked;
- no active chat;
- `"Approve the PRD first — …"` outside the stories stage;
- spend cap;
- turn running;
- `epicStoriesPublishable`.

It also opens at `epic_stories_approved`. It is effectively `epicStoriesApprovalGate` minus its "already approved" case. Then:
- Delete `epicStoriesApprovalGate`, `approveEpicStories`, the route, the apidoc entry and the two view fields.
- Remove the "Approve the user stories first…" sentence.
- Leave `publishEpic` as it is (gate → live backlog read → `SignalApprove` → 202), with only its doc comment updated.
- Collapse the workspace attention to one `publish_epic` item labelled "Publish to Jira or request changes". It covers `epic_stories_approved` too.

The monitoring blueprint gets one stories gate, "PO publishes the stories", after `DraftEpicStories`. `GateApproveStories` and `ApproveStories` stay as optional stations so pre-change histories still map.

**The frontend renders one card.** Driven by `canPublish` / `publishBlockedReason`, it covers every stories-stage state: closed, open, read-only, publishing and transitional approved. Then:
- Remove the Step 3 card, `confirmPublish`, the `approveStories` mutation and latch, and the `'stories'` gate value.
- Remove the separate `publish_stories` journey step and the `approve_epic_stories` kind.
- Regenerate the contract from the t1 backend, and mirror `types.ts` to it.

**Infra, agent and marketplace** change only text and harness calls.

**Rejected alternatives**
- A new endpoint and signal: in-flight runs would not hear it (hld §6.1).
- The API sending `approveStories` then `approve`: it keeps the dead middle state and depends on signal order.
- Rewriting `epic_stories_approved` rows: the row and its run would disagree.
- Keeping `approve-stories` as a deprecated alias: an API client could re-create the middle state.

## Ordered implementation steps

**t1: Backend (`harel-pdlc-backend`)**

1. Add `epicStoriesPublishInReviewChange` beside the other change ids in `internal/workflow/epic.go`. Extend `review` so the stories stage receives `approveChannel` as a publish, with the version read lazily on that receive. Branch the stories loop to skip `ApproveStories` and the publish wait on a publish. Update the doc comments of `SignalApprove` / `SignalApproveStories` in `internal/workflow/types.go:86-97`. Advances AC4, AC5 and AC6. Layer: workflow env tests in `internal/workflow/epic_test.go`:
   - a publish during the stories review runs `publishing`, `publish`, `memories` with no `approve-stories` call and no "User stories approved" message;
   - two publish signals produce one `publish` (t1 AC9);
   - an `OnGetVersion(... ).Return(DefaultVersion)` test proves the legacy arm drops the publish and still needs approve-stories;
   - a user message during review regenerates, and nothing publishes (t1 AC7);
   - the resume (`TestARestartWithApprovedStoriesResumesAtThePublishGate`) and canned `publish` tests still pass unchanged (AC11).

   Update the existing tests that drive `SignalApproveStories` on a fresh run only where they assert the new run's path. Keep the tests that model in-flight histories as legacy-version tests.
2. Add the replay proof (t1 AC8). Add a `//go:build replaygen` recorder, `internal/workflow/replay_gen_stories_publish_test.go` (new), modelled on `replay_gen_publish_ask_test.go`. Record `testdata/replay/epic-stories-publish-dropped-in-review.json` (new) with the code BEFORE step 1, in a worktree of the base commit outside the checkout: a publish sent during the stories review and dropped, then approve-stories and the publish. Register the new history in `replay_test.go` with its header note, plus a pin that it holds no `epicStoriesPublishInReviewChange` marker. Layer: `replay_test.go`. Also confirm that the existing `epic-stories-publish.json` and `epic-stories-escalated-approve-reopen.json` replay green.
3. Rewrite `epicApprovalGate` as the single stories gate, and delete `epicStoriesApprovalGate` (`internal/httpapi/epic.go:1304-1368`). Remove `CanApproveStories` / `StoriesApprovalBlockedReason` from `epicView` (`:90-96`, `:1122-1128`). Delete `approveEpicStories` (`:637-670`). Update the `publishEpic` and `epicPageReadable` comments. Keep the `ReopenEpicBreakDown` call at `:586` for transitional rows. Advances AC1, AC3, AC9, AC10 and AC11. Layer: the HTTP tests:
   - `epic_gate_test.go`: a table of every closed reason matching today's stories-gate sentence; open from `epic_stories_defining`, `epic_prd_approved` with stories, escalated in the stories stage, and `epic_stories_approved`.
   - `epic_detail_test.go`: no `canApproveStories` key in the JSON.
   - `epic_publish_page_test.go`: 409 on a gone, unreadable or off-template backlog with nothing signalled.
   - `epic_turn_gate_test.go`: closed while a turn runs.
   - 403 without `epic.approve`, and 202 for a non-requester PO with it.
   - `run_ended_test.go`, `stop_message_test.go`.
4. Remove the route at `internal/httpapi/server.go:493` and the entry at `apidoc.go:173`. Run `make api-contract` to regenerate `docs/api/openapi.json`. Advances t1 AC5. Layer: `apidoc_test.go` and `make api-verify`.
5. Collapse the attention to one item in `internal/httpapi/workspace.go`. Drop `workspaceReasonApproveStories`. `epicWaitingOnPO` emits `publish_epic` "Publish to Jira or request changes" when `epicApprovalGate` is open. Update the `epicFactoryWorking` and `epicWaitingOnPO` comments. Advances AC12. Layer: `workspace_test.go`, which covers one item for `epic_stories_defining` and one for `epic_stories_approved`, and no `approve_epic_stories`.
6. Update the monitoring blueprint (`internal/monitoring/blueprint.go:376-383`, `:53-55`, `:650`). After `DraftEpicStories`, `gate("PO publishes the stories")` is the stories gate. `GateApproveStories` and `ApproveStories` become `Optional` stations kept for old histories. Fix the comment at `state.go:420`. Advances AC5. Layer: `internal/monitoring/state_test.go` and `blueprint_test.go`, with a new-run history rendering one stories gate and a pre-change history still mapping.
7. Add the FR7 retry test (t1 AC10, AC7). The workflow env publish fails after the Epic and some stories are filed, then retry-chat runs, then one publish. The activity half reuses the fakes in `activities_epic_publish_test.go` to assert one Epic, one Story per row and no duplicate links. Layer: workflow env tests plus `activities_epic_publish_test.go`.
8. Update the docs (t1 AC14, AC13 regression notes):
   - `docs/workflows/v2/product-owner-journey.md`: two PO gates, and the transitional state;
   - `docs/api/endpoints.md`: drop `approve-stories`; update the `publish` row; change the canned `publish` step at `:796` to "loads a transitional approved epic";
   - `docs/api/frontend-api-contract.md`: drop the fields and the route;
   - `docs/architecture/domain-model.md`: `epic_stories_approved` is transitional and new runs never write it;
   - the gate mentions in `docs/workflows/v2/streaming-documents.md` and `decisions-to-revisit.md`.

   Layer: none, since these are docs. Check the links.

**t2: Frontend (`harel-pdlc-frontend`), after t1 lands**

9. Run `BACKEND_REPO=<t1 backend checkout at its committed head> npm run contract:generate`. Mirror `src/lib/types.ts`: drop `canApproveStories` / `storiesApprovalBlockedReason`, and make the `canPublish` comment say "single stories gate". Remove `approveEpicStories` from `src/lib/api.ts:682-687`, and update the `publishEpic` comment. Because the route also leaves the contract, it does not go on `NOT_CALLED_BY_THE_SPA`. Advances t2 AC14. Layer: `npm run lint` (`api.contract.ts` asserts), `tests/unit/api-contract.test.ts`, `contract:verify`.
10. Change the model (`conversationModel.ts`):
    - drop the `publish_stories` step;
    - the breakdown step carries "ready to publish" / `publishBlockedReason` / publishing;
    - `EpicGate` loses `'stories'`;
    - `EPIC_STAGE_GATES.stories = 'gate:approve'`, still reading `gate:approve-stories` for old runs (A-P3);
    - `visibleWorkSteps` and `epicWorkStage` stay consistent with that;
    - `epicEmptyThreadCopy` loses the "Stories approved. Publish them…" lines;
    - `epicMessagesForStage` per A-P4;
    - `epicRewind` keeps its transitional line.

    Change `submitLatch.ts` (key without `canApproveStories`), `EpicWorkCard.tsx:97-101`, and `workspaceModel.ts` (drop `approve_epic_stories`). Advances AC5 and AC12. Layer: `tests/unit/workspaceConversation.test.ts`, `submitLatch.test.ts`, `feedbackModel.test.ts`, `notifications.test.ts`.
11. Change the card (`WorkspaceConversation.tsx`):
    - Remove the `approveStories` mutation, latch and gate, `confirmPublish`, the Step 3 card and the confirm row.
    - Render one `approval-stories` card whenever `storiesStage` (approved, publishing and transitional included). It reuses `halo-conversation__approval-card` and `is-blocked` (FR9 verbatim reason) and the A-P1 copy, with the backlog `DocumentLink`.
    - It carries a primary `Publish to Jira` button that calls `publishGate.submit()` directly, disabled with a spinner and `aria-busy` while `publishInFlight`, plus `ChangeRequestLink` labelled "Request changes". Both show only with `mayApprove && canPublish`.
    - Switch the escalated notice at `:967-972` to `canPublish`.
    - Drop the now-unused confirm CSS only if nothing else uses it.

    Advances AC1, AC2, AC3, AC6, AC8, AC9, AC10 and AC11. Layer: the Playwright component specs. Update or replace in `workspace-conversation.component.spec.ts`: the main flow (one click → `['publish']`, no `Yes, publish` / `Not yet`, no "nothing is sent to", "next step" or "Step 3" text in the pane); double-click → one request; another PO during `epic_publishing` sees no enabled button; the closed reason verbatim; a read-only user without actions; the transitional `epic_stories_approved` fixture shows the same card; Request changes opens the composer and posts no publish; a refused publish returns the step. Also update the fixtures (`halo-workspace.fixtures.ts`: drop the approve-stories route, and make the base detail `canPublish: true` for the open card) and the specs listed in the findings. Leave the design-story `Step 2/3` headings alone.
12. Update the real-backend spec `e2e/factory/epic-to-tracker.e2e.spec.ts:175-183` to the one-click flow. Layer: `test:e2e`, which needs a stack and is not in CI (see the gate). Update the docs: `docs/journeys/workspace.md` (the sections cited) and `docs/architecture.md:511-522`, `:639`. Advances AC5 and AC12.

**t3: Infra (`harel-pdlc-infra`), after t1**

13. Remove `approve_epic_stories` from `e2e/pdlc_e2e/api.py`, and fix the `publish_epic` docstring. In `drivers.py:184-228`, wait for stories with `canPublish is True`, call `publish_epic` once, and assert that no observed status is `epic_stories_approved`. Apply the same to `e2e/tests/live/conftest.py:171-184`. `test_live_epic.py:61` asserts `canPublish` with `publishBlockedReason` as the failure message. `e2e/README.md` describes two PO gates. Advances AC4 and AC5 (t3 AC1–AC4). Layer: `make e2e-collect` for import/syntax. The live tier needs a running stack and cannot run in a pod.

**t4: Agent (`harel-agent`)**

14. Rewrite only `src/halo_agent/prompts/epic.md:7-10` and `epic_stories.md:9-10`: once the backlog is written, the PO publishes the stories to Jira in one click, which locks the epic, or requests changes. Advances FR14 (t4 AC1–AC3). Layer: the existing pytest suite, which loads the prompts. No test pins the sentence, so the grep in t4 AC3 is the check.

**t5: Marketplace (`harel-pdlc-marketplace`)**

15. Rewrite the last cell of the Epic breakdown row in `plugins/po-toolkit/skills/epic-prd/SKILL.md:18` and `plugins/harel-po/skills/epic-prd-he/SKILL.md:28`: "the PO publishes the stories to Jira in one step (or requests changes), which creates the Jira Stories and locks the epic". Bump no version. Advances FR14 (t5 AC1–AC2). Layer: `make test` (`scripts/test-epic-prd-contract.sh`, `test-skill-body-contract.sh`).

**Invariants to hold throughout**
- Authorization is unchanged: `/publish` stays behind `auth.CapEpicApprove` + `epicProject`.
- Idempotency: one `PublishEpicStories` per run whatever the signal count, and the ref-based skip on retry.
- Validation: the live backlog read on the click stays before the signal.
- Errors: no swallowed Go error (backend `CLAUDE.md`), and workflow logs go through `workflow.GetLogger`.

**Dependencies**: `go mod download`, `npm ci`, the agent `.venv` from `requirements-dev.txt`, and the infra `E2E_VENV` through the Makefile. Nothing assumes a warm cache.

**Generated deliverables**:
- backend `docs/api/openapi.json` (`make api-contract`; freshness: `make api-verify`);
- frontend `contracts/openapi.json` and `src/lib/api.generated.ts` (`npm run contract:generate`; freshness: `npm run contract:verify`);
- the replay history JSON (a replaygen recorder; freshness: the marker pin test).

No binary is 1 MiB or more.

## Work-item mapping

| Step | Work item |
|---|---|
| 1–8 | t1: Backend: merge the stories approval and publish into one Publish to Jira gate |
| 9–12 | t2: Frontend: combined stories card with one-click Publish to Jira and Request changes |
| 13 | t3: Infra e2e: walk the epic journey with one Publish to Jira gate |
| 14 | t4: Agent prompts: describe one stories gate (Publish to Jira or request changes) |
| 15 | t5: Marketplace PO skills: describe one stories gate |

Every work item has at least one step.

## Verification and CI gate

Each repo's canonical gate is what its provider CI runs at the exact head. The one local run per work item is the gate's own: `run-tests-gate.sh --run` on the committed SHA.

| Work item | Canonical gate, in CI order | Notes |
|---|---|---|
| t1 backend | `go mod verify` → `make vet` → `make wire-verify` → `make api-verify` → `make test GOTESTFLAGS=-race` with Postgres and `HALO_TEST_REQUIRE_DB=1` → `make build` → the Windows job | The gate must show the new workflow, replay, gate, workspace and monitoring tests green, and `api-verify` clean against the regenerated `openapi.json`. Postgres-backed tests need a database in the pod. If none is available, the run reports them blocked and never skipped. `wire-verify` must stay unchanged: no wire type changes. |
| t2 frontend | `npm ci` → `npm run lint` → `npm run test:unit` → `npm run contract:verify` → `npm run build` → Playwright `component` (4 shards) | `contract:verify` must match t1's committed contract. `test:e2e` (`epic-to-tracker`) needs a running backend and is not in CI. It is proven on a stack, or reported as not run. |
| t3 infra | `make e2e-unit` → `make e2e-collect` | The live tier needs a deployed stack and cannot run in a pod. Collection proves imports. The journey is proven by a live run on a stack, or written down as unverified. |
| t4 agent | `python -m halo_agent.wire verify` → `python -m pytest -q -m "not integration" --ignore=tests/integration` | `local-test-gate: ./dev.sh test`. |
| t5 marketplace | `make test` | |

- The replay recording (step 2) needs `temporal server start-dev`. It is an authoring step, not a gate layer. The committed history then replays inside `make test`.
- No provider CI configuration changes.
- `.factory/delivery-assets` is not needed. The `.factory/testing.md` gates exist only for infra and agent, and the others discover theirs from CI.

**Done** means every gate above is green at each head, and each AC has a named test at its layer.

## Risks and scope guards

**Risks**
- **Temporal non-determinism.** Mitigations: the lazy `GetVersion` on the publish receive only; the recorded pre-change replay history; and the existing epic histories replaying green.
- **Replay recording blocked.** If a pod cannot run a Temporal dev server, the implement turn still lands the `OnGetVersion` legacy-arm env test. It reports t1 AC8's recorded history as blocked, naming the command. It never claims the history.
- **Merge order.** If t1 merges before t2, develop briefly serves a UI that reads absent `canApproveStories`. The t2 contract regeneration depends on t1's committed `openapi.json`, and t3 also depends on t1. State the order in each PR.
- **Retry redraft (A-P5).** A redraft that changes story refs could file new Jira stories. This exists today and is not widened here.
- **Old in-flight runs in the stories review take the new path** on their next live publish signal (hld A-T1). This is intended.

**Scope guards: the implement phase must NOT:**
- change `PublishEpicStories`, `activities_epic_publish.go`, the Jira or Confluence adapters, or what the publish writes;
- change `auth` capabilities, the PRD gate (`epicPRDGate`, `approve-prd`), rewind (`rewind.go`, `postgres_rewind.go`), stop, archive, or `resumeEpicChat`;
- add or remove a status, or remove `SignalApproveStories`, the `ApproveStories` activity, the resume-approved path or the canned `publish` step;
- migrate `epic_stories_approved` rows;
- touch `internal/agent/wire/agent-wire.json`;
- hand-edit `docs/api/openapi.json`, `contracts/openapi.json` or `src/lib/api.generated.ts`;
- edit `docs/proposals/single-system-of-record.md` or `docs/archive/`;
- change the design-story headings in `e2e/factory/design-story.e2e.spec.ts`;
- change any prompt or skill text beyond the three-step sentences;
- bump plugin versions;
- raise the Go directive;
- delete, skip, weaken or `t.Skip` an existing test or check to get green. Existing PRD-gate and rewind tests (AC13) pass unchanged. A check that cannot run is reported blocked.

## Clarification outcomes

None.
