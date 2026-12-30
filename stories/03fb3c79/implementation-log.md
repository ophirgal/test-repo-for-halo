## Summary
- Adds `PRICING.md` at the repo root with one sentence stating the product rule: every price shown to customers is in EUR, VAT included, rounded to whole euros.
- No other repository file changes (no code, tests or README link).

## Build
- **test-repo-for-halo**: created `PRICING.md`, one line plus a trailing newline, using the product owner's wording verbatim with only the first letter capitalised, as the plan says.
- **Ran**: `printf '…\n' | cmp - PRICING.md` exited 0. `git diff --stat main...HEAD` shows only `PRICING.md` and the platform's `stories/03fb3c79/` folder.
- **Not verified**: nothing else to verify. A doc file has no behaviour, so there are no tests, and there was no UI to screenshot.
- **Departures from the plan**: none.
