# Plan: a "שלום כלב!!" page with a dog drawing (story d28d5ec0)

## Context
The story ("משהו עם ציור של כלב") asked us to settle the details with the developer first. They decided:
- **Where:** a new page in `docs/`.
- **Text:** the heading `שלום כלב!!`.
- **Drawing:** a cute, colourful cartoon dog with no animation.
- **Background and mood:** the same as the jungle page (`docs/jungle.html`).

The result is one self-contained static page, in the same style as the existing jungle page.

## Approach

### 1. New file `docs/dog.html`
- Start from `docs/jungle.html` and reuse what it already has:
  - its structure: `<!DOCTYPE html>`, the viewport meta and one inline `<style>`, with no external requests;
  - its dark-green radial-gradient background (`#155239` → `#0F3D2E`);
  - its `.deco` corner leaves, vines and bottom bushes (the same inline SVG decorations, `aria-hidden="true"`);
  - its palette: `#1B5E3A`, `#3E8E41`, `#6DBE45`, `#F2C230`, `#E8772E`;
  - the same desktop and mobile breakpoint at `40em`, with sizes in `vw`.
- Hebrew page settings: `<html lang="he" dir="rtl">` and `<title>שלום כלב!!</title>`.
- Inside `<main class="stage">`, two things stacked and centred:
  1. `<h1>שלום כלב!!</h1>` in the jungle heading style (yellow `#F2C230`, weight 800, `vw` font size; smaller on mobile, wrapping allowed).
  2. One inline `<svg>` of the dog, `role="img"` with `<title>ציור של כלב</title>`:
     - a cartoon dog built from simple shapes: round head, floppy ears, eyes with highlights, nose, smile with tongue, body, paws, tail and a collar;
     - warm browns and cream, a red tongue and a yellow or orange collar, so the dog stands out on the green;
     - sized in `vw` so it scales, and kept clear of the corner leaves and bushes.
- **Static only:** no `animation`, `transition`, `@keyframes` or `<script>`.

### 2. No changes to existing files
- `docs/index.html` and `docs/jungle.html` stay untouched. The index does not link to the jungle page either (checked: `docs/index.html` has only an `<h1>` and no links), so we follow that.
- `serve.py` stays unchanged. `tests/test_http.py:352` and `tests/test_guestbook.py:501` pin `serve.ROUTES` to exactly `/` and `/jungle` (checked: `assertEqual(serve.ROUTES, {"/": serve.INDEX, "/jungle": serve.JUNGLE})`). Adding `/dog` would mean changing those tests, which this story does not ask for. The page is reached as a static file in `docs/` (GitHub Pages, since `docs/.nojekyll` exists, or by opening the file directly).

## Files
- `docs/dog.html` (new). It is the only change; no test file is added, because the developer did not ask for one and the page has no logic to test.

## Verification
- Check that the page makes no external requests: no `src=`, `<link`, `@import` or `url(`, and no `href` to another site. The SVG `xmlns` attribute is fine.
- Check that it has no `<script`, `@keyframes`, `animation` or `transition`.
- Open `docs/dog.html` in a browser at about 1440px and 375px wide. Check that:
  - the heading reads `שלום כלב!!`;
  - the dog is visible, colourful and does not move;
  - the jungle decorations do not cover the heading or the dog.
