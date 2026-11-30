# HALO-167: Sidebar item separation (summary for approval)

## 1. Your choice

None.

## 2. Decided differently from what was asked

- **"hr separator" (story):** the sidebar has no `<hr>` element. The line is drawn with styling on the list row, and the plan keeps it that way instead of adding `<hr>` elements. People see the same thing either way, and this keeps the list's structure unchanged.

The developer has ruled on nothing yet.

## 3. What changes for people

Only in the sidebar's **PO and Dev** view, the only view that draws section lines:
- The line between epic sections is shorter. It stops 12px short of each side of the list, so it no longer runs edge to edge.
- A line of the same kind now separates the last epic section from the stories that sit under no listed epic. Before this change, those stories looked like part of the last epic.
- The **PO** view and the **Dev** view stay flat lists with no lines, as today.

## 4. Decisions and assumptions

**Decisions**
- **12px inset on each side**, using an existing spacing token. The story says "shorten" but gives no length. 12px puts the line just inside where row text starts. Not chosen: a larger inset (16px) or a fixed short centred rule. This value is a one-line change if reviewers want it shorter.
- **The new line goes above the first story that has no epic, and only when an epic section comes before it.** A list made only of such stories gets no line, because there is nothing to separate it from. Not chosen: a line above every story that has no epic, which would split that group.
- **Same spacing above and below the line as today.** Only the line's length changes.

**Assumptions**
- Checked in the code: stories that have no listed epic always come after all epic sections in the PO and Dev list. If that order changed later, the line would still mark where that group starts.
- Checked in the code: only the PO and Dev view draws lines.
- Not checked in a browser yet: the status pill that appears on hover over a row is not clipped after the change. The line's new styling makes the list row a positioning parent. The pill is drawn in a separate layer, so this should not matter. The build's browser check confirms it.

## 5. Removed or switched off

- The existing rule "stories with no epic get no line of their own" is reversed. The rule's only job was visual, and two component tests and the workspace journey doc state it. The plan updates the tests and the doc to the new behaviour. Nothing else depends on it.

## 6. Data, security and privacy

No change. The change is display-only in the frontend: no new data, storage, requests or permissions.

## 7. Between repositories

Only `harel-pdlc-frontend` changes. No API or contract change, and nothing has to land first.

## 8. Risks, and what was not tried

- The length is a judgement call. A reviewer may want a different inset, which is easy to change.
- A tighter line was not tried in other themes or at narrow sidebar widths beyond the standard browser check.

## 9. Done when

| Check |
|---|
| In PO and Dev view with two or more epics, the line between epic sections stops short of both edges of the list. |
| In PO and Dev view, a line separates the last epic section from the stories that have no epic. |
| In PO and Dev view with only stories that have no epic, no line appears. |
| PO view and Dev view show no lines. |
| Hovering a row's status icon still shows the full status pill. |
| Lint, unit tests, component tests and the build pass, and the workspace journey doc describes the new line. |
