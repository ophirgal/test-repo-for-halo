# SCRUM-138: `/health` endpoint that returns the version

## Context

Story SCRUM-138: "Add a /health endpoint that returns the version. The attached spec.txt names the exact response body; follow it."

The attachment `spec.txt` is 75 bytes, and I checked it byte for byte with `od -c`. Its whole content is:

```
GET /health returns exactly: {"status":"ok","version":"e2e-attachment-7Q"}
```

The file ends with one `\n`, which is the line ending of the text file and not part of the body. The required body is therefore exactly these 45 bytes, compact, in this key order, with no trailing newline:

`{"status":"ok","version":"e2e-attachment-7Q"}`

Repo: `ophirgal/test-repo-for-halo`, branch `halo/feat/scrum-138-20261206-180016`, target `main`. It has no CLAUDE.md, AGENTS.md or `.factory/`, so the conventions come from `serve.py`, `tests/` and `README.md`.

What exists today (all checked in the checkout):
- `serve.py` is a stdlib `http.server` app with `RootOnlyHandler`. It already answers **`/healthz`** (SCRUM-122) with `{"status": "ok"}`:
  - the constants `HEALTH_PATH`/`HEALTH_BODY` (serve.py:89-91);
  - `_health()` (serve.py:152-165), which matches the path exactly (a query string is ignored), sends 200 with `application/json` and `Content-Length`, and writes the body unless the request is HEAD;
  - `do_GET` and `do_HEAD` both call `self._health()` (serve.py:306-332).
- `tests/test_healthz.py:15` defines `LOOK_ALIKES = ("/healthz/", "/healthz.json", "/HEALTHZ", "/health", "/healthzx")`. `test_look_alikes_404` asserts that each of them returns 404. **That test was put in place by SCRUM-122 and asserts that `/health` returns 404. This story reverses that guarantee on purpose**, because the story asks for `/health` to exist.
- The `version = "0.1.0"` in `pyproject.toml` is the `[project]` version of `name = "ledger"` (packages found under `src/`, i.e. `src/ledger`). It has nothing to do with `serve.py`.
- Both `tests/test_healthz.py:136` and `tests/test_http.py:352` assert `serve.ROUTES == {"/": INDEX, "/jungle": JUNGLE}`, so `/health` must not go into `ROUTES`.

## Decisions and assumptions (for the MR reviewer)

1. **Add `/health` and leave `/healthz` as it is.** It is a separate route with its own story, tests and possible probes. Renaming or removing it is out of scope.
2. **The body is the spec's literal bytes, as one constant:** `VERSION_HEALTH_BODY = b'{"status":"ok","version":"e2e-attachment-7Q"}'`. It is not built with `json.dumps`, so the serialization cannot drift. There is no separate version constant: the string lives in this one place in `serve.py`, and tests and docs quote it.
3. **The version is the fixed value the spec gives, `e2e-attachment-7Q`.** It is not read from `pyproject.toml`, because that version belongs to the unrelated `ledger` package. It is not read from git or the environment either. The spec says "returns exactly", so a computed value would break the requirement.
4. **Reuse `_health()` with a two-entry path→body map** instead of copying its header and HEAD logic into a second branch. The `/healthz` answer stays byte for byte the same, and the existing `test_healthz.py` suite proves it.
5. **HEAD comes free:** `do_HEAD` already calls `_health()`, so `HEAD /health` answers like `HEAD /healthz` (same headers, no body). The spec only names GET. HEAD is not removed, because removing it would make the two health routes behave differently. One test covers it.
6. **Docs:** the `serve.py` docstring lists every route and says "Every other path returns 404". Leaving `/health` out would make that statement false, so the docstring gets one short sentence. The README gets a short section next to `/healthz`, because the README documents every route this server has. No new docs tests.

## Changes

### `serve.py`
- Below the `/healthz` constants:
  ```python
  # Versioned health check (SCRUM-138): exact path and the body fixed by the story's spec.txt.
  VERSION_HEALTH_PATH = "/health"
  VERSION_HEALTH_BODY = b'{"status":"ok","version":"e2e-attachment-7Q"}'
  HEALTH_ROUTES = {HEALTH_PATH: HEALTH_BODY, VERSION_HEALTH_PATH: VERSION_HEALTH_BODY}
  ```
- In `_health()`: `body = HEALTH_ROUTES.get(urllib.parse.urlsplit(self.path).path)`, return False if `None`, otherwise send the same headers as now with `body` in place of `HEALTH_BODY`. Update its docstring to name both paths. `do_GET`, `do_HEAD` and `ROUTES` are unchanged.
- Module docstring: add `/health` (SCRUM-138) to the opening list of routes, plus one sentence giving the exact body (GET/HEAD, path matched exactly). Update the class docstring's list of routes. Keep the existing text that `test_healthz.py`'s docs test looks for.

### `tests/test_healthz.py`
- Remove `"/health"` from `LOOK_ALIKES`, with a comment: `# "/health" became a route in SCRUM-138`. Nothing else changes.

### `tests/test_health.py` (new)
- Reuse the server harness: `from test_healthz import HealthzTestCase`. Its sibling suites run as `python -m unittest discover -s tests`, which puts `tests/` on `sys.path`. If that import fails when the build runs, copy the small `start`/`request` harness instead. Subclass `HealthzTestCase` only, never `HealthzTest`, so the `/healthz` tests do not run twice.
- Tests:
  - `GET /health` → 200, `Content-Type: application/json`, and **body == `b'{"status":"ok","version":"e2e-attachment-7Q"}'`** exactly (the literal is written out in the test, not imported from `serve`).
  - `HEAD /health` → 200, same `Content-Type`/`Content-Length`, empty body.
  - `/health/`, `/HEALTH` → 404, so the match is exact.
  - `GET /healthz` still returns `b'{"status": "ok"}'`.

### `README.md`
- After the `## Health check (/healthz)` section, add `## Health check with version (/health)`: a `curl -i http://127.0.0.1:8000/health` example with the exact body, and one line saying `/healthz` is unchanged.

## Out of scope
- `/healthz` behaviour, the kv store, the guestbook, `pyproject.toml`, CI.

## Verification
```bash
cd /workspace/test-repo-for-halo-7ad879b52d
python3 -m unittest discover -s tests     # all suites, including the new and updated tests
python3 smoke_test.py
bash test_hello_world.sh
python3 serve.py 8765 & sleep 1
curl -s http://127.0.0.1:8765/health | od -c | tail -2   # exactly {"status":"ok","version":"e2e-attachment-7Q"}, no trailing newline
curl -sI http://127.0.0.1:8765/health                    # 200, application/json
curl -s http://127.0.0.1:8765/healthz                    # {"status": "ok"} (unchanged)
kill %1
```
