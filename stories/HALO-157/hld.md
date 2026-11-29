# HALO-157 — High-Level Design: the PRD agent reads Confluence itself (no separate research phase)

## 1. System Overview

**What is built.** The epic workflow stops running the standalone `epic-research` turn before the first PRD draft. Each PRD turn (`epic` phase) is instead handed the project's configured Confluence list and a wiki connection. The PRD agent reads from the list, searches beyond it, or reads nothing, inside its own turn and under its own caps. The research pass's safety rules (a block is final, content is information and not instruction, no invented content, writes only through the platform) move into the PRD turn's instructions.

**Problem.** Today `EpicWorkflow` calls `researchEpic` before the first brief (`harel-pdlc-backend/internal/workflow/epic.go:647-664`). The PO waits for a whole research pod and sees "Researching the wiki" (`harel-pdlc-frontend/src/lib/progress.ts:36`) even when the epic needs little or nothing from the wiki. A research failure parks the epic `chat_failed`.

**Key responsibilities.**
- Backend workflow: new runs skip research. In-flight runs, at or past research, reach the PRD turn without the PO repeating anything (FR-1, FR-12).
- Backend PRD turn: resolve the same Confluence refs and wiki selection the research turn resolves today, hand them to the `epic` pod with the cached notes, and persist what the turn read for later turns and for the breakdown (FR-2, FR-9, A-1).
- Agent runner: give the `epic` pod a wiki connection on every runner (k8s pod, local, Argo), the same one the research pod gets today (FR-2, FR-10).
- Agent: the PRD turn's instructions, its notes file, its reporting of unread, blocked and planted-instruction sources, and its unchanged behaviour when no Confluence is configured (FR-3 to FR-8, FR-10).
- Frontend: no "Researching the wiki" wording anywhere (FR-1, FR-12).
- Infra: the Argo coding leaf carries the emulated wiki for the `epic` turn, and the journey and secret docs describe the new flow.

## 2. Architecture Overview

| Component | Repo | Owns (existing code it changes) |
|---|---|---|
| Epic workflow and activities | harel-pdlc-backend | `internal/workflow/epic.go` (`researchEpic` call site), `internal/workflow/activities_epic.go` (`ResearchEpic`, `epicTurn`, `epicConfluenceRefs`, `ResumeEpicTurnBudget`), `internal/workflow/activities_wiki.go` (`researchWikiChoice` / `researchWikiSelection` / `researchSiteContext`), `internal/monitoring/blueprint.go` |
| Agent runner wiki connection | harel-pdlc-backend | `adapters/agentrunner/podspec.go:231`, `confluence_gateway.go` (`checkWikiSelection`, `researchWikiFor`), `local.go:~1190`, `argo_template.go` (`templateProfile`, `templateParameters`) |
| PRD turn behaviour | harel-agent | `src/halo_agent/chat/runner.py:150-165` (grounding inject), `src/halo_agent/prompts/epic.md`, a new wiki-notes module beside `chat/code_findings.py`, `chat/epic_research.py` (kept for old workers) |
| Progress wording | harel-pdlc-frontend | `src/lib/progress.ts`, `src/halo/workspace/conversation/conversationModel.ts`, `EpicWorkCard.tsx`, `src/lib/types.ts` |
| Argo leaf and journey docs | harel-pdlc-infra | `deploy/harel/argo/halo-agent-workflowtemplate.yaml` (coding leaf), `docs/pdlc-journeys.md` (Journey 1 steps 2–3), `docs/secrets-and-env.md`, `deploy/harel/README.md` |

**Boundaries.**
- The wire contract does not change. `confluenceSpaceKeys`, `confluencePageIds`, `localWiki`, `cachedResearch` and the `FINDINGS_PREFIX` stream line all exist in `agent-wire.json` (schema v22). This story only uses them on the `epic` phase too. `WikiBackend` / `WikiBaseURL` are runner-side (`json:"-"`). No `make wire-contract` regeneration is expected; if a changed Go doc string alters the generated document, the backend ticket regenerates it and the agent copy is not affected (field lists only).
- No new table. The epic-research cache (`GetEpicResearch` / `SaveEpicResearch`, 24 h TTL, scope hash) becomes the epic's **wiki notes**: what has been read for the epic so far. It is written by PRD turns now and by the old research turn for in-flight epics.
- The marketplace `po-toolkit:confluence` skill does not change. It is already `lane: all`, read-only, and carries the write rule. The PRD-turn rules live in the agent's prompt, which keeps the skill out of the tools-and-skills approval process (spec §6, R8).
- The `epic-stories` (breakdown) turn keeps today's behaviour. It receives the cached notes as `cachedResearch`, with no wiki connection and no ref list (Non-Goal, scenario 11).
- External dependencies: Confluence through the existing gateway proxy route (every phase, `adapters/agentrunner/gateway_proxy.go:85`), the direct site credentials, or the emulated facade. The platform security agent's untrusted-content scanning is unchanged.

## 3. Data Flow Design

**New epic (to-be).**
1. `EpicWorkflow` starts the PRD stage. A `workflow.GetVersion` gate (new change id, version 1) skips `researchEpic`, and the first `DraftEpic` turn is scheduled at once.
2. `DraftEpic` → `epicTurn(phase=epic)`:
   - resolves the refs exactly as `ResearchEpic` does today: `researchWikiChoice`, `researchSiteContext`, `researchReadsTheTarget`, `epicConfluenceRefs`, mixed-run `LocalWiki`, and `researchWikiSelection` for `WikiBackend` / `WikiBaseURL`;
   - reads the wiki-notes cache (same scope hash and TTL as today) as `CachedResearch`;
   - when no refs resolve and the run is not mixed, posts today's one-time `epicUngroundedNote` system message to the thread, if it is absent;
   - dispatches the pod with `ConfluenceSpaceKeys`, `ConfluencePageIDs`, `LocalWiki`, `WikiBackend` and `WikiBaseURL`.
3. Runner: the `epic` pod gets the research pod's wiki environment (base URL, gateway env, Confluence Secret on a real site, facade URL and placeholder credentials on the emulated wiki). The gateway proxy route already reaches every phase.
4. Agent `run_chat` (`epic`):
   - injects a **Confluence context** block: organisational context lives in Confluence, the configured list, and the reading and safety rules;
   - injects the prior wiki notes, fenced as data;
   - seeds a notes file the synthesis appends to.
   The claude-code synthesis reads through the `confluence` skill, or reads nothing. In a `finally`, the agent emits the notes on the `FINDINGS_PREFIX` line. The worker's existing `OnFindings` upserts them into the cache. The reply reports sources that were not read, blocked pages and planted instructions.
5. Later PRD turns repeat steps 2–4, now with the notes. The breakdown turns receive the same notes as `cachedResearch`.

**In-flight epics at rollout (FR-12, A-4).** Histories already past the research point replay on `DefaultVersion` through the old `researchEpic` call.
- `ResearchEpic` becomes a registered **no-op**: it returns nil, launches no pod, and moves an epic still at `epic_researching` to `epic_defining`.
- A research activity running at deploy time is retried into the no-op, and the workflow proceeds to the first PRD turn.
- A research turn escalated at its spend cap and waiting for **Continue**: the Continue runs `ResumeEpicTurnBudget(Status=epic_researching)`, which now maps that status to `epic_defining`. The no-op then lets the run reach the PRD turn.
- Findings already cached stay in the cache, so they are "what has already been read" (FR-9). Citations already in the PRD survive because the draft is handed back to every turn.

**Sync and async.** Everything stays inside the existing Temporal activity of one PRD turn: 30-minute StartToClose, the chat-class `--max-budget-usd` cap with scan spend charged to it (`harel-agent/src/halo_agent/code/spend.py`), and the existing spend-cap escalation and Continue (`runOnSpendBudget`, step "PRD turn").

## 4. Component Breakdown

- **PRD turn grounding (harel-agent, t1).**
  - Responsibility: the `epic` turn's Confluence context block, its rules, the wiki-notes file and its emission, the reply's reporting, and the unchanged ungrounded path.
  - Input: `AgentRequest` (refs, `localWiki`, `cachedResearch`) and the pod's wiki env.
  - Output: `Reply` plus the `FINDINGS_PREFIX` notes line.
- **Runner wiki connection (harel-pdlc-backend, t2).**
  - Responsibility: the `epic` phase gets the wiki environment and selection checks that `epic-research` gets today, on the k8s pod, local and Argo runners. `epic-stories` and every other phase stay as they are.
  - Input: `AgentRequest.Phase` and `WikiBackend` / `WikiBaseURL`.
  - Output: pod env, Secret mount and Argo parameters.
- **Epic workflow migration (harel-pdlc-backend, t3).**
  - Responsibility: the version gate, the no-op `ResearchEpic`, the status mapping, ref resolution moved into `epicTurn` for `epic`, the ungrounded note posted from the PRD path, the blueprint, and the backend docs.
  - Input: epic, project and cache rows.
  - Output: the `ReplyRequest` for the PRD turn, and cache upserts.
- **Progress wording (harel-pdlc-frontend, t4).**
  - Responsibility: "Researching the wiki" and "Reading the Confluence context" are no longer shown. A stale `epic_researching` epic reads as drafting the PRD.
- **Argo leaf and journey docs (harel-pdlc-infra, t5).**
  - Responsibility: the Argo coding leaf sets the emulated wiki env when the worker sends it. `pdlc-journeys.md` Journey 1 drops step 2 and says the PRD turn reads Confluence. The secrets docs say the Confluence Secret reaches `epic` pods.

## 5. Interface Contracts

- **Agent wire (unchanged schema v22).**
  - On `phase=epic` the request may now carry `confluenceSpaceKeys`, `confluencePageIds` and `localWiki`, with the same meaning as on `epic-research`.
  - `cachedResearch` on `epic` means "wiki notes already gathered for this epic", whether written by an earlier PRD turn or by the legacy research turn.
  - The `epic` pod may emit a `FINDINGS_PREFIX` line, its complete updated notes. The worker already persists that line for both epic phases (`activities_epic.go` `OnFindings`).
  - The `epic-stories` pod never emits it.
  - An old backend that sends no refs on `epic` gets today's behaviour from a new agent. That makes the agent safe to deploy first.
- **Pod environment.** The `epic` pod gets `CONFLUENCE_BASE_URL`, the gateway headers and TLS env, and on a real site the `halo-confluence` Secret (optional). On the emulated wiki it gets the facade URL with placeholder credentials and no Secret. `epic-stories` gets none of this.
- **Argo.** For `phase=epic` on the emulated wiki, the worker sends the existing workflow-level `confluenceBaseUrl` parameter with `profile=coding`. The coding leaf sets `CONFLUENCE_BASE_URL` and the emulator placeholders from it only when it is non-empty, so every other coding phase is unchanged.
- **HTTP / UI.** No route changes. The `epic_researching` status value stays valid for stale rows; no new run produces it. Frontend wording only.
- **Thread messages.** The `epicUngroundedNote` text is unchanged. It is still posted at most once per epic, now on the PRD path.

## 6. Key Technical Decisions

- **D1 — Version gate plus a no-op activity, not deletion.**
  - Removing the `researchEpic` call outright makes every in-flight `EpicWorkflow` history non-deterministic.
  - `workflow.GetVersion` follows the repo's pattern (`delivery_*.go`). New runs never schedule research.
  - Old histories keep the call, but the activity it reaches launches no pod. This is the only way an epic escalated mid-research, or running research at deploy, reaches the PRD turn on the PO's next action (A-4).
  - Alternative rejected: a workflow reset by an operator, which is manual and breaks "no repeated action".
- **D2 — Reuse the epic-research cache as the wiki-notes store.**
  - It already has the scope hash and TTL, is read by both epic chats (A-1 for free), and is written by `OnFindings` on both phases.
  - Alternative rejected: a new table. It costs a migration and gives nothing extra.
- **D3 — Notes follow the code-findings pattern.** The prior notes are seeded into a file the synthesis appends to, and emitted in a `finally` (`chat/code_findings.py`). A turn killed at its cap still leaves what it read for its Continue. The cap on the notes is agent-local: no new shared constant, so no wire change.
- **D4 — Give the `epic` pod the research pod's wiki connection, and not `epic-stories`.**
  - Credential scope moves, it does not grow. New runs never start `epic-research`, so one phase still holds the wiki credentials.
  - The breakdown stays exactly as it is (scenario 11).
- **D5 — Safety rules in the agent prompt, not the marketplace skill.** They come from `prompts/research_epic.md` (block final, never reconstruct, report planted instructions with location, no invented content). No skill change means no tools-and-skills approval cycle (spec §6).
- **D6 — Keep today's ungrounded path for projects with no Confluence.** No refs, no local wiki and no notes: the agent keeps today's "Grounding status" inject, and the backend posts today's thread note (FR-10 "exactly as today").
- **D7 — The breakdown never hears "no Confluence references are configured".** With no notes it gets a neutral statement: no wiki notes were gathered, reason from the approved PRD and its citations (A-1).
- **D8 — Deterministic guard for blocked pages.** As the research pass does today (`_security_blocked_pages` / `_blocked_sentence`), the agent collects the pages the security agent blocked during the turn. It makes sure the reply names each one exactly once as blocked, and no reply or PRD text describes their content.
- **D9 — Deploy order.** The agent goes first (it is safe with an old backend), then runner and workflow. The frontend and infra are independent of that order.

## 7. Risks & Constraints

- **Spend cap guardrail (RK, epic §1 metric).**
  - Wiki reading and its security scans now come out of the PRD turn's chat-class cap (default $8, `internal/agent/stepbudget.go`) instead of a separate $8 research cap.
  - More PRD turns may stop at the cap. The existing escalation and Continue handle that, and operators can raise `HALO_STEP_BUDGET_USD_CHAT`.
  - Watch the `epic.*` capped-turn rate after rollout. The default stays unchanged.
- **Turn time.** Reading is inside the 30-minute activity and the agent session's own timeout. A slow wiki makes a turn longer, not a failure. A turn that reaches the timeout follows today's stopped-turn path.
- **Temporal determinism.** The version-gate change id must be new and never reused. A replay test with an old history (research scheduled, and research escalated awaiting Continue) guards it.
- **Credentials.** The Confluence Secret is now mounted on `epic` pods, which also hold repo checkouts. These are the same kind of read credentials the research pod held, read-only by the skill and the write rule. Mitigation: `epic-stories` and every other phase stay masked, and runner tests assert the per-phase matrix.
- **Cache scope.** The scope hash covers title, description, repos, vision, memories and attachments. A change to any of them drops the notes, and the next PRD turn re-reads what it needs. Citations in the PRD itself are kept because the draft is always handed back.
- **Mixed deployment window.** If the backend lands before the agent, an old agent would tell a configured project "No Confluence references are configured". The dependency order (t3 after t1) prevents this.
- **Prompt-only behaviour.** Citing by page and section, reporting unread sources and planted instructions are LLM behaviours. They are enforced by prompt rules with prompt and runner tests, plus the deterministic blocked-page guard. They are verified end to end only on a live stack.

## 8. Where the code differs from the specification

- **"Confluence read access for the PRD agent already exists" (spec §6, Non-Goal 1) is only partly true.**
  - Through an API gateway (Harel), every phase, `epic` included, already reaches Confluence via the proxy route (`adapters/agentrunner/gateway_proxy.go:73-80`; `harel-pdlc-infra/deploy/harel/README.md:661`).
  - Locally with a direct site, every phase gets the connection (`local_direct.go`).
  - In a cluster that reaches a real site **directly**, the wiki credentials are mounted on `epic-research` pods only (`podspec.go:231-251`). For a project on the **emulated** wiki, the `epic` pod is denied the route and gets no facade URL. In those two cases the PRD pod cannot read the wiki today.
  - The design therefore includes the runner change (t2), plus the Argo leaf change for the emulated wiki (t5). Without them, FR-2 and FR-10 would silently lose grounding there.
- **"Organization-wide requirement pages" (FR-2).** The platform-global Confluence layer was dropped on 2026-11-03 (`activities_epic.go:775-787`). The configured list is the project's Target scope plus its Context spaces and pages, plus the site Context of a mixed run. The PRD turn gets exactly what `ResearchEpic` resolves today (A-2).
- **Spend accounting (FR-11)** already exists. Security-scan spend is charged against a claude-code launch's cap (`harel-agent/src/halo_agent/code/spend.py`, HALO-138), and scan usage is recorded per step (`recordEpicChatUsage` → `StepUsage`). The design relies on that and adds tests, not a new mechanism.

## 9. Assumptions

- **AS-1.** On Argo, a real Confluence site is reached through the gateway proxy, as at Harel, so the `epic` pod needs no Secret on the coding leaf. An Argo deployment that reaches a real site directly, without a gateway, is not supported for the PRD turn's reads. *Risk:* such a deployment would draft from the cached notes only. None is known today.
- **AS-2.** The default chat-class spend cap stays at $8. *Risk:* more PRD turns stopped at the cap (Section 7). They are handled by the existing Continue.
- **AS-3.** The agent-local cap on the emitted wiki notes keeps the newest entries when over the cap, like the code-findings log. *Risk:* a very long legacy research brief could lose its oldest part. The PRD's own citations still survive.
- **AS-4.** The legacy `epic-research` phase stays registered in the agent and the backend, and `epic_researching` stays a valid status, until no history references them. Removing them is outside this story.
