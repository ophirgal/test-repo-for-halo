# Plan: Jimi Hendrix page at `/hendrix` (story f79fd038)

## Context

The story ("please ask me three questions about jimi hendrix") was answered in chat. The developer then asked for page-design questions and picked:

1. **Where:** a new static page at `/hendrix`.
2. **Content:** a bio and a timeline of key moments.
3. **Style:** psychedelic 60s, but readable.

**Departs from the story:** building the page is new scope that the developer added in chat. The story title only asks for questions.

## Approach

Copy the existing `/jungle` page (HALO-93).

- `serve.py` maps exact paths to fixed files in `ROUTES = {"/": INDEX, "/jungle": JUNGLE}`. `JUNGLE` is `docs/jungle.html`.
- `docs/jungle.html` is one self-contained file with inline `<style>` and no script, links, external fonts or images.
- Exact matching already comes from `ROUTES.get(path)`, so `/hendrix/` and similar paths return 404 with no extra code.

### 1. `docs/hendrix.html` (new)
- **Self-contained:** inline `<style>`, with no `<script>`, external links, fonts or images.
- **Head:** `<html lang="en">`, the viewport meta tag and `<title>Jimi Hendrix</title>`.
- **Structure:** one `<h1>Jimi Hendrix</h1>` and two sections.
  - `<h2>Biography</h2>`: about 2 short paragraphs. Born in Seattle in 1942, served in the US Army, played the R&B circuit, moved to London in 1966, formed The Jimi Hendrix Experience, died in London in 1970.
  - `<h2>Key moments</h2>`: an ordered timeline list.
    - 1966: the Experience is formed.
    - 1967: *Are You Experienced*, then Monterey Pop, where he set his guitar on fire.
    - 1967: *Axis: Bold as Love*.
    - 1968: *Electric Ladyland*.
    - 1969: Woodstock, "The Star-Spangled Banner" (August 18).
    - 1970: the Band of Gypsys live album, the Isle of Wight festival, and his death on September 18.
  - Only well-established facts; nothing contested.
- **Style:**
  - Dark purple background (e.g. `#1E0B2E`) with a subtle radial gradient behind the header.
  - Orange, magenta and yellow accents on the heading, borders and timeline dots.
  - Body text in off-white system font, at least 1rem, about 65ch wide, with WCAG AA contrast (at least 4.5:1).
  - The heading gets its 60s feel from a heavy weight and wide letter-spacing (no web font).
  - No animation.
- **Responsive:** no fixed width over 375px.

### 2. `serve.py`
- Add `HENDRIX = Path(__file__).resolve().parent / "docs" / "hendrix.html"`.
- Change the table to `ROUTES = {"/": INDEX, "/jungle": JUNGLE, "/hendrix": HENDRIX}`.
- Update the two docstrings that list the routes. Today the module docstring says "Serves two fixed pages: … `/` and … `/jungle`" and the `RootOnlyHandler` docstring says "Answer `/` and `/jungle`…". Both would be wrong without the new route.

### 3. Tests (kept small)
- **`tests/test_http.py`:**
  - Update `test_routes_table_unchanged` to the 3-entry table, which it must have to keep passing.
  - Add one short test:
    - `GET /hendrix` returns 200 with the exact bytes of `docs/hendrix.html`.
    - `/hendrix/` returns 404.
  - This is the same coverage `/jungle` has in this file.
- **`smoke_test.py`:**
  - Update the existing `serve.ROUTES` assertion, which it must have to keep passing.
  - Add a short `run_hendrix_checks` that reuses `get_bytes`/`checks.check` and checks:
    - the route returns 200 with the file's bytes,
    - `lang="en"`, the viewport tag and the title,
    - no `<script>` or `http(s)://`,
    - no width over 375px.
  - Every page in this repo has smoke checks. The detailed palette and decoration checks of `run_jungle_checks` are not copied.

### 4. `README.md`
- No new section: `/jungle` has none either.
- In the `/kv/` 503 row, change "`/` and `/jungle` still work" to include `/hendrix`, so the row stays complete.

## Verification
- **Tests:** `python -m unittest tests.test_http` and `python3 smoke_test.py` both pass. These are targeted runs, not the full suite.
- **Manual:** run `python3 serve.py` and open `http://127.0.0.1:8000/hendrix` at desktop and mobile widths. Check that it's readable and that `/` and `/jungle` are unchanged.
