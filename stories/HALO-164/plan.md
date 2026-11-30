# HALO-164 — Admins get read/write on every user's stories (All Items)

## Summary (for the approver)

On a project's All Items page, an admin should be able to see and work every story in the project, not only stories assigned to them in Jira.

Most of this already works. Every project and story route gate lets admins through (`harel-pdlc-backend/internal/httpapi/access.go`: `gate`, `featureGate`, `authorizeProject`). The SPA's `can()` (`harel-pdlc-frontend/src/lib/access.ts`) also passes admins on every story control: drive, approve, implement, stop. So an admin can already open and work a story that is already running, whoever it is assigned to.

Three rules still tie a story to its Jira assignee, and each one blocks an admin:

1. **Starting from the story pane.** `storyStartOwnerRefusal` / `startOwnerRefusal` (`internal/httpapi/story_start_owner.go`) refuses anyone but the assignee. It is used by both `GET /features/{id}/start-eligibility` (which the pane's Start card reads) and `POST /features/{id}/start` (`handlers.go:778`).
2. **Starting from the Not Started tab.** The ▶ is shown only for `assignee === 'me'` (`mayStartHere`, `WorkspaceAllItems.tsx:59`). The backend refuses everyone else through `JiraStore.startRefusal` (`adapters/ticket/jira_start.go:349`). `CheckStart` and `StartInJira` both call it from `postStartInJira`. `postStartInJira` also refuses a caller with no email up front.
3. **Stories linked from another project** (a story another project owns that this project's board also shows). These appear in the selected project's tree only for their assignee (`callersLinkedStories`, `workspace_assignee_filter.go:102`), so an admin's All Items never lists other people's linked stories.

The change lifts these three assignee rules for an admin and keeps every other rule as it is:

- the story must not be Done
- it must not be blocked
- it needs the AI-Factory label, or it must be labellable (`JiraStartActionEnabled`)
- it must be assigned to someone
- the ownership, board and claim rules stay as they are

Commits keep being authored as the story's assignee (`workflow/commit_author.go`), so an admin starting someone's story does not take credit for its code. Halo records the admin as the person who pressed Start (`RecordStoryStart`), as it does today.

**Who counts as an admin here:** whoever Halo already treats as an admin, which is `Server.isAdmin(r)` / `Identity.IsAdmin`. Every other admin bypass uses this check (`gate`, `featureGate`, `authorizeProject`, `callerProjectView`). It covers:

- a signed-in user in an admin group
- a guest (the shared guest code is the grant, and `TestAdminBypassesEveryProjectCheck` already treats guests as admins)
- the service token
- every caller while auth is off (`TestAuthOffEveryoneIsAdmin`)

The story says "admins in Halo", so the change uses the same definition rather than inventing a narrower one.

One consequence: with auth off, the dev persona may now start any assigned Story too, as it already passes every other check. A persona with no work email can start one as well, because the email is only needed to match the assignee.

**Operating a running story is already allowed.** The fact behind this was checked in the code:

- Every story route, reads and writes alike, sits behind `featureGate(...)` (`internal/httpapi/server.go:405-460`). The writes include decisions, messages, cancel, rewind, extend, retry-chat, implement and its retry and cancel, and run-mode.
- `featureGate` and `gate` return early for `isAdmin`.
- Matching against the Jira assignee happens only in the Start rules (`startOwnerRefusal`, `startRefusal`), in the linked-story view and gate (`callersLinkedStories`, `linkedAssigneeMay`, which `featureGate` skips for admins), and in the list's assignee labels.
- The "claim" rules in this plan decide which *project* owns a Story shared by several boards (`startOwnership`, `holderElsewhere`). They never check which *person* is calling.
- On the frontend, `can()` returns true for `isAdmin` (`src/lib/access.ts:66`), and `tests/unit/access.test.ts` already covers it.

What was missing is a test that pins this down for a story someone else owns, so one is added (backend test 7a below).

**Unchanged:** the side work list (`isMyStory` / `workListItems`) stays personal. Who may *see* All Items is unchanged, since admins already see every project.

## Repos touched

- `McK-Private/harel-pdlc-backend` (target `develop`): the rule, the API field, tests, docs.
- `McK-Private/harel-pdlc-frontend` (target `develop`): the ▶ on Not Started rows, the contract copy, tests, docs.
- No change to harel-agent, harel-pdlc-infra, harel-pdlc-marketplace or the artifacts repo code. The infra `openapi` shared-fixture row compares the backend file with the frontend copy, and both are updated together.

## Backend changes (`harel-pdlc-backend`)

1. **Admin check:** reuse the existing `s.isAdmin(r)` (`internal/httpapi/access.go`) everywhere below. Add no new helper. Wherever this plan says "admin", it means `s.isAdmin(r)`.

2. **Story-pane Start (`story_start_owner.go`)**:
   - Change `startOwnerRefusal(email, issue)` to `startOwnerRefusal(email string, anyAssignee bool, issue ticket.Issue)`.
   - The label check and the "assigned to someone" check stay.
   - When `anyAssignee` is true, skip the email-required and assignee-match checks and return "".
   - The unassigned message for an admin reads "assign %s in Jira to start it" (not "to yourself").
   - `storyStartOwnerRefusal` passes `s.isAdmin(r)`.
   - This covers both the eligibility GET and the Start POST.

3. **Not Started Start (`adapters/ticket/jira_start.go`)**:
   - Add an `anyAssignee bool` parameter to `startRefusal`, `JiraStore.StartInJira`, `JiraBoard.CheckStart` and `JiraBoard.StartInJira`.
   - With it set, `startRefusal` keeps the Done, blocker and unassigned refusals and skips the email and assignee match, including the `FindUserByEmail` lookup.
   - Update the interface that `s.boardReader()` returns, plus its fakes and mocks. Find them with `grep -rn "StartInJira(\|CheckStart(" --include=*.go`.

4. **`internal/httpapi/workspace_not_started.go`**:
   - In `postStartInJira`, read `admin := s.isAdmin(r)`.
   - Refuse a missing email only when `!admin`.
   - Pass `admin` to `CheckStart` and `StartInJira`.
   - In `getWorkspaceNotStarted`, set a new answer field `MayStartAnyAssigned bool \`json:"mayStartAnyAssigned"\``, true for an admin. Its doc says the caller may start a Story assigned to anyone, with the same label rule.
   - Drop the "None of these is marked yours" reason for an admin, because it would mislead.

5. **Linked stories (`workspace_assignee_filter.go`, `workspace.go:275`)**:
   - For an admin, `callersLinkedStories` keeps every linked live story and still reads their assignees.
   - `appendWorkspaceLinkedStories` takes the classification per story instead of hard-coding `workspaceAssigneeMe`.
   - Factor the me/unassigned/other switch in `classifyWorkspaceStories` into a helper (`classifyAssignee(caller, assignee)`) and reuse it, so the logic is not duplicated.
   - A failed board read for an admin is logged and shows none, as today.

6. **Contracts and docs** (per backend AGENTS.md):
   - Run `make api-contract`, then commit `docs/api/openapi.json`.
   - Update `docs/api/endpoints.md` and `docs/api/frontend-api-contract.md` for the start-eligibility and start rules, the not-started `mayStartAnyAssigned` field, and the start-in-Jira rule.
   - Update `docs/integrations/jira-integration.md` if it states the assignee-only Start rule.
   - Update `docs/integrations/entra-sso.md` where it lists what admins bypass.

7. **Tests** (extend the existing files, using the same fixtures they already use):
   - **7a. Admins operate a story someone else owns.** Add to `access_test.go` (`accessServer`, the same two bearers as `TestAdminBypassesEveryProjectCheck`: admin group and guest).
     - Seed a running story in a project where the admin has no team row. Assign it on the tracker to someone else, and give that person a team row.
     - Reads must answer 200: `GET /api/features/{id}`, `/decisions`, `/start-eligibility`.
     - Writes must get past the gate, not 403: `POST /messages`, `/decisions/{decisionID}`, `/cancel`, `/rewind`.
     - Run the same requests as a Developer member who is not the assignee. They also pass, which shows that no assignee check guards operation. A non-member gets 403 `project_access`.
   - `story_start_owner_test.go`: an admin, by group or as a guest, may start another person's story, but not an unassigned or unlabelled one. A Developer member who is not the assignee keeps today's refusal. These tests already run with auth on (`ownerServer`).
   - `adapters/ticket/jira_start_test.go`: `startRefusal` with `anyAssignee` skips the match and still refuses Done, blocked and unassigned stories.
   - `workspace_not_started_test.go`:
     - An admin with no matching email starts an "other" story and gets 200.
     - A non-admin member still gets 409 `startClauseNotYours`.
     - `mayStartAnyAssigned` is true only for an admin.
     - With auth off everyone is an admin, so the dev-persona tests change. `TestWorkspaceNotStartedForAMockPersonaMarksNoneItsOwn` now expects no "none is yours" reason and `mayStartAnyAssigned: true`. `TestWorkspaceStartInJiraAsTheDevPersona` must not expect a refusal on another person's story.
     - Any case asserting the "not yours" refusal moves to an auth-on server with a non-admin member.
   - `workspace_assignee_filter_test.go`: an admin sees all linked stories, each classified as me, other or unassigned. A non-admin sees only their own.

## Frontend changes (`harel-pdlc-frontend`)

1. **Contract**: run `BACKEND_REPO=../harel-pdlc-backend-e936d14678 npm run contract:generate`. Commit `contracts/openapi.json` and `src/lib/api.generated.ts`. Add `mayStartAnyAssigned: boolean` to `WorkspaceNotStarted` in `src/lib/types.ts`, so that `api.contract.ts` passes.

2. **`src/halo/workspace/WorkspaceAllItems.tsx`**:
   - Change `mayStartHere(story, mayAddLabel)` to `mayStartHere(story, mayAddLabel, mayStartAny)`. It returns true when `(story.assignee === 'me' || (mayStartAny && story.assignee === 'other')) && (story.hasFactoryLabel || mayAddLabel)`.
   - `NotStartedTable` passes `answer.mayStartAnyAssigned`.
   - Update the comment above `mayStartHere`.
   - Unassigned rows keep the "Start in Jira" link and its `startInJiraHint` tooltip.

3. **Story pane**: no code change. Its Start card already follows `start-eligibility`, and every other control already passes admins through `can()`.

4. **Tests**:
   - Extend the Not Started cases in `e2e/workspace-work-list.component.spec.ts`, or wherever `start-in-jira-button` is asserted. Mock `mayStartAnyAssigned: true` and assert that an "other" row shows the ▶ and an "unassigned" row does not. With `false`, an "other" row shows the link.
   - Update existing fixtures that build `WorkspaceNotStarted` with the new field. `npm run lint` lists them.

5. **Docs**: update `docs/journeys/workspace.md` (All Items, Not Started: admins start any assigned Story).

## Verification

- Backend: `make fmt vet`, `make test` (it runs `api-verify` and `wire-verify`), or at least `go test ./internal/httpapi/... ./adapters/ticket/...` followed by `make api-verify`.
- Frontend: `npm run lint`, `npm run test:unit` (api-contract test), `npm run contract:verify`, and `npm test -- e2e/workspace-work-list.component.spec.ts` plus the full component suite.
- Cross-repo: `make verify-shared-fixtures` in harel-pdlc-infra, which confirms the openapi copies match. This is a read-only check and infra is not changed.
- Manual, if an auth-enabled environment is available: sign in as an admin who is not a story's assignee. Open the project, then All Items, then Not Started. Press ▶ on a teammate's labelled story and check it starts. Open a teammate's published story and check its Start card offers Start. Open a teammate's running story and check that approve and request-changes work. A non-admin still sees "Start in Jira" on teammates' rows.

## Open points the approver may want to change

- **Unassigned stories stay unstartable** even for an admin. Jira's board start needs an assignee, and commits are authored as the assignee.
