# AUTOMT-1: Add CONTRIBUTING.md with three short contribution guidelines

## 1. Your choice
None.

## 2. Decided differently from what was asked
- **AC 3 ("No other files are changed") gets one exception for the factory's own records.** The merge request will add `CONTRIBUTING.md` and also the story's plan folder `stories/AUTOMT-1/` (plan, this summary, the approval record and the build log). This repository is also the factory's artifacts repo, so the platform commits these records to the same branch. The build can't leave them out. Earlier stories already merged their folders into `main` this way (for example `stories/SCRUM-126/`). Nothing else may change.
  - **To overrule:** remove `stories/AUTOMT-1/` from the branch by hand before merging. The factory's trace for this story is then lost from `main`.

## 3. What changes for people
- Contributors find a `CONTRIBUTING.md` at the repository root with a "Contributing" heading and three guidelines:
  - Open an issue first to discuss the change you want to make.
  - Keep pull requests small and focused on a single change.
  - Describe your changes clearly in the pull request description.
- Nothing changes for operators or admins.

## 4. Decisions and assumptions
- **Decision:** the wording of the three guidelines follows the story's own examples, each phrased as one short sentence. Not chosen: other or longer guidelines.
- **Decision:** the README is not edited and does not link to the new file, because AC 3 forbids other changes. Not chosen: adding a "Contributing" link to the README.
- **Assumption, checked in the repository:** there is no `CONTRIBUTING.md` today, and the README says nothing about contributing. So there is nothing to merge with or contradict.
- **Assumption, checked in git history:** the plan-folder records go into the merge request and into `main`. If that were wrong, the exception in section 2 would not be needed.
- **Assumption, not checked:** GitHub will show the file on its contributor pages because it sits at the repository root. If not, the file is still readable at the root.

## 5. Removed or switched off
Nothing.

## 6. Data, security and privacy
No data, code, secrets, permissions or outbound calls are involved. The change is one Markdown file.

## 7. Between repositories
None. One repository, with no routes or contracts, and nothing has to land first.

## 8. Risks, and what was not tried
- The merge request lists `stories/AUTOMT-1/*` next to `CONTRIBUTING.md`. A reviewer reading AC 3 literally may flag it. Section 2 explains why.
- The guidelines are deliberately minimal. Branch naming, tests and code style are not covered.

## 9. Done when
| Check | Expected |
|---|---|
| `CONTRIBUTING.md` at the repository root | exists |
| Headings in the file | exactly one |
| Bullet points in the file | exactly three, one short sentence each |
| Files changed against `main` | only `CONTRIBUTING.md` and files under `stories/AUTOMT-1/` |
| Existing tests (`pytest`, `test_hello_world.sh`) | still pass |
