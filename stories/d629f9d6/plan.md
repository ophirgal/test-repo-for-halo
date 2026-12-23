# Plan: guestbook character counter (d629f9d6)

## Context
On `/guestbook` (rendered by `guestbook/page.py`, served by `serve.py`) a visitor only learns their message is too long when the server answers 400. The story adds a live counter "N / 200" under the field: it starts at "0 / 200", counts like the server (trimmed, code points), turns red and disables Send above 200, and is absent without JavaScript. Inline script and style only, no new dependency, no other page changed.

## Change (test-repo-for-halo)
- **`guestbook/page.py`**
  - Add a module constant `SCRIPT`: a small inline script, placed as `<script>…</script>` at the end of `<form>` (after the hint/error line). On run it creates `<p class="count" id="message-count">` and inserts it right after the `.row` div. Function `update()` sets its text to `` `${n} / 200` ``, toggles class `over` when `n > 200`, and sets `button.disabled = n > 200`. Called once on load and on the field's `input` event.
  - Count: `Array.from(value.replace(/\r\n/g, " ").replace(WS_EDGES, "")).length`, where `WS_EDGES` is an explicit regex of Python's `str.isspace()` characters at both ends (not JS `trim()`, which differs: it strips U+FEFF and keeps U+001C–U+001F, U+0085). 200 comes from `MAX_LEN`, interpolated when building `SCRIPT`.
  - Why this matches the server (checked in the code): `guestbook/message.py` `normalise()` turns `"\r\n"` into one space, then every other line break into one space, then calls `str.strip()` with no arguments; `check()` counts with `len()` (code points). The field is `<input type="text">`, not a textarea: browsers strip CR/LF from its value, so a message in the field never holds `\n`, and the `\r\n` replace is only a safeguard. Other line breaks (`\v`, `\f`, U+0085, U+2028…) map 1:1 to a space, so they don't change the count.
  - Add `SCRIPT_HASH = "sha256-" + base64(sha256(SCRIPT))`.
  - `STYLE`: add `.count { color: #595959; font-size: 0.875rem; margin: 0.25rem 0 0; }` and `.count.over { color: #b00020; }` (the page's existing grey and error red).
  - Update the module docstring ("The page carries no script" → one inline counter script, allowed by CSP hash).
- **`serve.py`**: today `GUESTBOOK_CSP` is `default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; …` with no `script-src`, so every script is blocked. Add only `script-src '<hash>'`, read as `guestbook.page.SCRIPT_HASH` (serve.py already does `import guestbook`, which loads `guestbook.page`; `guestbook/__init__.py` stays untouched). Nothing else in the header changes. Extend the guestbook docstring section by one line about the counter.

## Decisions
- **CSP hash, not nonce and not `'unsafe-inline'`:** the script is a fixed string, so one hash computed at import is enough and keeps the existing strict CSP.
- **Counter built by the script, not in the HTML:** that is what makes "no JavaScript → no counter" true without a `<noscript>` or hiding trick.
- **Placement:** `.row` holds the field and the Send button side by side (a flex row). The counter goes right after `.row`: under the field, left-aligned with it, above the hint/error line. Send is beside the field, not below it, so the counter is never under the button alone.
- **On the 400 error page** the kept value is counted on load, so a too-long message shows e.g. "230 / 200" in red with Send disabled.
- **Empty field:** Send stays enabled (story only disables above 200; the server's "empty" error remains).
- **No `aria-live`** on the counter: it would announce on every keystroke. The disabled button and the existing server error remain the accessible signals. The server check is unchanged and still the authority.
- `maxlength` stays banned (a message is never cut).

## Tests (`tests/test_guestbook.py`)
- Update tests that assumed no script:
  - `PageTest.test_order_of_elements`: drop `"<script"` from the banned list; assert exactly one `<script>` and that it is the `SCRIPT` constant.
  - `test_escaping`, `GuestbookHTTPTest.test_code_shown_as_text`: replace `assertNotIn("<script", page)` with "page with `SCRIPT` removed has no `<script`" (user text still escaped).
  - `test_get_and_head`: replace `assertNotIn("script-src", csp)` with `script-src '<SCRIPT_HASH>'` present, `default-src 'none'` kept, no `'unsafe-inline'` in `script-src`.
- New:
  - Hash matches: base64 sha256 of the script body extracted from the served page equals the hash in the CSP header.
  - No-JS: rendered HTML contains no `message-count` element and no "/ 200" text outside the script.
  - Whitespace parity: the set of characters in the script's whitespace class equals `{chr(c) for c in range(0x110000) if chr(c).isspace()}`.
  - Server parity: extract the whitespace class from `SCRIPT`, emulate the script's count in Python (`\r\n` → space, strip that class at both ends, `len`), and assert it equals the `length` from `guestbook.check()` on edge inputs: leading/trailing spaces, tabs, NBSP, U+3000, U+0085, U+001F, U+FEFF (kept by both), emoji and Hebrew, a multi-line message with `\n` and `\r\n`, and 200 vs 201 characters.
  - Script uses `MAX_LEN` (contains `200`, `Array.from`, `disabled`).
- Run: `python -m unittest tests.test_guestbook` and `python3 smoke_test.py` (only the guestbook file plus the smoke test; ask before running the full suite).

## Manual check
`python3 serve.py`, open `http://127.0.0.1:8000/guestbook` in a browser: "0 / 200" on load; typing updates it; `"  abc  "` shows 3; 201 × `x` or 201 emoji → red, Send disabled; back to 200 → normal; devtools console shows no CSP violation; with JavaScript disabled the page has no counter and posting works as before.

## Left out
- No JS test runner (node etc.): no new dependency; the JS logic is checked by the parity tests and the manual check.
- No change to server rules, `/`, `/jungle` or any other page.
- No README change and no change to `guestbook/__init__.py`: nothing the README says becomes false; the docstrings in `guestbook/page.py` and `serve.py` are updated.

## Departures from the story
- `serve.py` changes (one `script-src` hash in the CSP header). It is not a page, so "no other page changed" holds, but the story names only the page: its CSP blocks every script today, so the inline script cannot run without this.
