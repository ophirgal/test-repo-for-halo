# PLAY2-8 — QA-20261130-S3 C: script prints `c s3`

## Context
QA wants a script at `qa/qa-20261130-s3-c.sh` that prints `c s3` and exits 0. The story says only this one file may be added. Nothing else in the repo changes. PLAY2-9 is blocked by this story, so the path and output must match the story exactly.

## Change
Repo: `ophirgal/test-repo-for-halo`. Branch: `halo/feat/play2-8-20261130-104422`. Target branch: `main`.

Add **one new file**, `qa/qa-20261130-s3-c.sh`. The `qa/` directory doesn't exist yet. Creating it is fine because only this file goes in it. Follow the style of the existing `hello_world.sh`:

```bash
#!/usr/bin/env bash
# PLAY2-8: print "c s3" and exit 0. Arguments are ignored.
printf '%s\n' 'c s3'
```

- Give the file mode 755 (`chmod +x`), as `hello_world.sh` has. The acceptance check runs it with `bash`, so the mode is a convenience only.
- Don't add tests, a README entry or CI changes. "Only this one file is added" rules them out.

## Verification
- `bash qa/qa-20261130-s3-c.sh; echo "exit=$?"` → prints `c s3`, then `exit=0`.
- `[ "$(bash qa/qa-20261130-s3-c.sh)" = "c s3" ]` → true (the output is exactly `c s3` plus one newline).
- `git diff --stat main...HEAD -- . ':!stories'` → shows only `qa/qa-20261130-s3-c.sh` added. Files the platform writes to the plan folder `stories/PLAY2-8/` aren't counted.
- Security checklist: no secrets, no outbound hosts and no dependencies.
