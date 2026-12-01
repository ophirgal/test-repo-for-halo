# SCRUM-137 — Implementation plan: service status answer (`/status`)

## Context

SCRUM-137 (epic SCRUM-136, PRD page 51412993, R1–R4, R7–R9, RK1–RK3) asks for one URL that returns the build version, the uptime and request counters as JSON, so an operator does not have to read logs to know the service is up and which version runs. It also asks for the URL to be documented in the README. The change lands in `ophirgal/test-repo-for-halo` on `halo/feat/scrum-137-20261201-115258`, cut from `main` (`f8773878f581`).

### The story and the repository do not match (read first)

The PRD and the story were written for a product called **play1**, which has a `play1 --version` command, a JSON Guestbook API at `POST|GET /api/guestbook/entries` and a README section "Guestbook API". **None of these exist in this repository**, and none exist on any branch of it. A `git grep` for `play1`, `api/guestbook` and `Guestbook API` over every `origin/*` branch finds only an unrelated mention in `stories/HALO-147/spec.md`. What this repository has:

- `serve.py`: one stdlib `ThreadingHTTPServer` serving `/`, `/jungle`, `/healthz` (SCRUM-122), the HTML guestbook `GET|HEAD|POST /guestbook` (SCRUM-126) and `/kv/`. It has no authentication.
- `pyproject.toml`: one installable distribution, `ledger` 0.1.0 (`src/ledger`). `serve.py` and `guestbook/` are not part of it. Nothing in the repository prints a version.
- README: sections `## Health check (/healthz)`, `## Guestbook (/guestbook)` and `## Key-value store (/kv/)`. There is no "Guestbook API" section.

The plan applies the story to this repository with the smallest additive mapping, which is easy to undo (one new route, one counter hook, docs and tests). Each mapping is written down below so the reviewer can see it. **The person must confirm that this repository is the intended target**, because AC 2 and AC 9 name things that do not exist here (see "Decision for a person").

## Research findings (checkout at `f8773878f581`)

- `serve.py:136-160`: `RootOnlyHandler` and `_health()`. These show the pattern for a fixed JSON route: an exact match on `urlsplit(self.path).path` (the query string is ignored), `GET`/`HEAD`, `Content-Type: application/json` and `Content-Length`. The new route copies this pattern.
- `serve.py:283-310`: `do_GET`/`do_HEAD` dispatch in this order: `/kv/`, then `_health() or _guestbook()`, then `ROUTES`, then 404. `do_POST` and `_kv_only` answer 501 off their own routes.
- All answers go through `BaseHTTPRequestHandler.send_response`, including `send_error`, which calls `send_response`. That is the one place to count outcomes without touching any route's output.
- `serve.py:318-363`: `KVHTTPServer.__init__` holds the shared per-process state and its locks. Uptime start and counters belong there, so they live only in memory and start from zero on every start (AC 3, AC 4).
- The handler uses the stdlib default `protocol_version` "HTTP/1.0", so each connection carries one request. The plan still resets the per-request flag in `handle_one_request`, so it stays correct under keep-alive.
- Contracts that must not move: `serve.ROUTES == {"/": INDEX, "/jungle": JUNGLE}` (`tests/test_healthz.py:153`, `tests/test_http.py:351`, `smoke_test.py`). The byte-identical stock 501s (`tests/test_http.py:310-349`). The docstring needles (`tests/test_healthz.py:159-165`, `tests/test_http.py:421-424`, `tests/test_guestbook.py:521-522`, `smoke_test.py:246-248`: no "root-only" or "exactly one document"). The README needles (`tests/test_healthz.py:167-172`, `tests/test_http.py:428-435`, `tests/test_guestbook.py:513-518`).
- Test style: `unittest`, one module per feature. `tests/test_healthz.py:18-56` is the template (`QuietHandler`, `make_server("127.0.0.1", 0, …)` on a thread, `http.client`, `mock.patch.dict(os.environ, …)`).
- Gate (README "Tests"): `python3 -m unittest discover -s tests` and then `python3 smoke_test.py`. Baseline today: 200 tests, 2 errors. Both errors are pre-existing: `test_ledger_parse` and `test_ledger_report` fail to import `ledger` unless `src` is on the path. They are unrelated to this story and are left as they are, and the build reports them. Running with `PYTHONPATH=src` gives the clean baseline.
- The repository has no CI, no `.factory/`, no `AGENTS.md` and no `CLAUDE.md`.

## Locked decisions and assumptions

**D1. Route.** `GET /status` and `HEAD /status` (HEAD sends the same headers and no body). The path is matched exactly and a query string is ignored. `/status/`, `/STATUS` and `/statusx` answer 404. `POST`, `PUT` and `DELETE /status` answer the stock 501 as today. *Why:* the server's existing routes are plain top-level paths (`/healthz`, `/guestbook`), and there is no `/api/` prefix here to follow. `/healthz` stays unchanged (fixed `{"status": "ok"}`). It is not extended, because its answer is a fixed contract with tests.

**D2. Body** (compact JSON, `ensure_ascii=False`, key order fixed as shown):
```json
{"version":"0+unknown","uptime_seconds":12.345,"requests":{"total":7,"success":5,"client_error":2,"server_error":0}}
```
Headers: `200`, `Content-Type: application/json`, `Content-Length`, `Cache-Control: no-store`. The figures change on every call, so caching would mislead. The body holds only these fields: no message text, no paths, no client addresses and no environment (AC 8, RK1).

**D3. Version (AC 2).** The value is `importlib.metadata.version(SERVICE_DIST)`, where the module constant is `SERVICE_DIST = "play1"`. That is the distribution AC 2 names, and the PRD says play1 shows `"0+unknown"` when it is not installed. On `PackageNotFoundError` (or any `Exception` from metadata), the value is `"0+unknown"` and the answer is still 200. The version is read **once, at server construction**.
- *Why not `ledger`:* an earlier draft read `ledger`, but `ledger` is not the service. `serve.py` and `guestbook/` are not in it, so its `0.1.0` would misreport which version runs.
- *Consequence, stated plainly:* this repository has no installable play1 distribution and no `play1 --version` (re-verified: `git grep` over every `origin/*` branch). So in this repository `/status` always reports `"0+unknown"`. That is AC 2's own "not installed" case. It reports a version only where a `play1` distribution is installed, and then it reports exactly that distribution's metadata version.
- Inventing a version scheme for `serve.py` (a `--version` flag, git describe, a `__version__`) is out of scope and is not done. See "Decision for a person".

**D4. Uptime.** The server records `time.monotonic()` in `KVHTTPServer.__init__`. `uptime_seconds = round(time.monotonic() - start, 3)`, a float in seconds, so repeated calls within one second still grow (AC 3). Monotonic time is used so a wall-clock change cannot make it go backwards. Each new process or server starts at 0 (AC 4). Nothing is persisted.

**D5. What is counted.** Every request the server answers on any route counts once: `/`, `/jungle`, `/healthz`, `/guestbook`, `/kv/`, `/status`, the 404s, the 501s and malformed requests answered by `send_error`. *Why:* the server is one process, and here "the Guestbook service" is that process. The PRD's assumption is that the counter "shows everything the service received". A connection that sends no request line, or times out before sending one, gets no answer and is not counted.

**D6. Outcome is decided by the status code sent:**

| Status code | Counter |
|---|---|
| `100–399` | `success` (this includes the guestbook's `303` after a saved message) |
| `400–499`, and `501` | `client_error` |
| every other `5xx` (`500`, `503`) | `server_error` |

- `501` counts as `client_error` because this server sends it only for a method it does not support (`serve.py:338,348`). That is a fault in the request, not a failure of the service. `POST /status`, `PUT /healthz` and `DELETE /` therefore never raise `server_error`.
- `total` = the sum of the three counters.
- AC 5 is shown on Guestbook requests:
  - A saved post (`303`) adds 1 to `total` and to `success`.
  - A refused post adds 1 to `total` and to `client_error`. The refusals are: empty or too long → `400`; bad `Content-Length` or bad UTF-8 → `400`; `413`; and a JSON body sent to `/guestbook` → `415`. The guestbook here accepts a form, not JSON, so the JSON body sent to it is the closest Guestbook analogue of the story's "invalid JSON" example.

**D7. Counting mechanism.**
- A small `RequestStats` class in `serve.py` holds a `threading.Lock`, the start time, the version and the three counters. It has:
  - `record(code)`, which increments the counters and returns a snapshot dict;
  - `snapshot()`.
- It is created in `KVHTTPServer.__init__` as `self.stats`.
- `RootOnlyHandler.handle_one_request` sets `self._counted = False` and then calls `super()`.
- `RootOnlyHandler.send_response(code, message=None)`: if `not self._counted`, it calls `self.server.stats.record(code)` and sets `self._counted = True`, then calls `super().send_response(code, message)`. This counts at most once per request. It does not change a byte of any answer, because `send_response` output is identical and no header is added.
- **`/status` counts itself (AC 6) and includes itself:** `_status()` calls `snap = stats.record(200)`, sets `self._counted = True` and only then calls `send_response(200)`. So the first call after start shows `total: 1, success: 1`, and every call shows the counts including that call. This is atomic under the lock.
- `getattr(self, "_counted", False)` is used defensively, so a handler path that bypasses `handle_one_request` still works.

**D8. Access (AC 7).** There is no authentication, the same as every other route. The default bind stays `127.0.0.1`. The README warns that `HOST=0.0.0.0` exposes the version and counters to the network (RK1).

**D9. No change to existing answers (AC 9 mapping, R8, RK3).** The "existing Guestbook routes" here are `GET|HEAD|POST /guestbook` (there is no `/api/guestbook/entries`). Their status codes, headers and bodies stay byte-identical. The existing guestbook, healthz, http and smoke suites must pass unchanged. A new test also compares header sets for `/guestbook`, `/healthz` and `/` before and after counting. `ROUTES` is not changed.

**D10. No new dependency (AC 11).** The change uses only the stdlib (`importlib.metadata`, `time`, `threading`, `json`). `pyproject.toml` `dependencies = []` stays empty.

**D11. README placement (AC 10).** The story asks for the status endpoint to be documented in the Guestbook section. There is no "Guestbook API" heading here; the Guestbook documentation is `## Guestbook (\`/guestbook\`)` (README line 40). The endpoint is therefore documented **inside that section**, as a subsection `### Service status (\`/status\`)`. It goes at the end of the section, after its warning and before `## Key-value store`, so an operator reading the Guestbook documentation finds it there. No existing README text is changed.

**Out of scope (from the story and the PRD):** an HTML or auto-refresh page, a healthy/unhealthy verdict or thresholds, persisting counters, auth, system metrics, a qa script, and changes to `/healthz`. `stories/SCRUM-137/summary.md` is not written in this session, which is plan-mode only. The platform writes `plan.md` from this plan.

## Steps (one work item)

1. **`serve.py`**
   - Add `import importlib.metadata`, `import time`, and `STATUS_PATH = "/status"` and `SERVICE_DIST = "play1"`.
   - Add `_build_version()`, which returns the installed version or `"0+unknown"`.
   - Add `RequestStats` (D7).
   - In `KVHTTPServer.__init__`, add `self.stats = RequestStats(_build_version())`.
   - In `RootOnlyHandler`, add `handle_one_request` and `send_response` overrides (D7) and `_status()`, modelled on `_health()`.
   - Wire `self._health() or self._status() or self._guestbook()` in `do_GET` and `do_HEAD`.
   - Update the module docstring:
     - "Three more routes" becomes four, with a `Service status (SCRUM-137)` paragraph: the path, the fields, the counting rule, the reset on restart and no auth.
     - Update the class docstring to mention `/status`.
     - Keep every existing needle. Do not add "root-only" or "exactly one document".
2. **`tests/test_status.py`** (new, `unittest`, harness copied from `tests/test_healthz.py:18-56`, with `KV_PATH`/`GUESTBOOK_PATH` pointing at a temp dir). One test per criterion:
   - shape: 200, `application/json`, `Cache-Control: no-store`, exact key set, ints for counters, number for uptime; HEAD gives the same headers and an empty body; a query string is ignored; the look-alikes answer 404; `POST /status` gives the stock 501 (AC 1);
   - version (AC 2):
     - with `importlib.metadata.version` patched to raise `PackageNotFoundError`, the value is `"0+unknown"` and the status is 200;
     - patched to return `"9.9.9"`, the value is `9.9.9`, and the patch was called with `"play1"`;
     - live: in this checkout the value is `"0+unknown"`;
   - uptime: below 5 s just after start, and strictly larger after `time.sleep(0.05)` on a second call (AC 3);
   - restart: after traffic on server A, a new server B shows `total == 1` and a smaller uptime (AC 4);
   - counting, as deltas between two `/status` calls:
     - a saved guestbook post adds +1 to `success`;
     - an empty guestbook post (`400`) adds +1 to `client_error`;
     - a JSON body posted to `/guestbook` (`415`) adds +1 to `client_error`;
     - `POST /status` and `PUT /healthz` (stock `501`) each add +1 to `client_error`, and `server_error` stays unchanged (D6);
     - a guestbook file in a missing directory (POST gives 500) adds +1 to `server_error`;
     - `total` equals the sum of the three, and each `/status` call adds itself (AC 5, AC 6);
   - the request carries no auth header and gets 200 (AC 7);
   - privacy: after posting a unique message, the status body does not contain it and holds only the D2 keys (AC 8);
   - unchanged answers: `/guestbook` GET and POST, and `/healthz`, give the same status, the same header names and the same body as their existing expectations; `serve.ROUTES` is unchanged (AC 9);
   - concurrency: 20 threaded requests give exactly +20 on `total` (lock);
   - docs: the README needle `### Service status (\`/status\`)` sits between `## Guestbook (\`/guestbook\`)` and `## Key-value store`; other README needles: `curl -i http://127.0.0.1:8000/status`, `uptime_seconds`, `client_error`, `server_error`, `0+unknown`, `restart`; docstring needle `/status` (AC 10);
   - `pyproject.toml` `dependencies = []` (AC 11).
3. **`README.md`**: add the subsection inside the Guestbook section (D11). The table states that `version` reports the installed `play1` distribution, otherwise `0+unknown`, and that `501` counts as a request error. The subsection contains:
   - a `curl -i http://127.0.0.1:8000/status` example and a sample answer;
   - a table that explains every field: `version`, `uptime_seconds`, `requests.total`, `success`, `client_error` and `server_error`, with the D6 code ranges and the note that `/status` counts itself;
   - the sentence: "Uptime and the counters are counted from the last start of the server and reset to zero when it restarts; nothing is saved between runs.";
   - a note that it is not a healthy/unhealthy verdict and that `/healthz` stays the fixed probe;
   - the no-authentication warning for `HOST=0.0.0.0`.
4. **`smoke_test.py`**: add one check that `GET /status` answers 200 with a `requests.total` of at least 1. The existing checks stay as they are.

## Verification

- `PYTHONPATH=src python3 -m unittest discover -s tests`: everything passes, including the new `tests/test_status.py`. Also run the gate without `PYTHONPATH` and report that the only failures are the two pre-existing ledger import errors.
- `python3 smoke_test.py` exits 0.
- Manual run:
  1. Start `python3 serve.py 8765`.
  2. `curl -s localhost:8765/status` shows `"version":"0+unknown"` and `total` 1.
  3. Post to `/guestbook` with `curl -d message=hi`, then call `/status` again: `success` has grown by 2 (the post and this status call).
  4. Send `curl -X DELETE localhost:8765/`, then call `/status`: `client_error` has grown by 1 and `server_error` has not.
  5. Restart the server: the counters are back to 1 and the uptime is near 0.
- `git diff --stat` touches only `serve.py`, `README.md`, `smoke_test.py` and `tests/test_status.py`, with no change to `pyproject.toml` dependencies.

## Decision for a person (resolve before the build)

The story's AC 2 (`play1 --version`), its AC 9 (`POST|GET /api/guestbook/entries`) and the README "Guestbook API" section all refer to play1. play1 is not in this repository. This was re-verified with `git grep` for `play1`, `api/guestbook` and `Guestbook API` over every `origin/*` branch; the only hit is an unrelated line in `stories/HALO-147/spec.md`.

- **If play1 lives in another repository,** this story targets the wrong repository. Building here would merge green while the JSON Guestbook API still has no `/status`. The story should be re-pointed to that repository before the build.
- **If this repository is the intended target,** the build follows D3, D6, D9 and D11. In that case:
  - the version is always `"0+unknown"`, because there is no play1 distribution;
  - AC 9 is checked on `GET|POST /guestbook`;
  - AC 5's invalid-body case is checked on a JSON body posted to `/guestbook`.
  
  The person should also decide whether `serve.py` needs a version scheme of its own. That is a new requirement for a later story.
