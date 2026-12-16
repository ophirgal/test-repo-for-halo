# Plan — story 84f4a0ae: a dog drawing page

## Context
The story is only a title: "משהו עם ציור של כלב" ("something with a drawing of a dog"). The developer settled the scope in chat:
- a **new page at `/dog`**
- the drawing is a **simple inline SVG**
- the page has **just the drawing and a short title**: nothing else.

The work follows the existing `/jungle` page: a static, self-contained HTML file in `docs/` that `serve.py` serves from its fixed route table.

**Page language:** the title is English ("Dog", `lang="en"`). The story title is Hebrew, but every page the server already has is English (`docs/index.html` and `docs/jungle.html` both use `lang="en"` and English headings), so this one matches them.

## Changes (repo `test-repo-for-halo`)

1. **`docs/dog.html`** (new)
   - `<!DOCTYPE html>`, `<html lang="en">`, `<meta charset="utf-8">`, the viewport meta tag, `<title>Dog</title>`.
   - One `<h1>Dog</h1>` and one inline `<svg>` with a `viewBox`. Draw a simple cartoon dog from basic shapes: body, head, ears, eyes, nose, legs and tail.
   - Give the `<svg>` `role="img"` and `aria-label="A drawing of a dog"`, so a screen reader announces the drawing. It costs one line.
   - Self-contained, like `docs/jungle.html`: no `<script>`, `<link>`, `<img>`, external URL or `<a>`, and no extra layout work. Leave out `xmlns`: inline SVG in HTML doesn't need it, and the jungle page's banned-token list (`JUNGLE_FORBIDDEN`, `smoke_test.py:48`) also includes it.

2. **`serve.py`**
   - Add `DOG = Path(__file__).resolve().parent / "docs" / "dog.html"` next to `JUNGLE` (line 84) and set `ROUTES = {"/": INDEX, "/jungle": JUNGLE, "/dog": DOG}` (line 87).
   - Update the module docstring ("two fixed pages" → three; add `/dog` and its 404 look-alikes) and the `RootOnlyHandler` docstring (line 132).
   - No other code change: `do_GET` and `do_HEAD` (lines 313 and 328) both serve whatever `_route()` returns. `_route()` (line 142) is `ROUTES.get(urlsplit(self.path).path)`, an exact match with the query string ignored.

3. **Update the existing route-table assertions.** These four currently assert `serve.ROUTES == {"/": serve.INDEX, "/jungle": serve.JUNGLE}` and must now include `"/dog": serve.DOG`:
   - `smoke_test.py:128-133` (rename the check "only two fixed routes" to "only three fixed routes")
   - `tests/test_http.py:352`, `tests/test_guestbook.py:501`, `tests/test_healthz.py:155`

4. **New smoke check for `/dog`:** add a small `run_dog_checks(base, checks)` to `smoke_test.py` and call it from `run_checks` next to `run_jungle_checks` (line 377). It reuses the helpers `run_jungle_checks` uses (`get_bytes`, `checks.check`) and checks only:
   - `GET /dog`: 200, `Content-Type: text/html; charset=utf-8`, body byte-identical to `serve.DOG.read_bytes()`
   - the title is "Dog", there is exactly one `<h1>` reading "Dog", and there is one `<svg>`.

5. **`README.md`:** change only the 503 row (line 109), "`/` and `/jungle` still work", to also name `/dog`, so that sentence stays true. No new README section.

## Out of scope
- No link to `/dog` from `/` or `/jungle`, no animation, no image files, and no changes to `docs/index.html` or `docs/jungle.html`.
- No new unittest: the smoke check covers the page.

## Verification
- `python3 smoke_test.py`: the new dog check and the updated route check pass.
- `python -m unittest tests.test_http tests.test_guestbook tests.test_healthz`: only the three test files this story edits.
- `python -m linkcheck docs/`: the repo's own offline link checker (README "Link checker"). It should stay clean with the new page.
- Manual: run `python3 serve.py`, open `http://127.0.0.1:8000/dog` and see the dog under the "Dog" heading.
