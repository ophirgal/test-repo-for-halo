# Work-item breakdown — QA-20261130-S3 B: farewell script prints bye s3

| # | Ref | Title | Depends on |
|---|---|---|---|
| 1 | t1 | Add qa/qa-20261130-s3-bye.sh that prints "bye s3" |  |

The fenced JSON below is the machine-readable breakdown the platform materializes on approval. Edits must keep it valid JSON with the same schema.

```json
[
  {
    "ref": "t1",
    "repoId": "dfcfab1d-563b-4580-8c5d-d776a29a86ad",
    "title": "Add qa/qa-20261130-s3-bye.sh that prints \"bye s3\"",
    "summary": "**Intent:** add the one Bash script the QA run QA-20261130-S3 needs for its dependent story: it prints `bye s3` and exits 0. The repository owns it because the script lives in it.\n\n**Owns:** `qa/qa-20261130-s3-bye.sh` (new file; creates `qa/` if PLAY2-1 has not merged). **Consumes:** nothing; follows the style of `hello_world.sh` (shebang, ticket comment, single `printf` line). Must not touch any other file, including `hello_world.sh`, `test_hello_world.sh`, `README.md`, `serve.py` or `qa/qa-20261130-s3-hello.sh`.\n\n**Acceptance criteria:**\n- Running `bash qa/qa-20261130-s3-bye.sh` from the repository root writes exactly `bye s3` (lowercase, one space) followed by a single newline to stdout, and nothing to stderr.\n- The run exits with status 0.\n- Passing arguments (e.g. `--help`, `a b c`) or redirecting stdin from `/dev/null` gives the identical output and exit status; the script reads no input, options or environment variables.\n- The script needs nothing beyond Bash; it starts with `#!/usr/bin/env bash`, uses LF line endings, and is committed executable (mode 100755).\n- The diff adds only this one file; no other repository file is added, modified or removed, and no test, CI or documentation file is added.",
    "dependsOn": [],
    "requirementRefs": []
  }
]
```
