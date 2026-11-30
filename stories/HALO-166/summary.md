# HALO-166 — All Items tabs look like the sidebar

The All Items page loses its blue epic shading. Every row now starts with the sidebar's epic or story icon, and on all three tabs (Active, Not Started, Archived) stories are listed under their epics. Only the frontend changes (`harel-pdlc-frontend`, into `develop`).

## 1. Your choice

None.

## 2. Decided differently from what was asked

- **Some Not Started stories stay ungrouped (differs from the story, which asks for grouping on all tabs).**
  - **Which stories:** Jira Stories the factory has never picked up, so Halo holds no story for them.
  - **Why:** the page has no link from such a Story to its epic. The backend reads the Jira parent but does not send it. Grouping them would mean adding that field to the backend response and the shared API contract, which takes the story into a second repository. And even with the parent key, only Stories whose Jira epic is also a Halo epic could be grouped: there is no epic row to put the others under.
  - **Where they go:** they are listed after the grouped section, ungrouped.
  - **How to overrule:** say so at approval, and the build adds the parent key to the backend and the contract.

## 3. What changes for people

- **Icons instead of shading.** Epic rows are no longer shaded blue. Each row starts with the sidebar's purple bolt (epic) or green bookmark (story).
- **Ticket line.** The line under a title shows only the ticket key (`HALO-121`). "· EPIC" / "· STORY" is gone, because the icon says it. Screen readers hear "Epic" or "Story" from the icon.
- **Grouping.**
  - On every tab, each epic is followed by its stories, which are slightly indented. A heavier line separates one epic's group from the next.
  - When a story's epic is not on the tab itself, the epic is shown above it as a **heading row** that opens the epic. Examples: on Not Started an epic is always a heading row, because an epic is never a not-started item; on Active, a search can find a story but not its epic.
  - Heading rows are not counted.
- **Unchanged:** the tab counts, the "2 epics · 3 stories" summary, search, the status and assignee filters, and sorting. Sorting now applies to the order of the groups and to the order of stories within each group.
- **Sidebar:** looks and behaves exactly as before. Its icons now come from a component shared with All Items.

## 4. Decisions and assumptions

**Decisions**
- **Epic heading rows:**
  - **What:** an epic whose story is shown is listed above it even when the epic is not one of the tab's own rows.
  - **Why:** this is the sidebar's rule, and it keeps every story with its epic.
  - **Not chosen:** putting such stories in the ungrouped section.
- **Heading rows are not counted** in tab counts or the summary, and search and filters never match them.
  - **Why:** the counts keep meaning what they mean today.
  - **Not chosen:** counting them. A filtered Active tab would then report epics the filter excluded.
- **Order of groups:** a group sits where its epic or its first story would sort, whichever comes first. Stories keep the tab's sort within the group, and ungrouped stories come last.
  - **Not chosen:** always listing the tab's own epics before heading-row epics. That would ignore the sort the person picked.
- **Indent plus divider line to show grouping.** The sidebar groups with a divider alone, but a table already has a line between rows, so the indent is needed to make the grouping visible.
- **Kind word dropped from the ticket line**, because the icon carries it. **Not chosen:** keeping "· EPIC/STORY" next to the icon.
- **One shared icon component** used by the sidebar and All Items. **Not chosen:** a second copy of the icons.
- **Not Started stories are linked to their epic through their Halo story.** **Not chosen:** a new backend field (see section 2).

**Assumptions**
- **Checked in the code:**
  - The Not Started row type has no epic field.
  - A row with a Halo story carries that story's id, and the summary tree All Items already loads holds that story with its epic.
  - On the local tracker every Not Started row has a Halo story, so all of them can be grouped there.
- **Checked in the code:** the summary tree All Items receives includes archived items, so Archived can find its epics.
- **Checked in the code:** a story that another project owns has no epic in this project's tree, so it stays ungrouped. That is correct, because its epic is not this project's.
- **Not checked:** how many Not Started Stories on real boards have no Halo story. If most of a board's Stories were written by hand in Jira, Not Started will look mostly ungrouped, and the backend addition in section 2 becomes worth doing.

## 5. Removed or switched off

- **The blue background on epic rows.** Today it is the only thing that tells an epic row from a story row. The new icon does that job instead.
- **"· EPIC" / "· STORY" under titles.** Today it names the kind in text. The icon's accessible name ("Epic" / "Story") takes over that role.

## 6. Data, security and privacy

No new data, storage, routes or permissions. The page only rearranges data it already loads (the workspace summary and the Not Started list). Nothing is sent anywhere new.

## 7. Between repositories

None. Frontend only. No backend route or API contract changes, and nothing has to land first.

## 8. Risks, and what was not tried

- **Inconsistent grouping on Not Started:** a board whose Stories mostly have no Halo story yet shows mostly ungrouped rows, so the tab looks only partly grouped.
- **Heading rows can confuse counts:** a tab can show more rows than its count, because heading rows aren't counted. The sidebar already works this way.
- **Not tried:** sending the Jira parent key from the backend (section 2).
- **Not tried:** collapsing and expanding groups. The sidebar doesn't do it, and the story doesn't ask for it.

## 9. Done when

| Check |
|---|
| On All Items, no row has a blue background; every epic row shows the purple bolt and every story row the green bookmark. |
| On Active, each epic's in-progress stories appear directly under it, indented, and a heavier line separates one epic's group from the next. |
| On Archived, archived stories appear under their epic. |
| On Not Started, a story the factory published from an epic appears under a heading row for that epic, and clicking the heading opens the epic. |
| On Not Started, a Jira Story with no Halo story appears after the grouped section. |
| Searching Active for a story's title shows that story under its epic, and the summary counts only the story. |
| Tab counts and the summary match what they showed before the change for the same data. |
| Changing the sort reorders the groups and the stories inside each group. |
| A screen reader announces "Epic" or "Story" for each row's icon. |
| The sidebar's rows and icons look the same as before. |
| Lint, unit tests, component tests and the build pass. |
