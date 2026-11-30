# HALO-168 — One chat message per agent turn

When the agent finishes a turn, Halo will show **one** agent message: the agent's reply, links to the artifacts, and the approval or decision buttons. Today the reply and the approval card are separate agent messages, and a lean story's plan card shows the whole plan summary inside the chat. Only the frontend (`harel-pdlc-frontend`) changes.

## 1. Your choice

None.

## 2. Decided differently from what was asked

- **The run status card stays above the message.** The story asks for "1 chat message". The card above the reply that shows the run's steps and its Stop button is kept as it is. It has no agent avatar and is the run's status, not a chat message (checked in the code). Folding it into the message would remove the live step view and Stop from where they sit today.
- **Notices stay as separate status lines.** "PRD page not synced", "chat stopped / failed" and "turn budget reached" stay as plain status lines under the message, not inside it. They have no avatar, and they report a failure or a stop that has to stand out from the reply.

The developer has ruled on nothing yet.

## 3. What changes for people

- **Epic pane (PO).** At the PRD gate, the agent's reply, a link to the PRD and "Approve PRD & continue" are one message. At the stories gate, the reply, a link to the backlog and "Publish to Jira" are one message.
- **Story pane (developer), plan step.** The reply, links to `plan.md` and `summary.md`, and "Approve plan & continue" are one message. The plan summary is **no longer shown inside the chat**; it opens from the link or from the Artifacts panel.
- **Story pane, design steps.** The reply, links to the step's records and the approve buttons are one message. On the prototype step the two concepts are **links** that open the viewer, not live previews on the card. "Go with A / Go with B" stay.
- **Questions from the agent.** The agent's questions and the "The agent has questions" card are one message, with one "Answer inline" button.
- **Implement and Watch CI steps.** Once the build stops working (it is waiting on a decision or a review, or it has finished), these come together in one message under the run card:
  - the build's notes;
  - any decision card;
  - the merge-request review card with its links.

  While the build is still running, the run card stays last, as today.
- **Several replies from one turn** (the agent saved more than one message) show as one message.
- **An artifact with no link yet** is still named in the message, marked "not linked yet". It is never dropped.
- **Operators and admins:** nothing changes.

## 4. Decisions and assumptions

**Decisions**
- **One message holds every agent card that follows a turn:**
  - the reply;
  - the PRD, backlog, plan and design gates;
  - decision cards, including the agent's questions;
  - the canned-build card;
  - the merge-request review card;
  - the CI decision history.

  Not chosen: merging only the reply and the main approval card. That would leave other cards stacked after it.
- **Links open the artifact where it lives**, in a new tab: Confluence for the PRD and backlog, the Git host for plan and design files, the design viewer for prototypes. These are the same targets the Artifacts panel already uses. Not chosen: a new "open in the Artifacts panel" link. No such mechanism exists, and building one is a separate change.
- **The plan summary and the prototype previews are removed from the chat.** The story asks for no embedded artifact. Both stay reachable: the summary from its link and the panel, the prototypes from their links and the panel's viewer. Not chosen: keeping the prototype previews for side-by-side comparison. That goes against the story's "without displaying them".
- **The build steps use the chat steps' layout once the build stops working.** While a build runs, the run card stays last so that notes posted mid-build read above it.
- **The "start story" and "done on the board" cards** use the same one-message container. They only appear when no turn has run, so they are already the only agent message in view.

**Assumptions**
- **Which embed the screenshot shows.** *Not checked.* The ticket's screenshot could not be downloaded: Jira returned an empty file. The plan assumes it shows the plan summary on the plan card, and removes the prototype previews as well. If it shows something else, the embed the story asked to remove could stay. Say so on review.
- **The live PRD/backlog preview.** *Checked in the code.* The preview inside the running run card disappears as soon as the reply is saved or the run ends. It is never part of a finished turn's message, so it is left as is.
- **The run card and the notices.** *Checked in the code.* Neither renders an agent avatar. Every other agent block does, and those are what this change merges.
- **The summary link.** *Checked in the code (backend).* `summary.md` is read from the same pushed plan folder its link comes from, so a summary that has content is in practice also linked. If the two ever diverge, the message shows "Summary · not linked yet" rather than nothing.
- **Replies are saved with the conversation.** *Checked in the code.* So a reload or a revisited step shows the same single message.

## 5. Removed or switched off

- **The plan summary rendered on the plan card.** Today it lets the approver read the summary without leaving the chat, and keeps the Approve button pinned in view under it. After the change, the summary opens in a new tab from the message's link.
- **The live previews of the two prototype concepts on the design card.** Today they let the developer compare A and B without leaving the chat. They also showed a page drawn by the agent inside a sandboxed frame. After the change, that comparison happens in the Artifacts panel's viewer.
- **The card that held the summary and pinned Approve under it, with its styling.** Nothing else uses it once the summary is gone.

## 6. Data, security and privacy

- No new data, storage, route or permission.
- Who may approve, publish or decide is unchanged: the same capability checks decide whether each button shows.
- Links use the URLs the app already has and the same new-tab handling as the Artifacts panel's links.
- Less agent-written content is rendered inside the app. The summary text and the prototype pages are no longer drawn in the chat.

## 7. Between repositories

None. No backend route or contract change. Only `harel-pdlc-frontend` changes; its workspace journey doc is updated in the same change.

## 8. Risks, and what was not tried

- **Approvers now leave the chat to read the summary.** That is one extra click compared with today, and it is what the story asks for.
- **Comparing the prototypes now happens in the Artifacts panel**, not on the card.
- **The run card is still a block above the message.** If the story's author counts it as a message, this does not fully satisfy them. See section 2.
- **Not tried:** the change has not been run against the local stack yet. The build verifies it with component tests and, where the stack is available, by driving an epic at the PRD gate and a lean story at plan review in a browser.
- **Not seen:** the ticket's screenshot.

## 9. Done when

| Check |
|---|
| At the PRD gate, the thread after the PO's last message holds one agent message containing the reply, a PRD link and "Approve PRD & continue". |
| At the stories gate, one agent message holds the reply, a backlog link and "Publish to Jira". |
| A turn that saved two replies shows both texts inside one agent message. |
| At a lean story's plan review, one agent message holds the reply, links to `plan.md` and `summary.md`, and "Approve plan & continue". No summary text is rendered in the chat. |
| The agent's questions and the questions card are one message with a single "Answer inline". |
| The prototype step's message shows concept links and "Go with A / Go with B", with no preview frames. |
| On Implement / Watch CI, once the build is waiting, the build's note, a pending decision and the merge-request review card are inside one message under the run card. While it runs, the run card is last. |
| A PRD with no page URL, and a summary with no link, each show as "not linked yet" in the message. |
| After the last user message, the thread never holds more than one agent avatar. |
| Lint, unit tests, component tests, contract check and build pass in `harel-pdlc-frontend`. |
