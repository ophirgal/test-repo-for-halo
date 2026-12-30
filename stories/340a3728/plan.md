# Plan: e2e-memories-2: add a SUPPORT.md note

## Context
The story asks for a one-sentence note at the repo root giving the product owner's support-hours rule: customer support answers in Hebrew and English only, Sunday to Thursday, 9:00-17:00 Israel time. The story is not on Jira and links to no ticket, epic, attachment or web link, so the title and description are all the requirements there are.

## Change (test-repo-for-halo, branch `halo/feat/340a3728-20261230-205524`, MR into `main`)
- Create `SUPPORT.md` at the repo root. It holds exactly one line and a single trailing newline:
  `Customer support answers in Hebrew and English only, Sunday to Thursday, 9:00-17:00 Israel time.`
- No other repo file changes: no README link, no code, no tests.

## Decisions
- **The wording is the product owner's rule, word for word,** except for sentence case: a capital "C" and a closing full stop, so it reads as a standalone sentence. Rewording it could change its meaning (for example, dropping "only").
- **The language clause stays,** even though the title says "support hours". The product rule includes "Hebrew and English only", so the sentence keeps it.
- **No heading and no extra lines.** The story asks for "one sentence". `PRICING.md` on `main` (story 03fb3c79) is likewise one bare sentence.
- **"Israel time" stays as written.** It is not turned into a UTC offset or "IST/IDT", because Israel uses daylight saving time and a fixed offset would be wrong for part of the year.
- **Holidays are not mentioned.** The rule says nothing about them, and adding them would add a requirement.

## Repo rules
- The checkout has no `CLAUDE.md`, `AGENTS.md` or `.factory/`. `docs/` holds only HTML pages and `docs/plans/`. `SUPPORT.md` does not exist yet on `main`, and nothing in the repo already states support hours.

## Tests / verification
- `printf 'Customer support answers in Hebrew and English only, Sunday to Thursday, 9:00-17:00 Israel time.\n' | cmp - SUPPORT.md` exits 0.
- `git diff --stat main...HEAD` shows only `SUPPORT.md` and the platform's own story folder `stories/340a3728/`. Halo commits that folder on every story (the `PRICING.md` merge `66f49fe` carried `stories/03fb3c79/` the same way), so it is not scope added by this story. The implementation log says so, so that MR reviewers don't take it for extra scope.
- No automated tests: a doc file has no behaviour to test.

## Left out
- No README or docs-site link to `SUPPORT.md`, and no support-hours text in the app (`serve.py`, `guestbook/`). The story says "nothing else changes".
