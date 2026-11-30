# HALO-164: admins can read and work every user's stories

On a project's All Items page, an admin can see and work every story in the project, not only the stories assigned to them in Jira.

## 1. Your choice

None.

## 2. Decided differently from what was asked

- **An admin still cannot start an unassigned story.** The story says admins should be able to operate the stories of all users, and an unassigned story belongs to no user. Halo's board start only picks up a Jira Story that has an assignee, and the code's commits are authored as that assignee. To start an unassigned story, an admin assigns it in Jira first, as anyone does today.

## 3. What changes for people

- **Admins, Not Started tab:** an admin now gets the one-click ▶ Start on a teammate's Story, not only on their own. The Story still needs the AI-Factory label, or Halo must be allowed to add it. Unassigned rows keep the "Start in Jira" link.
- **Admins, story page:** the Start card offers Start on a teammate's published story. Today it says "only its assignee can start it".
- **Admins, stories shared from another project:** a story another project owns that this project's board also shows now appears for an admin, with its real assignee. Today only its assignee sees it here.
- **Admins, running stories:** nothing changes. An admin can already open and work these (approve, request changes, message, stop, rewind, implement) whoever they are assigned to. The plan adds a test that pins this down.
- **Non-admins:** nothing changes.
- **Local development with sign-in off:** everyone counts as an admin there, so the dev persona can now start any assigned Story.
- **Unchanged for everyone:** the side work list stays personal ("my stories").

## 4. Decisions and assumptions

**Decisions**

- **Who counts as an admin:** Halo's existing admin check, the same one every other admin bypass uses. It covers a user in an admin group, a guest signed in with the shared guest code, the service token, and everyone when sign-in is off.
  - Not chosen: limiting it to signed-in users in an admin group. That would make "admin" mean something narrower here than everywhere else in Halo.
- **Only the "you must be the assignee" rule is lifted.** The other Start rules stay for admins too: the story must not be Done or blocked, needs the AI-Factory label, and must be assigned to someone. The rules about which project owns a shared story are unchanged.
- **Commits stay authored as the story's Jira assignee,** not the admin who pressed Start. Halo still records the admin as the person who started it, as it does today for whoever presses Start.
  - Not chosen: crediting the admin as the commits' author.
- **An admin needs no work email to start a story.** The email is only used to match the caller against the Jira assignee.
- **The backend tells the frontend whether to show ▶ on teammates' rows,** through a new flag on the Not Started list.
  - Not chosen: the frontend deciding from its own admin flag. That flag is also true when sign-in is off, which could drift from the backend's rule.

**Assumptions**

- **Checked in the code:** every story read and write route already lets admins through, and nothing behind those routes checks the Jira assignee. The assignee is only checked by the two Start rules and the shared-story view. If this were wrong, admins could still not work teammates' running stories. The new test would catch it.
- **Checked in the code:** the web app's permission check already passes admins on every story control.
- **Not checked against a real Jira site:** an admin moving a teammate's Story to In Progress starts it the same way an assignee's move does. If it does not, the admin's ▶ reports an error and the story stays in Not Started.

## 5. Removed or switched off

- **The "only the Story's assignee can start it from Halo" rule is lifted for admins.** Today it stops anyone from starting work that was handed to someone else on the Jira board. It still applies to everyone who is not an admin.
- **The "shared stories are shown only to their assignee" rule is lifted for admins.** Today it keeps another project's shared stories out of this project's lists for everyone except their assignee. It still applies to non-admins.

## 6. Data, security and privacy

- No new data is stored, and no new table, column or retention is added.
- **Who may call what:**
  - Admins may start any assigned Story, both from the Not Started tab and from the story page.
  - Every other route keeps its current check.
  - A non-admin member who is not the assignee is still refused.
- **Guests:** a guest signed in with the shared guest code is an admin today, so guests gain this too.
- **Data shown to admins:** an admin sees the Jira display names of shared stories' assignees, as members already do for the project's own stories. Emails are never shown.
- **Jira writes:** no new kind. A Start moves the Story to In Progress, and adds the AI-Factory label only where the deployment already allows that, exactly as today.

## 7. Between repositories

- **harel-pdlc-backend:**
  - The Start rules change.
  - The Not Started list (`GET` workspace not-started) gains one field, `mayStartAnyAssigned`.
  - The regenerated API contract file is part of this change.
- **harel-pdlc-frontend:**
  - Copies the new API contract.
  - Shows ▶ on teammates' rows when the flag is set.
- **Order:** the backend lands first, or together with the frontend. A frontend built against the new contract on an old backend shows no ▶ for teammates' rows, which is today's behaviour.
- No change to the agent, infra or marketplace repositories. The infra check that the two contract copies match keeps passing once both land.

## 8. Risks, and what was not tried

- **Broader reach:** every admin, including any holder of the shared guest code, can now start anyone's work. This follows Halo's existing definition of an admin.
- **Tests change:** some existing tests change their expectations for the auth-off dev persona, since it is now treated as an admin for Start as well.
- **Not tried:** an end-to-end run against a real Jira site or a sign-in-enabled environment. Checks are automated tests plus an optional manual walk-through.

## 9. Done when

| Check | Expected |
|---|---|
| Admin opens All Items → Not Started on a teammate's labelled Story | ▶ Start is shown, and pressing it starts the story |
| Non-admin member, same row | "Start in Jira" link, and no ▶ |
| Admin, unassigned Story row | "Start in Jira" link, and no ▶ |
| Admin opens a teammate's published story | the Start card offers Start, and it starts |
| Non-admin member who is not the assignee, same story | Start is refused with "only its assignee can start it" |
| Admin on a teammate's running story: reads, message, decision, stop, rewind | all allowed, none refused (automated test) |
| Admin views a project whose board shows another project's shared stories | all of them listed, each with its real assignee |
| Backend and frontend test suites and contract checks | pass |
