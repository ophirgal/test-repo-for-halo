# PLAY2-9 — QA-20261130-S3 D: script prints `d s3`

## Context
QA wants a small Bash script, `qa/qa-20261130-s3-d.sh`, that prints `d s3` and exits 0. The `qa/` directory isn't in the repo yet, so this story creates it. This story blocks PLAY2-8.

## Change
Add one file, **`qa/qa-20261130-s3-d.sh`**, written in the same style as the existing `hello_world.sh`:

```bash
#!/usr/bin/env bash
# PLAY2-9: print "d s3" and exit 0. Arguments are ignored. Needs nothing beyond Bash.
printf '%s\n' 'd s3'
```

- Set the executable bit (`chmod +x`). It does no harm, and the acceptance check runs the script through `bash` either way.
- Don't add or change any other file: no README, no tests, no CI. The story says "Only this one file is added".
- **The plan folder will be in the merge request.** The platform commits `stories/PLAY2-9/` (`plan.md`, `summary.md`, `approval.json`, `implementation-log.md`) to this same work branch. Every earlier story's folder reached `main` this way: `origin/main` already holds `stories/HALO-128/`, `stories/SCRUM-126/` and the others. The build must not create, edit or delete anything under `stories/PLAY2-9/`, because the platform's process depends on those files. So the build adds exactly one file of its own. The merge request will also carry the platform's plan records, as every story in this repo has. The developer decides whether that meets "only this one file is added".

## Verification
- `bash qa/qa-20261130-s3-d.sh; echo "exit=$?"` → prints `d s3`, then `exit=0`.
- `[ "$(bash qa/qa-20261130-s3-d.sh)" = "d s3" ]` → true, which means there is no extra output or whitespace.
- `git diff --name-only main...HEAD` (unfiltered) → lists `qa/qa-20261130-s3-d.sh` and otherwise only paths under `stories/PLAY2-9/`. Any other path fails the check. Record the full list in the implementation log so the developer sees the whole merge diff.
- Security checklist: no secrets, no network access, no dependencies.
