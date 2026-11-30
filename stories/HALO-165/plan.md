# HALO-165 — Keep chat transcripts fully visible after a flow completes

## Context

Jira HALO-165 (Jira adds nothing beyond the title; HALO-164 and HALO-166 are unrelated clones) reports that Halo chat transcripts, or parts of them, disappear once a flow completes.

What we found:

- **Saved chat messages are not the problem.** They live in the Postgres tables `messages` and `epic_messages`. They are never deleted when a run ends (only by rewind, explicit removal, or deleting the story) and are always served in full.
- **The run's Working card is what disappears.** That is the card in the conversation showing the run's steps and, inside each step, its tool calls and notes ("substeps"). Its two sources:
  - Steps come from `GET /api/monitoring/workflows/{id}`, which reads **Temporal history** (`internal/httpapi/monitoring.go`, `buildSynoptic`/`describeSynoptic`).
  - Substeps come from `GET /api/workflows/{id}/steps/{key}/substeps` (`internal/httpapi/step_substeps.go`). It reads `agent_run_logs` in Postgres, but first calls Temporal `DescribeWorkflowExecution` to learn the workflow type. Only `epic-` ids skip that call.
- **Temporal drops a closed run after its retention period** (3 days at Harel; local dev is shorter). After that, a finished story's card shows "This run's steps are no longer kept" and the substeps route returns 404, even though the rounds are still in Postgres.
- **Epics already fixed this.** They have `epic_runs.synoptic`, capture-on-read, an hourly sweep (`epic_run_synoptic_sweep.go`), and a `source:"record"` fallback. Stories and builds never got the fix, as `docs/operations/production-monitoring.md` records: "Only epic runs are captured. Story and build runs are still retention-bounded."

**Goal:** a story's run cards (Specify & Plan / design `dev-story-<id>`, lean build `implement-<id>`, standard build `standard-build-<id>`) keep their steps and substeps after Temporal forgets the run, the same way epic runs do. The backend gets the change; the frontend needs no code change, only a regression spec and a docs line.

Checked against the code and left unchanged, because none of these loses transcript content at completion:

- **Saved messages.** The only message deletes are:
  - the take-back of a message whose signal never reached a run (`handlers.go:530`, `epic.go:553,564`);
  - a person's rewind (`BeginStoryRewind` from `httpapi/rewind.go:145`, which runs `RewindStoryBuild`/`RewindDesignRecord`, and `RewindEpicToPRD` from `httpapi/rewind.go:519`);
  - deleting the story.

  No completion path calls any of them.
- **The epic live document pane** (backed by `epic_live_turns`; it is the same thing as the live PRD pane, not a separate transcript). It is the PRD or backlog *document* while it is being written, not chat. When the turn ends, the saved reply and the link to the written page render in its place (`docs/journeys/workspace.md:750-768`), so the finished document stays reachable from the chat.
- **The fix step hidden from the finished Implement card** (`pastImplement` in `storyModel.ts`). This is a Watch CI fix round. The Watch CI card shows it with its real status, failed included (`tests/unit/leanBuild.test.ts:438-453`), so nothing disappears; it is only not shown twice.
- **Finished steps' rows collapsing.** Their tool calls are still there one click away.

Repos touched:

- `McK-Private/harel-pdlc-backend` (target `develop`): all functional changes.
- `McK-Private/harel-pdlc-frontend` (target `develop`): one component spec and one docs line.

No other repo changes.

## Backend changes (`harel-pdlc-backend`)

Follow `AGENTS.md`/`CLAUDE.md`: the docs-sync rule, the migration conventions (append-only, a reversal comment), and `make api-verify`.

### 1. Substeps: type story and build ids without Temporal

- **`internal/workflow/types.go`**: add `StoryRunWorkflowType(family WorkflowFamily, feature domain.Feature) (string, bool)` next to `StoryWorkflowStart` (~line 483), so the two cannot drift.
  - `FamilyStandardBuild` → `StandardBuildWorkflowName`.
  - `FamilyDevStory` → the workflow name that `StoryWorkflowStart(feature, …)` picks. That is Dev, Design or Lean story; the type is fixed per story.
  - `FamilyImplement` → `LeanBuildWorkflowName` if `feature.RunsLeanLine()`, otherwise `ImplementWorkflowName`.
  - Any other family → `false`.
- **`internal/httpapi/step_substeps.go`**: replace `substepWorkflowTypeFromID` with `(s *Server) substepWorkflowType(ctx, workflowID) (string, bool, error)`.
  - `epic-` → `EpicWorkflow`, as today.
  - `standard-build-` → `StandardBuildWorkflow`, from the id alone.
  - `dev-story-` / `implement-` → `s.store.GetFeature` plus `StoryRunWorkflowType`.
  - Story not found → fall back to describing in Temporal (today's 404/400 behaviour). Any other store error → 500.
  - Every other family → describe in Temporal, as today.

### 2. Persist ended story and build run synoptics

- **Migration** (append to `internal/store/migrations.sql` with a dated comment and a reversal line): table `story_run_synoptics`.
  - Columns: `workflow_id`, `run_id` (PK together), `feature_id UUID REFERENCES features(id) ON DELETE CASCADE`, `workflow_type`, `synoptic JSONB`, `started_at`, `closed_at`, `expired BOOLEAN NOT NULL DEFAULT false`, `checked_at`.
  - Partial index `(workflow_id, started_at DESC) WHERE synoptic IS NOT NULL`, plus an index on `feature_id`.
  - Mark it in the comment as a losable display cache of Temporal history.
- **`internal/domain/story_run.go`**: `StoryRunRef{WorkflowID, RunID, FeatureID}`.
- **Store interface** (`internal/store/store.go`, beside the epic synoptic methods). Implement in a new `internal/store/postgres_story_run_synoptics.go` and in the test mem store (`internal/httpapi/epic_runs_mem_test.go` or a new `story_runs_mem_test.go`).

  | Method | Behaviour |
  |---|---|
  | `SaveStoryRunSynoptic` | Upsert. First capture wins (`WHERE synoptic IS NULL`). A no-op for an unknown story (`INSERT … SELECT … FROM features WHERE id::text = $x`). |
  | `MarkStoryRunSynopticChecked(ref, gone bool)` | Sets `expired = gone` and `checked_at = now()`, only while `synoptic IS NULL`. |
  | `GetStoryRunSynoptic(workflowID, runID)` | With an empty `runID`, returns the latest captured run by `started_at DESC NULLS LAST`. |
  | `ListStoryRunsAwaitingSynoptic(prefixes, since, recheckBefore, limit)` | Candidates are distinct `(workflow_id, workflow_run_id, feature_id)` in `agent_run_logs`, joined to `features`. The id must equal a prefix plus the feature id. A run is skipped once captured or expired, or while it was checked open more recently than `recheckBefore`. |

- **`internal/httpapi/monitoring.go`**:
  - Factor the developer-state block in `describeSynoptic` (`DeveloperStatus`, `RequiredAction`, `Parked` read from the story row) into `overlayFeatureState`.
  - Add `isStoryRunID` (dev-story, implement, standard-build) beside `isEpicRunRef`.
  - Add `recordedRunSynoptic` and use it on a Temporal NotFound.
    - Dispatch: epic id with a `runId` → `GetEpicRunSynoptic`; story/build id with or without a `runId` → `GetStoryRunSynoptic`.
    - Then set `source = record`, call `overlayCurrentBlueprint`, and call `overlayFeatureState` for story ids so the live developer state is fresh.
  - Capture on read when a closed execution's synoptic is settled (status not running, and no operation active or retrying). A closed run that is *not* settled (terminated, failed or timed out mid-step, or an abandoned child whose lookup failed) is not captured on read, but the sweep always captures it (below), so no closed run is left out.
    - `captureStoryRunSynoptic` clears the developer-state fields before marshalling.
    - It saves under the *resolved* `RunID`, so reads without a `runId` capture too.
    - A capture failure is logged and never fails the read, as for epics.
- **Sweep**: rename `epic_run_synoptic_sweep.go` to `run_synoptic_sweep.go`.
  - Factor the per-run describe/capture/mark switch into a shared helper. Keep `SweepEpicRunSynoptics` behaving as today.
  - Add `SweepStoryRunSynoptics`: lookback 30 days, recheck after one interval, batch of 100. Candidates come from two sources, so a run is captured whether or not it logged an agent turn:
    1. `ListStoryRunsAwaitingSynoptic`: runs named in `agent_run_logs`, each described at its `runId`.
    2. A new store method `ListStoriesActiveSince(since, limit)` returns story ids with `features.updated_at > since`. For each one, describe the **latest** execution of `dev-story-<id>`, `implement-<id>` and `standard-build-<id>` (no `runId`, which is exactly the run the story card reads). Skip it if that run is already captured or expired.

       Before relying on `updated_at`, verify that the store bumps it on status changes. If it does not, use the newest of `updated_at` and the story's latest message or run-log time.
    - Outcomes:
      - 404 or 400 → mark gone.
      - Still running → mark checked.
      - Closed → capture, **settled or not**: the sweep captures the run as Temporal ended it, after `resolveAbandonedChildren` has had its chance. A step a termination cut short is recorded as Temporal reports it, as the epic capture already does, which has no settled guard.
    - A Temporal failure stops the pass.
  - Replace `RunEpicRunSynopticSweep` with `RunRunSynopticSweep`, which runs both passes at start and hourly.
    - A failing epic pass is logged and the story pass still runs.
    - Log only when a pass captured or marked something, or failed.
  - Wire it in `cmd/api/main.go` (~line 417).
- **Rewind** (`internal/store/postgres_rewind.go`, `RewindStoryBuild`): in the same transaction, delete the story's `story_run_synoptics` rows for `implement-<id>` and `standard-build-<id>`. This mirrors the build's run logs, which the rewind already removes. A rewound build's record can then never stand in for the build card.

### 3. Backend tests

- **New `internal/httpapi/story_run_synoptic_test.go`** (modelled on `epic_run_synoptic_test.go`):
  - An ended `dev-story-` run read without a `runId` is captured. Once Temporal drops it, the same URL (and `?runId=`) answers 200 `source:"record"` with the same status and operations.
  - The same for `implement-` (lean build) and `standard-build-`.
  - Without a `runId`, the latest captured run is returned; with one, that run.
  - A running run, or a closed one with a step still active, is not captured.
  - With no record, the answer is still 404 with today's message.
  - The record is stored without developer state, and a read reflects the story's current state.
  - A capture for an unknown story is a no-op.
  - Sweep:
    - It captures closed runs, marks gone and open ones, and re-lists an open run only after `recheckBefore`.
    - It captures a closed run that is not settled (a step still `active` after a termination) as Temporal reports it.
    - It captures the latest run of an active story that wrote no run log (source 2).
    - It stops on a Temporal failure, and marks a refused reference and moves on.
    - `RunRunSynopticSweep` still runs the story pass after an epic pass failure.
- **`step_substeps_test.go`**:
  - Add a table test: story and build ids (lean, standard and design `dev-story`, lean `implement`, `standard-build`) return rounds with Temporal empty and **no describe call**.
  - Add a test that the same `dev-story` id is typed by the story's line.
  - Move `TestStepSubstepsDescribesTheRequestedRun` and `TestStepSubstepsMalformedRunIDIs400` off `standard-build-f1` onto an id that is still described, such as a `dev-story-` id with no story row.
- **`internal/workflow/types_test.go`**: `StoryRunWorkflowType` agrees with `StoryWorkflowStart` for design, lean, standard and unfrozen stories.
- **`internal/store/postgres_story_run_synoptics_test.go`** (integration, `testStore(t)`):
  - First capture wins, latest is chosen by start, and `DeleteFeature` cascades.
  - `RewindStoryBuild` removes the build ids' records and keeps the `dev-story-` ones.
  - `ListStoriesActiveSince` honours `since` and `limit`.
  - Candidate listing excludes epic rows, `implement-item-` ids, empty run ids, rows before `since`, captured/expired runs, and runs inside the recheck window.
- **`postgres_schema_test.go`**: add the migration fragments.

### 4. Backend docs (same change)

- `docs/operations/production-monitoring.md`:
  - Section "Ended epic, story and build runs outlive retention", covering capture without a `runId`, the latest-captured read, the sweep sourced from run logs, and the settled guard.
  - The substeps typing rule.
  - Replace "Only epic runs are captured…".
  - Known limitations: a run is lost only if the API ran no sweep pass for the whole retention window after the run closed.
- `docs/architecture/persistence.md`: the table, and the cascade note under `DeleteFeature`.
- `docs/proposals/single-system-of-record.md`: the "Telemetry; losable" row.
- `docs/api/endpoints.md` and `docs/api/frontend-api-contract.md`: the record fallback for story and build ids, and substeps typing.
- `docs/architecture/system-architecture.md`: the renamed sweep.
- `docs/architecture/domain-model.md`: `StoryRunRef`.
- `docs/workflows/lean-story.md` and `docs/workflows/story-to-code.md`: a line on `StoryRunWorkflowType`.
- No API type change, so `openapi.json` is not regenerated; `make api-verify` must still pass.

## Frontend changes (`harel-pdlc-frontend`)

No code change. The story card already handles a 200 `source:"record"` response: `aged` is false when data exists, `runEnd` reads `status`, and `SynopticSource` already includes `'record'`.

- `e2e/workspace-lean-build.component.spec.ts`: add a regression spec for an implemented lean story.
  - Stub `GET /api/monitoring/workflows/implement-<id>` with a completed synoptic, `source:'record'`.
  - Assert that `story-work-card` lists the steps, carries `data-source="record"`, and shows no `work-aged-out`.
  - Reuse the fixtures in `e2e/halo-workspace.fixtures.ts`.
- `docs/journeys/workspace.md` (~line 795): the story Working card's steps and rounds outlive Temporal retention. "No longer kept" now means a run that was never captured.

## Verification

Backend:

```
make fmt vet
make test-unit                      # runs wire-verify + api-verify
go test ./internal/httpapi -run 'Synoptic|Substeps|Sweep|Access' -count=1
go test ./internal/workflow -run StoryRunWorkflowType
TEST_DATABASE_URL=… make test       # Postgres store + schema tests
```

Frontend:

```
npm run lint && npm run test:unit && npm test
```

End to end, on the local stack (`harel-pdlc-infra` `scripts/dev up`):

1. Run a lean story through its build and open the story pane once.
2. Run `temporal workflow delete` for `dev-story-<id>` and `implement-<id>`.
3. `curl /api/monitoring/workflows/implement-<id>` → `"source":"record"`.
4. `curl /api/workflows/implement-<id>/steps/LeanBuild/substeps` → rounds.
5. Reload the pane: the steps and tool calls are still there.
6. Repeat with a run nobody opened, after restarting the API (the sweep runs at start).

## Risks and notes

- **Latest-captured read.** Without a `runId`, the record fallback answers the latest *captured* run. The sweep captures every story's latest run of each id hourly, logged or not, so an older run could only stand in if the API ran no sweep pass for the whole retention window (3 days at Harel). That is an outage, not a normal path; document it.
- **Typing substeps from the story row.** This assumes the frozen line and type, which the existing "a story always restarts on the workflow it began" rule guarantees.
- **Sweep cost.** The sweep makes up to three describe calls per story updated in the lookback, each hour; runs already captured or expired are skipped. It also scans `agent_run_logs` by `created_at`, which has no index. Both are fine at current volume; add an index only if needed.
