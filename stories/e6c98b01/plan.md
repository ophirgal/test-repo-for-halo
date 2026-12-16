# Plan: a dog drawing page (story e6c98b01)

## Context
The story is only a title: "משהו עם ציור של כלב" ("something with a dog drawing"). It has no description or acceptance criteria.
The repo already has small static pages under `docs/`: `docs/index.html` (Hello World) and `docs/jungle.html` (HALO-93). `jungle.html` is built from inline SVG with inline CSS and makes no external requests. `docs/.nojekyll` is present.
**Interpretation (departs from the story, which does not say where or how):** add one new static page, `docs/dog.html`, that shows an original dog drawing. The developer confirms this before approving. If they choose another form, such as a drawing on the existing page, a terminal ASCII drawing or a `serve.py` route, the plan is rewritten.

## Approach
1. **Add `docs/dog.html`**: one self-contained file that follows the conventions of `docs/jungle.html`:
   - `<!DOCTYPE html>`, `lang="en"`, `meta charset` and `viewport`, a `<title>`, and inline `<style>` only. No scripts, fonts, images or other requests.
   - One inline `<svg viewBox="0 0 400 400" role="img" aria-labelledby="dog-title">` with `<title id="dog-title">A dog</title>`. The dog is an original, simple cartoon built from basic shapes: body, head, two floppy ears, eyes, nose, mouth, four legs, tail and a collar. It uses a warm palette (tan `#C8955C`, brown `#6B4423`, collar red `#C0392B`) on a light background.
   - The page has no visible text besides the drawing.
   - Layout: the SVG is centred with flexbox at width `min(80vw, 480px)`, so it scales on phones and desktops with no horizontal scroll.

Nothing else changes: not `docs/index.html`, `README.md`, `serve.py` or the tests. The page is reached by its URL.

## Files
- `docs/dog.html` (new)

## Verification
- Parse check: `python3 -c "import html.parser; html.parser.HTMLParser().feed(open('docs/dog.html').read())"` runs clean.
- `grep -E 'src=|href=|<script|@import|url\(' docs/dog.html` finds nothing, so the page makes no requests.
- Run `python3 -m http.server -d docs` and open `/dog.html` at desktop width and at about 375px. The dog is visible, centred and recognisable, with no horizontal scroll.
- The full test suite is not run, because no Python changed.
