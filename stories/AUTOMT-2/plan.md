# Plan — AUTOMT-2: Add a CODE_OF_CONDUCT.md with a short code of conduct

## Context
Contributors want a short code of conduct in the repo root. The repo
(`ophirgal/test-repo-for-halo`, target branch `main`) has no
`CODE_OF_CONDUCT.md`, no `CONTRIBUTING.md`, and no AGENTS.md/CLAUDE.md or
`.factory/memory/`. Nothing in the README mentions conduct or contributing.

Done when: `CODE_OF_CONDUCT.md` exists at the repository root with at most five
short rules.

## Change
Create one new file, `CODE_OF_CONDUCT.md`, at the repo root, with exactly this content:

```markdown
# Code of Conduct

Everyone who contributes to this repository agrees to these rules:

1. Be respectful and kind to everyone.
2. No harassment, insults or personal attacks.
3. Critique the work, not the person.
4. Welcome newcomers and help them get started.
5. Report problems to the repository maintainers.
```

## Decisions and assumptions (for the MR reviewer)
- **Original short text, not the Contributor Covenant.** The story asks for at
  most five short rules; the Covenant is long and would need trimming that
  changes its licensed text. Five plain one-line rules meet the criterion.
- **Exactly five rules** — the maximum allowed; each a single short sentence.
- **Reporting contact is generic** ("the repository maintainers"): no email or
  name is invented. A maintainer can add a contact later.
- **No other files changed.** Linking it from README.md is out of scope;
  conservative and easy to add later.
- English, matching the README.

## Verification
- `test -f CODE_OF_CONDUCT.md` at the repo root.
- `grep -cE '^[0-9]+\. ' CODE_OF_CONDUCT.md` → `5` (≤ 5 rules).
- `git diff --stat main...HEAD` shows only `CODE_OF_CONDUCT.md` (plus the plan
  folder `stories/AUTOMT-2/` the platform manages).
- Existing tests are unaffected (docs-only); optionally run
  `bash test_hello_world.sh` as a sanity check.
- Security checklist: no secrets, IDs, hosts or dependencies — docs only.
