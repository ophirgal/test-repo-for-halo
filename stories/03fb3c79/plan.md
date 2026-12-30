# Plan: e2e-memories: add a PRICING.md note

## Context
The story asks for a one-sentence note at the repo root that records the product rule for prices shown to customers: in EUR, VAT included, rounded to whole euros. The story is not on Jira and links to no ticket, epic, attachment or web link, so the title and description are the whole requirement.

## Change (test-repo-for-halo, branch `halo/feat/03fb3c79-20261230-203325`, MR into `main`)
- Create `PRICING.md` at the repo root. It holds exactly one line followed by a single trailing newline:
  `Every price we show customers is in EUR, VAT included, rounded to whole euros.`
- No other repo file changes: no README link, no code, no tests.

## Decisions
- **Wording is the product owner's rule verbatim**, with only the first letter capitalised. Rewording it could change its meaning.
- **No heading and no extra lines.** The story asks for "one sentence", so a Markdown title would add content nobody asked for.
- **The rounding method is not stated** (half-up, banker's rounding and so on). The rule doesn't give one, and making one up would add a requirement.

## Repo rules
- The checkout has no `CLAUDE.md`, `AGENTS.md` or `.factory/`. `docs/` holds only HTML pages and `docs/plans/`. `PRICING.md` does not exist yet.

## Tests / verification
- `printf 'Every price we show customers is in EUR, VAT included, rounded to whole euros.\n' | cmp - PRICING.md` exits 0.
- `git diff --stat main...HEAD` shows only `PRICING.md` and the platform's own story folder `stories/<id>/`. Halo commits that folder on every story, and it is not a repo change the story makes. The last merged story MR (merge `95985fb`, story f81990c8) carried `stories/f81990c8/plan.md`, `implementation-log.md` and `approval.json` next to its one file. The build itself writes nothing else.
- No automated tests: a doc file has no behaviour to test.

## Left out
- `src/ledger/` handles amounts in several currencies (ILS, USD, EUR in `src/ledger/report.py`). It is a personal ledger report, not customer-facing prices, and the story says "nothing else changes". So it is not touched or brought into line with the rule.
