# OKB-18 — Implementation plan: text file from the "Test Conf Atts" attachment

## Context

OKB-18 ("Test Confluence Attachment Fetch") asks for "a simple text file with the same text content as the file attached to confluence doc called Test Conf Atts". The change goes into `ophirgal/test-repo-for-halo` on the work branch `halo/feat/okb-18-20261207-124054`, which was cut from `main`.

## Research findings

**Confluence (Cloud, `https://roeeoz.atlassian.net/wiki`; read during planning):**

- A title search (CQL `title="Test Conf Atts"`) returned exactly one result: page id `53968897`, in space `~7120203d159d35cea2466da4dd5aece0000934` under parent `6651906`.
- The page body holds one embedded image and an empty paragraph, and nothing else. The image is `<ri:attachment ri:filename="Screenshot 2026-12-06 at 13.04.39.png">`, displayed at 110×23.
- The attachment list for the page has one entry: `att54001665`, `Screenshot 2026-12-06 at 13.04.39.png`, `image/png`, 2847 bytes. It contains no text file.
- I downloaded and viewed the image. It shows a single line of dark text on a plain background: **`Mobile App Dev`**. The capitals are M, A and D, with single spaces between the words. There is no second line and no other text.

**Departure from the story (developer to confirm at approval):** the story assumes the attachment is a text file, but the only attachment is a **PNG screenshot**. The plan reads "the same text content" as the text shown in the image, transcribed by hand during planning. The file's bytes therefore come from reading the image, not from fetching a text file.

**Repository:**

- There is no `CLAUDE.md`, `AGENTS.md` or `.factory/`.
- `hello_world.txt` is the precedent for a root-level text file: it holds `Hello World` with no trailing newline.
- No test or doc lists the root files, so adding a file breaks nothing.
- The gate the README documents is `python -m unittest discover -s tests`, then `python3 smoke_test.py`.

## Change

1. Create **`test_conf_atts.txt`** at the repository root, named after the Confluence page. Its content is exactly `Mobile App Dev`: 14 bytes, no trailing newline, like `hello_world.txt`.
2. Make no other change (no code, README or tests).
3. Commit it on the work branch with a message that cites OKB-18.

## Verification

- `od -c test_conf_atts.txt` shows exactly `M o b i l e   A p p   D e v` with no `\n`, and `wc -c` prints `14`.
- `python -m unittest discover -s tests` and `python3 smoke_test.py` still pass.
