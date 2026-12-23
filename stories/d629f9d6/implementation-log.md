## Summary

- **test-repo-for-halo**: `/guestbook` now shows a live "N / 200" counter under the message field (`guestbook/page.py`). It counts like the server (line breaks to one space, trimmed with Python's `str.isspace()` set, Unicode code points), starts at "0 / 200", turns red and disables Send above 200, and is built by the script, so without JavaScript there is no counter and the page works as before.
- One inline `<script>` and two style rules in the existing page; no new dependency; no other page changed.
- `serve.py`: the guestbook CSP gains only `script-src '<sha256 hash of the script>'` (it blocked every script before). Planned departure from the story's "page only" wording, as the plan says.
- Tests (`tests/test_guestbook.py`): tests that banned `<script` now allow exactly the counter script; new tests for CSP hash = served script, whitespace class = Python `isspace()`, count parity with `guestbook.check()` on edge inputs, and no counter without JS.
- Review finding F-8836062f fixed: the counter trims the ends with two index loops instead of the anchored regex `[ws]+$`, which was quadratic on a long whitespace run inside the text.
- Verified: guestbook unit tests (51, OK), `smoke_test.py` (87 checks OK), and headless Chrome against `serve.py`. Not verified: browsers other than Chrome.

## Log

### Build (turn 1)
- Followed the plan as written; no departures beyond the planned `serve.py` CSP change.
- `guestbook/page.py`: `WS_CLASS` (Python whitespace as a JS regex class), `SCRIPT` (template with `@WS@`/`@MAX@` placeholders filled from `WS_CLASS` and `MAX_LEN`), `SCRIPT_HASH`; `.count` / `.count.over` styles; script placed at the end of `<form>`; docstring updated.
- `serve.py`: `GUESTBOOK_CSP` reads `guestbook.page.SCRIPT_HASH`; docstring line about the counter.
- Ran `python -m unittest tests.test_guestbook` → 50 tests OK; `python3 smoke_test.py` → 87 checks OK. Full suite not run (ask first).
- Browser check (headless Chrome driven over DevTools from a throwaway script outside the repo, server on a temp guestbook file): load "0 / 200"; "  abc  " → 3; 200 × x → 200, normal; 201 emoji and 201 × x → red, Send disabled; back to 200 → normal, enabled; 400 page with a 230-char kept value → "230 / 200" red, Send disabled; JavaScript disabled → no counter, Send enabled. No CSP violation in the console (only the expected 400 response log). Screenshots saved on the story.

### Fix round 1 (finding F-8836062f)
- Finding was right: `/^[ws]+|[ws]+$/g` backtracks quadratically on a long inner whitespace run. `SCRIPT` now tests one character at a time against `/[ws]/` from each end (linear); every Python whitespace character is in the BMP, so one UTF-16 unit per test is enough (asserted in a test).
- Tests: the parity helper now reads the script's class and emulates with `str.strip(chars)`; new `test_trim_is_linear_not_anchored_regex`; parity cases include `"a" + 1000 spaces + "b"`.
- Ran `python -m unittest tests.test_guestbook` → 51 OK; `python3 smoke_test.py` → 87 OK.
- Headless Chrome: "0 / 200" on load; "  abc  " → 3; U+FEFF kept (4); U+3000/U+0085 trimmed (3); 200 × x normal; 201 emoji red + Send disabled; `"a"` + 100,000 spaces + `"b"` → "100002 / 200" in 0 ms; 100,000 spaces → "0 / 200" in 3 ms; no console errors.
