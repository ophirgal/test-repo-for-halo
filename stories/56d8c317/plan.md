# Plan: show the app version in the README

## Context
Story: "e2e-planning-turns: show the app version in the README". Add a short README line saying which version this is, read from where the project keeps its version today.

Where the version lives today (checked in the repo with `git ls-files`, `git tag` and grep):
- `pyproject.toml` → `[project] version = "0.1.0"`. This is the only project version in the repo: no `__version__`, no git tags, no VERSION, setup.py/setup.cfg, package.json or CHANGELOG file.
- `serve.py:140` `server_version = "HelloWorld/1.0"` is the HTTP `Server` header the server sends (the standard `BaseHTTPRequestHandler` attribute). Only header tests read it (for example `tests/test_http.py:314`); it isn't used as a project version anywhere, so the README won't use it.
- Note: `pyproject.toml` names the package `ledger`. Its version is still the only one the repo has, so the plan uses it as the app version.

## Change
One file: `README.md`.

Right under the `# test-repo-for-halo` title, add one line:

```markdown
Version: `0.1.0` (from `version` in `pyproject.toml`; update this line when that changes).
```

- The line is plain static text. No script or CI step rewrites the README.
- Nothing else in the README changes.

## Departures from the story
- **"Read from" is done by hand:** the plan copies the value from `pyproject.toml` once, and the line says where it came from. Nothing keeps it in sync, so someone has to update the line by hand on every version bump. If the developer wants it to update itself, the plan grows: a small script that writes the line from `pyproject.toml`, plus a test that fails when the two don't match.

## Verification
- `grep -n '^version' pyproject.toml` shows `0.1.0`, which matches the new README line.
- `git diff --stat main...HEAD -- . ':!stories'` shows only `README.md`. The plan folder (`stories/56d8c317/`) is the platform's own record and isn't part of this change.
- No code changes, so there are no tests to run.
