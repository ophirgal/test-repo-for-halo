# HALO-165: Chat transcripts stay fully visible after a flow completes

**What is lost today.** Chat messages are kept in the database and are not lost. What disappears is the **run card** inside the chat: the list of steps an agent ran and, under each step, its tool calls and notes. For stories and builds this card is read from Temporal, the workflow engine. Temporal forgets a finished run after a retention period (3 days at Harel; a shorter default on local stacks). After that the card reads "This run's steps are no longer kept". Epic runs already have a fix for this; stories and builds never got one.

**What the plan does.** It extends the epic fix to story and build runs. Their run cards keep their steps and tool calls permanently.

## 1. Your choice

None.

## 2. Decided differently from what was asked

The story asks that transcripts stay "fully visible and complete" after a flow finishes. The plan does not change three things that change on the screen when a flow ends. Each was checked in the code, and none loses content:

- **The live PRD/backlog pane on an epic.** It shows the document while the agent writes it. When the turn ends it is replaced by the saved reply and a link to the finished page. It is a document preview, not chat, and the finished document stays one click away.
- **A fix step is not shown on the finished Implement card.** That fix round belongs to Watch CI, and the Watch CI card shows it with its real status, failures included. It is just not shown twice.
- **Finished steps fold closed.** Their tool calls are still there; clicking the step opens them.

The developer has made no rulings on this story.

## 3. What changes for people

- **Users (PO, developer).**
  - A story's Specify & Plan / design card, and its build card (lean or standard), keep their steps and tool calls after Temporal forgets the run.
  - "This run's steps are no longer kept" appears only for a run that was never saved (see Risks).
  - The story's "Started" detail also stops disappearing.
- **Operators.**
  - The hourly background job that saves epic runs now also saves story and build runs.
  - It logs only when it saved something or failed.
  - There is one new database table.
- **Admins.** Nothing changes.

## 4. Decisions and assumptions

**Decisions** (all mine; the developer made none):

- **Same approach as epics.** Save a copy of the run's step list once the run has ended, and answer from that copy when Temporal no longer has the run. *Not chosen:* raising Temporal's retention. That only delays the loss, and retention is a cluster setting.
- **When a run's steps are saved.**
  - When the card is first viewed after the run ends, if every step has finished.
  - By the hourly job otherwise, including a run cut short mid-step. That run is saved as Temporal reports it.
- **Where the hourly job finds runs.**
  - Runs named in the agent logs.
  - The latest run of each of the story's three flows, for every story changed in the last 30 days.

  So a run is saved even if it logged nothing and nobody opened it. *Not chosen:* Temporal's run search, because not every Temporal setup supports the query.
- **Tool calls no longer depend on Temporal.** The tool-call view works out which kind of flow a run was from the run's id and the story's saved line (lean, standard or design), without asking Temporal.
- **A card that asks for no particular run gets the latest saved run of that flow.** The story card always asks this way.
- **Saved copies hold no developer status.** The story's current state is filled in when the card is read, so a saved copy never shows a stale state.
- **Going back on a build deletes the saved copies of that build's runs**, just as it already deletes the build's logs.
- **No frontend code change.** The card already shows a saved copy. The plan adds one regression test and one docs line.

**Assumptions:**

- *Checked:* nothing deletes chat messages when a flow ends. Messages are deleted only on take-back of a message that never reached a run, a person's go-back (rewind), or deleting the story.
- *Checked:* a story always restarts on the same kind of flow it began with. This is what makes the flow type knowable from the story. *If wrong:* a very old story could show no tool calls for one of its runs.
- *Checked:* the frontend card already accepts a saved copy, a mode the epic cards use.
- *Not checked:* a story's last-updated time changes when its status changes. The hourly job relies on it to find recent stories. *If wrong:* the builder uses the story's latest message or log time instead; the plan says so.
- *Not checked against a real cluster:* the end-to-end check deletes the runs from Temporal by hand to imitate retention.

## 5. Removed or switched off

- **Nothing is switched off.**
- **Removed:** the tool-call view's call to Temporal for story and build runs. Today that call only learns the flow type, and is how a run Temporal has forgotten turns into a "not found". The fallback to Temporal stays for any other id, and for a story the database does not hold.

## 6. Data, security and privacy

- **What is stored.** New table `story_run_synoptics`, one row per ended story or build run. It holds:
  - the step list: step names, statuses, counts, times and error text, the same data the card already shows;
  - no tool-call text (that stays in the existing run logs);
  - no developer state;
  - no secrets.
- **How long.** As long as the story. Rows are deleted with the story and, for build runs, when a person goes back on the build. This matches the epic copies already kept.
- **Who may read it.** No new routes. The two existing endpoints answer from the copy under their current access checks. Only the backend writes the table.
- **External calls.** No new outbound hosts and no new dependencies.

## 7. Between repositories

- **`harel-pdlc-backend`:** the change itself, the database migration (adds a table only), tests and docs. The API's shape does not change.
- **`harel-pdlc-frontend`:** one regression test and one docs line. It works with the backend before or after this change, so the merge order does not matter.
- No other repository changes.

## 8. Risks, and what was not tried

- **A run can still be lost if the backend runs no hourly pass for the whole retention window after the run ends** (3 days at Harel). In that case the card may show the previous saved run of that flow instead of the newest.
- **The hourly job does more work.** It checks up to three flows with Temporal for each story changed in the last 30 days, every hour, skipping runs already saved. That is fine at today's volume; an index or a smaller window is the remedy if it grows.
- **Copies saved before a fix to the step labels keep their old statuses.** Their labels follow today's flow definition, as for epics.
- **Not tried:**
  - keeping the live document pane after a turn ends;
  - showing a Watch CI fix round again on the Implement card;
  - leaving finished steps open.

  All were judged not to be content loss (section 2).

## 9. Done when

| Check | Expected |
|---|---|
| Run a lean story through its build, delete its runs from Temporal, reload the story | The build card still lists its steps, and each step's tool calls open |
| Same for the Specify & Plan card and for a standard build | Steps and tool calls still shown |
| Ask the steps endpoint for a forgotten story run | 200, marked as answered from the saved copy |
| Ask the tool-call endpoint for a forgotten story run | 200 with its rounds; no call to Temporal |
| A run nobody opened, after the hourly job has run | Saved, and shown after deletion from Temporal |
| A run stopped mid-step | Saved by the hourly job, and shown as it ended |
| Go back on a build | That build's saved copies are gone |
| Delete a story | Its saved copies are gone |
| Backend unit and database tests, frontend lint, unit and component tests | All pass |
