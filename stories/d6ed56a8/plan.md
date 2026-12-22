# Plan: remove hardcoded Jira fields/values Halo adds on create

## Context
Halo's default Jira Data Center template adds Harel-specific fixed values to every issue it creates: Squad, a due date, and the Squad option id on Requests. Projects now have per-project "Fields on created issues" settings (`domain.JiraIssueFields` / `JiraIssueTypeFields` in `harel-pdlc-backend/internal/domain/jira_issue_fields.go`), so admins can set these themselves. Goal: the built-in template sends only what every Jira needs, plus per-issue links.

## Blocker: the code is not in this story's writable scope
- The hardcoded fields live only in **`harel-pdlc-backend`**: `adapters/ticket/jira_template.go`, `DefaultJiraTemplate` (read at `fbf7a6b3`). `internal/config/config.go:691` picks it when `HALO_JIRA_TEMPLATE_FILE` is unset.
- This story's only target repo is **`ophirgal/test-repo-for-halo`**. A search of it (`git grep -i jira / customfield / squad`) finds no Jira code, only mentions of Jira in old story specs under `stories/`.
- So this build **makes no code change and opens no merge request**. Its only write is the build log `stories/d6ed56a8/implementation-log.md`, which the factory's build step always keeps. That file sits in the plan folder, so it opens no merge request. The log says: `blocked: harel-pdlc-backend is not a target repo of this story`.
- To deliver the story, someone has to add `harel-pdlc-backend` to this story's target repos, or file the story again in the project that owns it. The section below is the build plan for that run.

## The change (for `harel-pdlc-backend`, once it is in scope)
In `adapters/ticket/jira_template.go`, `DefaultJiraTemplate(dataCenter=true)`:
- **Epic and Story:** remove Squad `customfield_20303` (`DefaultJiraSquad`) and `duedate` (`JiraValueCreatedAtOffset`). Drop `DueDateOffsetDays: defaultJiraDueDateOffsetDays`.
- **Request:** remove Squad by option id (`DefaultJiraRequestSquadID`).
- **Unused constants:** delete `DefaultJiraSquad`, `DefaultJiraRequestSquadID`, `defaultJiraDueDateOffsetDays`, `jiraFieldSquad` and `jiraFieldDueDate`.
- **Doc comments:** rewrite the comments on the const block and on `DefaultJiraTemplate` to say that fixed values come from project settings.
- **Keep `JiraValueCreatedAtOffset` and `DueDateOffsetDays` on the template type.** YAML templates use them: `configs/jira-template.example.dc.yaml`, `configs/jira-template.example.cloud.yaml` and `docs/jira-template-migration.md`.
- **Cloud template:** no change needed. It already sends only summary, project, issue type, and the Story's parent epic key, which is set per issue. It has no fixed values.

## Decisions
- **Keep the per-issue link fields** on Data Center: Epic Name `customfield_10102` (the summary), Epic Link `customfield_10100` (the parent epic's key) and the Request assignee (the publisher).
  - The story lists these too, so this departs from it.
  - Reason: Halo works out each of these per issue, so they are not fixed values. The settings only store fixed picks (`JiraFieldPick.Values`), so an admin cannot set "this issue's parent epic". Dropping Epic Link would leave Data Center stories unlinked from their epic.
  - This is easy to reverse if the requester wants them gone anyway.
- The `HALO_JIRA_TEMPLATE_FILE` override stays as it is.

## Tests (to update in `harel-pdlc-backend`)
- `adapters/ticket/jira_template_default_test.go`: the Data Center Epic, Story and Request payloads no longer contain `customfield_20303` or `duedate`. They still contain Epic Name, Epic Link and the assignee.
- Fix the tests that use the removed constants:
  - `adapters/ticket/jira_dialect_test.go`
  - `adapters/ticket/jira_issue_defaults_test.go`
  - `internal/httpapi/jira_issue_fields_test.go` (the Squad row that came from the template goes away)
- Run `go build ./... && go test ./adapters/ticket/... ./internal/httpapi/... ./internal/config/...`.

## Left out
- Adding Squad or a due date to existing projects' settings. Per the story, admins add them.
- Any frontend change.
