# PLAY2-9: QA-20261130-S3 D, a script that prints `d s3`

## 1. Your choice
None.

## 2. Decided differently from what was asked
- **The story says "Only this one file is added". The merge request will also contain the platform's plan records under `stories/PLAY2-9/`** (this summary, the plan, the approval record, the build log). The platform commits them to the same branch, and every earlier story's records reached `main` this way. The build itself adds only the script and leaves those records alone, because the platform's process depends on them. Read this way, the criterion is about the deliverable, and the deliverable is one file.

## 3. What changes for people
QA engineers get a new script, `qa/qa-20261130-s3-d.sh`. Running it with `bash` prints `d s3` and exits with success. Nothing else changes for users, operators or admins.

## 4. Decisions and assumptions
- **Decision:** the script is written in the same style as the existing `hello_world.sh`: a Bash shebang, a one-line comment naming the story, and one `printf` that prints `d s3` followed by a newline. It ignores any arguments. Not chosen: `echo`, which behaves differently from shell to shell.
- **Decision:** the file is marked executable. This is harmless, since the acceptance check runs it with `bash` either way.
- **Decision:** no test, README or CI change, because the story allows only one added file.
- **Assumption, checked in the repo:** there is no `qa/` folder yet, so the build creates it with this file.
- **Assumption, checked in the repo:** plan folders under `stories/` are merged with each story's code, as the folders already on `main` show.
- **Assumption, not checked:** "prints `d s3`" means exactly that line followed by one newline. If the newline isn't wanted, the one-line script needs a small change.

## 5. Removed or switched off
Nothing.

## 6. Data, security and privacy
The script reads, stores and sends nothing. It has no network access, no secrets and no dependencies beyond Bash.

## 7. Between repositories
Only `ophirgal/test-repo-for-halo` is touched. This story blocks PLAY2-8, so it should merge before PLAY2-8 is built.

## 8. Risks, and what was not tried
- If a reviewer reads "only this one file" literally, the platform's records in the merge request will look like a breach. See section 2.
- Low risk overall: one new file and no existing code touched.

## 9. Done when
| Check | Expected |
|---|---|
| `bash qa/qa-20261130-s3-d.sh` | Prints exactly `d s3` |
| Exit status of that run | 0 |
| Files the merge request adds | `qa/qa-20261130-s3-d.sh`, plus only the platform's records under `stories/PLAY2-9/` |
