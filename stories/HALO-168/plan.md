# HALO-168 — One chat message per agent turn

## Context

HALO-168: when an agent turn ends, the conversation shows several agent messages in a row instead of one. The story asks for a single message that:
- relays the agent's reply,
- links the artifacts (PRD, backlog, plan.md, summary.md, design records) without embedding them,
- carries the approval button and any other buttons.

The HALO-168 description says the artifact embedded in the message (as in its attached screenshot) must go. The attachment could not be downloaded: the Jira read returned an empty file.

HALO-167 is linked only as a "Cloners" link. It is a sidebar change and is not part of this story.

### Where the separate messages come from today

All of this is in `harel-pdlc-frontend`. The backend and agent are unchanged.

`EpicThread` (`src/halo/workspace/conversation/WorkspaceConversation.tsx:783-1103`) and `StoryThread` (`:2907-3900`) write the thread out in JSX. After a turn ends they render these blocks in order, each with its own `AgentAvatar`:
1. The completed Working card (`EpicWorkCard` / `RunWorkCard`). This is the run record; it stays as it is.
2. One `ConversationMessage` bubble per trailing assistant message (`afterWorkCard.map(renderItem)` at `:938` and `:3328`; the split is `splitTrailingAgentReplies`, `conversationModel.ts:547`).
3. Status notices (stale page, escalated, failed).
4. A separate gate block with its own avatar:
   - epic: `epic-approval` (`:1011-1097`);
   - story: `ApprovalCard` (`:1266-1345`) for `story-plan-approval` (`:3532`) and `story-design-approval` (`:3557`), plus the generic decision cards (`:3588-3795`), which include "The agent has questions".

The questions turn shows the same message twice: the agent's message, and a questions card that quotes it.

### Where artifacts are embedded

- **Lean story plan card.** `PlanPage` (`:1365`) renders the whole `summary.md` inside the card through `ApprovalCard`'s `page` prop. It is fed by `storyPlanPage` (`storyModel.ts:1914`). This is most likely the screenshot's case: the story is on the lean line.
- **Prototype approval card.** `PrototypeConceptCards` / `ConceptCard` (`:1391`) put live iframe previews of the two concepts on the card.
- **Not part of the finished message.** The live PRD/backlog pane inside the running Working card (`EpicWorkCard.tsx:710`) is run progress. Its rule, checked in the code, is `livePaneShown` = `card.working && !card.ended` (`epicLiveModel.ts:75`): the pane unmounts when the reply is saved or the run ends. It is never part of a finished turn's message, so it is out of scope.
- **The screenshot.** Two reads of the HALO-168 attachment (`content` and `thumbnail`) returned empty bodies, so which embed it shows is unconfirmed. The plan therefore removes every embed that can sit in a finished turn's message: the plan summary and the concept previews. If the screenshot shows something else, the approving developer should say so.

### What already is not a separate agent message (checked in the code)

- **The Working card** (`EpicWorkCard` / `RunWorkCard`) renders no `AgentAvatar` (no avatar in `EpicWorkCard.tsx`). It is the run's status card (steps, Stop), not a chat message.
- **`RunFeedbackCard`** (`WorkspaceFeedbackDialog.tsx:35`) has no avatar.
- **The notices** (`halo-conversation__notice`) are status lines with no avatar.

These are the blocks with their own `AgentAvatar` (`WorkspaceConversation.tsx`):
- reply bubbles (`:1166`);
- `epic-approval` (`:1013`);
- `ApprovalCard` (`:1332`): plan, design and canned gates;
- the decision cards (`:3621`);
- the decision history (`:3798`);
- `story-pr-review` (`:3816`);
- `story-start` (`:3440`);
- `story-delivered-on-tracker` (`:3430`);
- the empty-thread placeholders (`:928`, `:3289`).

The story's "several messages in a row" are these avatar blocks.

## Approach: one "agent turn" message

### 1. Add an `AgentTurnMessage` component

Put it in `WorkspaceConversation.tsx`, beside `ConversationMessage`, because the components stay in this file. It renders one avatar and one body, in this order:
- **reply:** the trailing assistant messages' markdown, each kept as its own `<Markdown>` section in the same bubble. They are not concatenated, so each keeps its own `dir`. The "Answer inline" button stays, once, for the last reply. The questions-card rule decides whether it shows (see step 4).
- **links:** a row of artifact chips (`TurnArtifactLinks`), built on the existing `DocumentLink` (`:1211`): an external `<a target="_blank" rel={newTabRel}>` with the `ExternalLink` icon.
  - A known artifact with no URL yet is never dropped silently. It shows as a plain chip with its name and "not linked yet", the way `DocumentLink` already renders an href-less PRD as plain text.
  - Gate cases:
    - Epic PRD gate: the PRD chip is listed whenever `epicHasPRD(epic)`, linked when `prdPageUrl` is set. When the page did not sync, the `prd-stale` notice already says why.
    - Stories gate: the backlog chip, by the same rule with `backlogPageUrl`.
    - Lean plan gate: `plan.md` is always listed. `summary.md` is listed whenever `detail.summaryDocument` is non-empty or `planDocs['summary.md']` is set. So a summary that used to be shown on the card is always named in the message. The backend reads `summaryDocument` from the same pushed plan folder that `planDocs` comes from (`harel-pdlc-backend` `internal/httpapi/handlers.go:97-113, 388-396`), so in practice it is linked.
    - Standard plan gate: the line's documents (`storyDocuments`), linked where pushed.
- **gates:** the gate content with no avatar of its own (see step 2).

Use `data-testid="agent-turn"`, keep `data-message-id` on each reply section, and keep the existing gate test ids on the inner cards so the gate specs still find them.

### 2. Make the gate cards renderable inside the message

- **`ApprovalCard`.** Split it into `ApprovalCardBody`, which is the current `halo-conversation__approval-card` div with its title, body, actions, change-request link and error. The existing wrapper (avatar + body) stays for a gate with no reply to join. The `page` prop and the pinned-foot logic go: nothing passes a page any more.
- **Epic gate.** Pull the three `epic-approval` variants (`approval-prd`, `approval-stories`, `approval-no-stories`) out into a local `EpicGateCard` element. The visibility condition stays exactly as it is.
- **Decision cards.** Pull the generic decision card JSX (`:3619-3795`) into a `DecisionCard` component with no avatar, so several pending decisions can sit in one message.

### 3. Compose the message in each thread

- **Epic (`EpicThread`).** Under the Working card:
  - Replace `afterWorkCard.map(renderItem)` and the `epic-approval` block with one `AgentTurnMessage`. Its inputs are the `afterWorkCard` replies, the links for the stage, and the gate when its condition holds.
  - Links: on the PRD stage, the PRD (`epic.prdPageUrl`); on the stories stage, the backlog (`epic.backlogPageUrl`).
  - The notices (`epic-chat-failed`, `epic-escalated`, `prd-stale`, `backlog-stale`) render after the message, before `RunFeedbackCard`. They are alerts, not part of the reply.
  - Render nothing when there is neither a reply nor a gate.
- **Story (`StoryThread`).** Do the same with the `afterWorkCard` replies plus:
  - the plan gate. Links: the pushed `storyDocuments(feature)` with `feature.planDocs[file]`, the same `pushedDocs` mapping the panel uses at `:4109-4114`. Pull that mapping into a small exported helper, `storyDocumentLinks(feature)`, in `storyModel.ts` so the panel and the message share it.
  - the design gate. Links: `designStepLinks(detail.feature.planDocs, designFileSet(detail.artifacts, step))` (`designModel.ts:366`).
  - every generic decision card.

  - the canned-build card (`story-canned-ready`);
  - the merge-request review card (`story-pr-review`): its MR links are the build's artifacts;
  - the CI decision history.

  Every agent-side card that can follow a turn goes into the one message. None of them keeps its own avatar block.

  **Implement and Watch CI.** Today `buildStage` keeps every message above the Working card, so the build's notes and the cards under the card are split by it. Change this:
  - While the build is `working`, keep the card last, as today. Notes posted mid-build read above the live card.
  - Once it is not working (parked on a decision, waiting on review, finished), cut the thread with `splitTrailingAgentReplies`, as on the chat steps. The trailing replies then join the decision and review cards in the one message under the card.

  **Cards that keep their own block.** `story-start` and `story-delivered-on-tracker` render only when the story is `published` (not started) or closed on the tracker. In those states no turn has run and nothing else on the agent side shows (they are one ternary, `:3428-3510`). Each is already the single agent message in view. For consistency they render through the same `AgentTurnMessage` container, with no reply.

  **The notices** (`epic-chat-failed`, `epic-escalated`, `prd-stale`, `backlog-stale`, `story-*-failed`, `story-escalated`, `story-design-stopped`) have no avatar and are not agent messages. They stay as status lines directly under the message.
- **No trailing reply to join.** The replies persist, so a reload or revisiting a step gives the same trailing replies and the same single message. The message holds no reply only when the latest thing in the thread is not an agent reply. Examples:
  - a system marker such as "PRD approved";
  - a stage whose turn posted nothing (a build that posts no notes).

  The reply then sits above that later message, with nothing after it to merge into. The gate's message is then the one agent message after the last item.

### 4. Remove the embedded artifacts

- **Plan card.**
  - Delete `PlanPage`, `PLAN_PAGE_COMPONENTS`, the `planPage` wiring (`:3088`, `:3551`) and `storyPlanPage`.
  - Change `storyPlanReviewCopy`'s `page` wording to: "Please review the plan — its summary, summary.md, and the plan the build follows, plan.md, are linked here and in the Artifacts panel." Drop the `page` parameter and decide on the summary's presence instead.
  - Drop the now-unused CSS: `.halo-conversation__approval-page`, the `:has(> .halo-conversation__approval-page)` rules and `.halo-conversation__approval-foot` in `WorkspaceConversation.css`.
- **Prototype card.**
  - Replace `PrototypeConceptCards` on the card with links only: one chip per concept, the "Prototype · A — name" title from `designStepLinks`, opening the viewer.
  - "Go with A / Go with B" stay on the card.
  - The previews stay in the Artifacts panel (`ConceptViewer`).
  - Remove `ConceptCard` if it is then unused, and keep the concepts-error notice.

  **Reviewer: this is a judgment call.** It follows the story's "no artifact embedded in the message". It could be dropped if the previews are wanted for the A/B choice.
- **Questions turn.** The questions card and the agent's question message now sit in the same message. The decision card keeps its own Answer inline, so the reply section hides its button exactly as `questionsCardMessageId` does today.

### 5. Docs (AGENTS.md docs-sync rule)

Update `docs/journeys/workspace.md`:
- "One card per run" (`:778`, `:811-818`): the reply and the gate are now one message under the card.
- Answer inline and the questions card (`:1149-1165`).
- The Artifacts panel and approval-card links (`:1236-1262`).
- The lean story's "The plan's summary on the card" (`:1881-1935`): rewrite it as "linked, not shown".
- The design cards (`:2334`): concepts are linked, not previewed.

The existing inaccurate `/documents` lines at `:1257-1262` are outside this story's scope. Note them in the PR and leave them.

## Tests

- **Unit**
  - `tests/unit/leanStory.test.ts`: drop the `storyPlanPage` cases; update the `storyPlanReviewCopy` cases; add `storyDocumentLinks` (pushed docs only, lean vs standard).
  - `tests/unit/workspaceConversation.test.ts`: keep the `splitTrailingAgentReplies` cases as they are.
- **Playwright component** (`npm test`)
  - `e2e/workspace-conversation.component.spec.ts:1434`: change it to assert, in order, PO message → Working card → one `agent-turn` that contains the reply text, the PRD link and `approval-prd` with "Approve PRD & continue". Assert exactly one agent avatar after the Working card.
  - Add an epic case with two trailing assistant messages: both texts appear inside one `agent-turn`.
  - The stories gate: the backlog link and Publish are inside the same `agent-turn`.
  - `e2e/workspace-lean-story.component.spec.ts:317-702` (summary on the card): replace these with
    - "the plan waits for approval in one message: the reply, links to summary.md and plan.md, Approve — and no `story-plan-page`";
    - the cases that pinned the foot, RTL or overflow of the page go. The RTL case moves onto the reply text if it is not already covered.
  - `e2e/workspace-story.component.spec.ts:447` (questions): the question text and the questions card are in one `agent-turn`, with a single Answer inline.
  - `e2e/workspace-design-story.component.spec.ts`: the prototype card shows concept links and Go with A/B, and no `prototype-concepts` iframes.
  - Build step, parked: a story on Implement / Watch CI with an agent note, a pending decision and published MRs. The note, the decision card and `story-pr-review` are inside one `agent-turn` under the Working card. While the build runs, the card stays last.
  - Missing URL: a PRD gate with no `prdPageUrl`, and a lean plan gate whose `summary.md` has content but no `planDocs` href. Each shows the unlinked chip ("not linked yet"), not nothing.
  - Across the epic and story specs: after the last user message, the thread holds at most one `.halo-conversation__agent` avatar.
  - Fix any other spec that counts `.halo-conversation__approval` avatars or expects the gate as a sibling of the reply. Run the full component suite to find them.

## Verification

In `harel-pdlc-frontend` on `halo/feat/halo-168-20261130-224437`:
- `npm run lint` (strict tsc for src + e2e)
- `npm run test:unit`
- `npm test` (component specs)
- `npm run contract:verify`
- `npm run build`

No contract change is expected.

If the local stack is available, drive one epic at the PRD gate and one lean story at plan review in the browser (`harel-pdlc-infra/scripts/dev up`), and check visually that:
- the end of the turn is one message holding the reply, the links and the buttons;
- no summary page or iframe is in the thread.

If the stack is not available, say so in the PR.

## Files

- `src/halo/workspace/conversation/WorkspaceConversation.tsx`: `AgentTurnMessage`, `TurnArtifactLinks`, `ApprovalCardBody`, `EpicGateCard`, `DecisionCard`, the thread composition, and removal of `PlanPage` and the concept previews on the card.
- `src/halo/workspace/conversation/WorkspaceConversation.css`: the turn layout and link chips; drop the approval-page and foot rules.
- `src/halo/workspace/conversation/storyModel.ts`: `storyDocumentLinks`; drop `storyPlanPage`; update `storyPlanReviewCopy`.
- `docs/journeys/workspace.md`
- The unit and component tests listed above.

## Summary for approvers (summary.md content)

When the agent finishes a turn, Halo now shows **one** agent message. It holds:
- the agent's reply (several saved replies are merged into it);
- links to the artifacts that the turn produced or the gate asks about (PRD, backlog, plan.md, summary.md, design records), opened in a new tab;
- the approval or decision buttons when there is something to decide.

The plan summary is no longer rendered inside the chat, and neither are the prototype previews. The documents stay one click away in the message and in the Artifacts panel.

This also holds on the Implement and Watch CI steps once the build stops working: the build's notes, the decision cards and the merge-request review card come together in the one message. An artifact with no link yet is still named in the message, marked "not linked yet".

Notices (failed, stopped, stale page) still appear as plain status lines under the message.

The run status card above the message has no avatar and is unchanged. **Approver to confirm:** the card stays separate (it holds the live steps and Stop). Folding it into the message would be a separate design change.

The ticket's screenshot could not be downloaded, so the plan removes every artifact that can be embedded in a finished turn (the plan summary, the prototype previews). If the screenshot shows something else, say so when you review the plan.

Frontend only; no backend or contract change.
