# Plan: Toy React app — add a footer

## Context
The story asks for a small footer under the cards in `toy-react-app` that says
"Built for Halo preview testing". It exists to test the Preview and Terminal tabs.
Only `toy-react-app/src` may change.

What the code has today (checked in the checkout):
- `src/App.jsx` renders one `<main className="app">` holding an `<h1>`, a `.sub`
  paragraph, and two `<section className="card">` blocks (Counter, then To-do).
- `src/styles.css` sets `.app { max-width: 480px; margin: 48px auto; … }` and
  `.sub { … color: #666; }`. Each rule sits on a single line.
- `package.json` has no test runner and no test script. Its only scripts are
  `dev`, `build` and `preview`.
- `.factory/start.sh`, the Preview tab's start script, runs `npm run dev`, which
  is `vite --host 0.0.0.0 --port 5173`.

## The change — `ophirgal/test-repo-for-halo`

- `toy-react-app/src/App.jsx`: right after the closing tag of the To-do
  `<section className="card">`, and still inside `<main className="app">`, add
  `<footer className="footer">Built for Halo preview testing</footer>`.
- `toy-react-app/src/styles.css`: add one rule on a single line, like the rest of the file:
  `.footer { margin: 24px 0 0; text-align: center; font-size: 0.85em; color: #666; }`.

## Decisions
- The footer is a `<footer>` element inside `<main>`. It renders under the cards,
  in the same centred 480px column.
- The colour is `#666`, the same muted grey `.sub` uses, so it matches the page.
- The text is exactly `Built for Halo preview testing`, with no trailing period.
- There is no `data-testid`. The story does not ask for one and no test would use it.

## Tests
No test is added. The app has no test runner, and adding one would mean changing
`package.json`, which is outside `src`. The build checks the change instead:
- Automated: `cd toy-react-app && npm ci && npm run build`. The build must succeed.
- Manual: run `npm run dev` (port 5173, as `.factory/start.sh` does), or use the
  Preview tab. The footer text must show under the To-do card. The app renders
  in the browser, so `curl` on the page cannot show the footer.

## Left out
- Test setup, and any change outside `toy-react-app/src`: `index.html`,
  `package.json` and `.factory/start.sh` stay as they are.
