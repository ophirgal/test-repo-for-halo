# HALO-139 — Make the Story Start button's error message user friendly

## 1. Feature Overview

**Status:** ready for specification. The developer answered the intake on 2026-11-29: "for all questions, go with your first recommended option, make your own decisions". So: (Q1a) one short sentence for each kind of failure, (Q2a) the technical detail kept reachable but out of the way, and (Q3) only the ▶ on the Not Started tab.

**Summary.** On the Workspace's **View all › Not Started** tab, a row the user may start has a one-click ▶ button (Start in Jira). When the start fails, the user sees one short sentence in plain language. It says what went wrong and what to do next, and it never disturbs the table. The technical detail (status, the server's raw reason including Jira's text, the request id) stays available behind a "Show details" control, with a way to copy it.

**What develop already does (verified on the target branch).** Part of this story was delivered before this run:
- **`HALO-139-W1`** (`harel-pdlc-backend`, PR #845). Start-in-Jira refusals now answer with one plain reason clause, for example "only the story's assignee can start it from Halo" or "sign in with your work account to start it" (`internal/httpapi/workspace_not_started.go:335-670`).
- **`HALO-139-W2`** (`harel-pdlc-frontend`, PR #498). A failed ▶ no longer writes text into the row. It raises a dismissible error notice in the workspace's notification layer (`src/halo/workspace/Workspace.tsx:393-415`). The sentence comes from `src/lib/startFailure.ts`:
  - a 409 with a reason reads "Couldn't start KEY: <reason>.";
  - **every other failure** reads the same generic "Couldn't start KEY in Jira. Try again, or start it in Jira.", including a Jira failure (502), no permission (403), a sign-in failure and a network error.

  The status and the request id are written only to the browser console.

So the table-layout problem from the screenshot is already fixed on develop, and refusals already read in plain language. **This specification covers what is left of the decisions taken:**
- a distinct sentence for each remaining failure kind, instead of one generic line (Q1a);
- the technical detail and the request id reachable from the screen, not only from the console (Q2a).

**Problem.** Today a Jira outage, a missing permission and a dropped connection all read the same, so the user cannot tell whether to retry, ask an admin or check their network. And when they report the failure, they have no request id to give, because it is only in the developer console.

**Target user.** A project member (developer role) who starts their own Jira Story from Halo's Not Started tab.

## 2. Goals & Non-Goals

### Goals
- A failed ▶ start on the Not Started tab tells the user, in one short sentence, which kind of failure it was and what to do next.
- The technical detail and the request id can be seen and copied from the screen, so the user can report the failure, but they are hidden until the user asks for them.
- The table never changes width, row height or column position because of a failed start. This holds on develop today and must keep holding.

### Non-Goals
- **When** a start is refused. The ownership, AI-Factory label, Done and dependency rules stay as they are; only how a failure is shown changes.
- The wording of the refusal reasons the backend already writes (`HALO-139-W1`). They are shown as they come.
- **Start story** inside a story's conversation pane. It keeps today's behaviour exactly (Q3).
- The Not Started tab's whole-table load error, and every other error message in Halo.
- Moving the failure back into the table row. The notification placement from `HALO-139-W2` stays.

## 3. Functional Requirements

- **FR1 — One sentence per failure kind (▶ only).** When a ▶ start fails, the notice shows exactly one sentence, chosen by the kind of failure. `KEY` is the Story's Jira key.

  | Failure kind | Sentence shown |
  | --- | --- |
  | Refusal with a reason from Halo (not your Story, label can't be added, Story is Done, blocked by an unfinished Story, not signed in with a work account, already started elsewhere, …): a 409 with a reason | `Couldn't start KEY: <reason>.` (unchanged from develop) |
  | No permission on the project (403) | `Couldn't start KEY: <the server's reason>.` when the refusal carries one (it names the missing role); otherwise `Couldn't start KEY: you don't have permission to start stories in this project. Ask a project admin for the developer role.` |
  | Sign-in expired or missing (401) | `Couldn't start KEY: your Halo sign-in has expired. Sign in again, then try again.` |
  | Jira failed (502) | `Couldn't start KEY: Jira didn't accept the change. Try again in a moment, or start it in Jira.` |
  | Halo could not be reached (network error, no response) | `Couldn't start KEY: Halo couldn't be reached. Check your connection and try again.` |
  | Anything else (another status, a body with no reason) | `Couldn't start KEY in Jira. Try again, or start it in Jira.` (today's generic sentence) |

  The sentence never contains:
  - the HTTP status;
  - the words "API error";
  - the request id;
  - raw text from Jira or the server, except a refusal reason Halo wrote for people (the 409 and 403 rows above).
- **FR2 — Details on request.** A notice from a failed ▶ has a **Show details** control. It is collapsed by default. Expanded, it shows these lines, each only when it is known:
  - `Status: <code>`
  - `Reason: <server's reason or detail text, Jira's raw text included>`
  - `Request ID: <id>`

  The control's label then reads **Hide details**. A network failure has no status and no request id, so its details read `No response from Halo.`
- **FR3 — Copy details.** The expanded details include a **Copy details** button. It copies the Story key, the sentence, and every line from FR2 to the clipboard as plain text, and the button reads **Copied** for about two seconds. If the copy fails, the details stay visible to select by hand and no other error is raised.
- **FR4 — Containment.**
  - Collapsed, the notice is one sentence (wrapping inside the notice's own width).
  - Expanded, long detail text wraps inside the notice and never widens it. Detail beyond about 8 lines scrolls inside the notice.
  - Nothing about the notice changes the table's width, row height or column positions.
- **FR5 — Unchanged behaviour around the notice.** Each of these stays as it is on develop:
  - one notice per Story, where a new failure replaces it;
  - the notice stays until it is dismissed;
  - the ▶ is offered again after a failure, so the user can retry;
  - a success shows ✓ and raises no notice;
  - the full error is still logged with `console.error`.

## 4. User Experience & Behavior

- **Flow.**
  1. The user presses ▶ on a Not Started row, and the button shows it is busy.
  2. On failure the row goes back to its ▶, and a red error notice appears in the workspace's notification layer with the sentence from FR1, a **Show details** control and a dismiss ✕.
  3. Pressing **Show details** expands the notice in place to show the status, reason and request id, plus **Copy details**. Pressing **Hide details** collapses it.
  4. ✕ removes the notice.
- **Look.** The notice uses the existing error style of the start-error notice (red accent, alert icon). Details are in a smaller, monospace-style block under the sentence, visually secondary to the sentence.
- **Accessibility.**
  - The notice keeps `role="alert"`, so the sentence is announced. Expanding the details does not announce them again.
  - **Show details** is a real button with `aria-expanded`, and **Copy details** is reachable by keyboard.
- **Language.** English, matching the rest of the workspace UI.

## 5. Acceptance Criteria

1. תרחיש 1: מסלול תקין — כשל של Jira. **בהינתן** שורה בלשונית "Not Started" שהמשתמש רשאי להתחיל ו-Jira נכשל (502), **כאשר** הוא לוחץ ▶, **אז** מופיעה הודעת שגיאה עם המשפט "Couldn't start KEY: Jira didn't accept the change. Try again in a moment, or start it in Jira.", **וגם** אין בה קוד HTTP, "API error", מזהה בקשה או טקסט גולמי מ-Jira.
2. תרחיש 2: מסלול תקין — סירוב עם סיבה. **בהינתן** שורה שהשרת מסרב להתחיל עם סיבה (409, למשל "only the story's assignee can start it from Halo"), **כאשר** המשתמש לוחץ ▶, **אז** מוצג "Couldn't start KEY: only the story's assignee can start it from Halo.", כמו היום.
3. תרחיש 3: מסלול תקין — אין הרשאה. **בהינתן** משתמש שאין לו הרשאה בפרויקט (403 בלי סיבה), **כאשר** הוא לוחץ ▶, **אז** מוצג "Couldn't start KEY: you don't have permission to start stories in this project. Ask a project admin for the developer role."
4. תרחיש 4: מסלול תקין — כניסה שפגה. **בהינתן** שהכניסה של המשתמש ל-Halo פגה (401), **כאשר** הוא לוחץ ▶, **אז** מוצג "Couldn't start KEY: your Halo sign-in has expired. Sign in again, then try again."
5. תרחיש 5: מקרה שגיאה — אין חיבור. **בהינתן** ש-Halo לא עונה (שגיאת רשת), **כאשר** המשתמש לוחץ ▶, **אז** מוצג "Couldn't start KEY: Halo couldn't be reached. Check your connection and try again."
6. תרחיש 6: מסלול תקין — פרטים טכניים. **בהינתן** הודעת שגיאה של ▶ שנכשל, **כאשר** המשתמש לוחץ "Show details", **אז** מוצגים בתוך ההודעה Status, Reason ו-Request ID של הכשל, **וגם** "Copy details" מעתיק אותם יחד עם המפתח והמשפט כטקסט.
7. תרחיש 7: מקרה קצה — פרטים ארוכים. **בהינתן** כשל של Jira שטקסט הסיבה שלו ארוך מאוד, **כאשר** המשתמש פותח את הפרטים, **אז** הטקסט נשבר לשורות וגולל בתוך ההודעה, **וגם** רוחב הטבלה, גובה השורות ומיקום העמודות לא משתנים.
8. תרחיש 8: רגרסיה — התחלה מצליחה וניסיון חוזר. **בהינתן** שורה שההתחלה שלה נכשלה, **כאשר** המשתמש לוחץ שוב ▶ וההתחלה מצליחה, **אז** הכפתור מציג ✓, **וגם** לא נפתחת הודעת שגיאה חדשה.
9. תרחיש 9: גבול התחום — Start story בחלונית הסיפור. **בהינתן** סיפור שה-Start story שלו בחלונית השיחה נכשל, **כאשר** ההודעה מוצגת, **אז** הנוסח וההתנהגות שלה זהים למה שיש היום ב-develop, בלי "Show details".

## 6. Dependencies & Constraints (product-level)

- **Builds on `HALO-139-W1` and `HALO-139-W2`**, both already on the target branches (`harel-pdlc-backend` `develop` 39b82a06, `harel-pdlc-frontend` `develop` 0464f263). This story extends them and reverts neither.
- **The frontend's rules** (`harel-pdlc-frontend/CLAUDE.md`):
  - never swallow an error;
  - the request id is how a failure is traced in the logs, so it stays reachable;
  - branch on status and error code, never on message text.
- **The journey doc.** `docs/journeys/workspace.md` describes the start-error notice, so it changes with the behaviour.

## 7. Technical Design (deferred to STRUCTURE)

These are left to STRUCTURE:
- how failures are classified, given that the existing `startFailureMessage` branches on status alone;
- how the details are carried to the notice;
- the clipboard mechanism;
- the styling, and the tests.

The work is expected to touch only `harel-pdlc-frontend`: the backend already sends a status, a reason and a request id on every failure.

## 8. Open Questions

None blocking. The assumptions below were decided in auto mode on the developer's instruction to adopt the first recommended option for every question.

### Assumptions (decided in auto mode)
- **A1 — Notice or in-cell line?** The chosen option (Q2a) said "one short line inside the action cell". Develop has since moved the failure into a dismissible notice outside the table (`HALO-139-W2`). That already meets the goal of never disturbing the table, and it is a merged, approved screen. **Decision:** keep the notice, and put the details and copy control in it. Moving the message back into the row would undo approved work and bring back the layout risk.
- **A2 — Scope (Q3a).** Only the Not Started ▶. Start story in the story pane keeps today's notice, since it shares the notice but is a separate button. **Decision:** no change there, and no regression.
- **A3 — Sentence wording.** The FR1 sentences were written in auto mode, in the existing "Couldn't start KEY: …" pattern.
- **A4 — Raw Jira text.** It appears only inside the expanded details, never in the sentence.
- **A5 — The screenshot.** The screenshot the story refers to never reached the intake. The criteria use the code's real failure kinds instead.

Why did the scarecrow get promoted? He was outstanding in his field.
