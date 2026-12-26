# Work-item breakdown — QA-20261130-S3 A: greeting script prints hello s3

| # | Ref | Title | Depends on |
|---|---|---|---|
| 1 | t1 | Add qa/qa-20261130-s3-hello.sh that prints hello s3 |  |

The fenced JSON below is the machine-readable breakdown the platform materializes on approval. Edits must keep it valid JSON with the same schema.

```json
[
  {
    "ref": "t1",
    "repoId": "dfcfab1d-563b-4580-8c5d-d776a29a86ad",
    "title": "Add qa/qa-20261130-s3-hello.sh that prints hello s3",
    "summary": "**Intent:** add the single Bash script the QA run QA-20261130-S3 needs: it prints `hello s3` and exits 0. It follows the existing greeting-script convention of `hello_world.sh` (shebang `#!/usr/bin/env bash`, short comment header naming the ticket, one fixed `printf` line, mode 755).\n\n**Owns / Consumes:** Owns (creates) `qa/qa-20261130-s3-hello.sh` and with it the new `qa/` folder. Consumes `hello_world.sh` as the pattern to follow (read only). Modifies or removes no other file — `hello_world.sh`, `test_hello_world.sh`, `README.md`, `serve.py`, the Python packages and `tests/` stay untouched; no test file, CI workflow or docs are added.\n\n**Acceptance criteria:**\n- Running `bash qa/qa-20261130-s3-hello.sh` from the repository root prints `hello s3` and exits 0.\n- Stdout is exactly the 9 bytes `hello s3\\n` (lowercase, one space, one trailing newline, no colour, prefix, suffix or blank lines); stderr is empty.\n- With extra arguments (e.g. `foo`, `-n`, `--x`) the output and exit status are unchanged.\n- The script reads no stdin, arguments or environment variables and needs nothing beyond Bash; it behaves the same on Bash 3.2 and Bash 5.x.\n- The file uses LF line endings and is committed with mode 755 (`100755`), so `./qa/qa-20261130-s3-hello.sh` also works.\n- Outside the factory's `stories/PLAY2-1/` folder, the diff against `main` contains only this one added file; the existing `bash test_hello_world.sh` and Python test suite still pass.",
    "dependsOn": [],
    "requirementRefs": []
  }
]
```
