# 19-47 deletion: the snapshot repository

Records the deletion of `EhPanda-Team/ehpanda-snapshot` and of its local checkout beside the main checkout (D-40,
V-17). Times are written with a +08:00 offset.

## Confirmation

The state shown to the owner before he was asked (2026-12-04 22:42, +08:00):

- The repository was public and had 3 commits.
- It held 4 text files only: `README`, `AGENTS`, `CLAUDE` and `.gitignore`. It never held a picture.
- Nothing in this repository's code or documents referred to it (checked at that time with the extended V-1 search).
- The local checkout beside the main checkout was clean and fully pushed.
- Deleting a repository cannot be undone, and the owner deletes it with his own sign-in.

The question was "Delete EhPanda-Team/ehpanda-snapshot?", with the options "Delete it", "Keep it" and "Not now".

The owner's answer, verbatim (2026-12-04 23:50, +08:00): "Delete it"

An agent did not make or infer this confirmation. Nothing was deleted before it.

Deviation: the plan words the question in Chinese; it was asked in English, with the same content and the same three
outcomes the plan allows (confirm, refuse, postpone).

Gap in this record: the output of the extended V-1 search as it stood when the owner was asked was not kept. The search
was run again when this record was written; see "Result".

## Owner deletion

The owner deleted the repository himself, with his own sign-in. The owner's report, verbatim (2026-12-07 16:36,
+08:00): "deleted the snapshot repo."

One minute later (2026-12-07 16:37, +08:00) `gh api repos/EhPanda-Team/ehpanda-snapshot` answered:

```
{"message":"Not Found",...,"status":"404"}
gh: Not Found (HTTP 404)
```

No agent ran a deleting command, requested the `delete_repo` scope or changed the session's GitHub credentials.

## Result

Run on 2026-12-07 (16:38, +08:00), after the owner's report.

**The repository is gone.** `gh api repos/EhPanda-Team/ehpanda-snapshot` again:

```
{"message":"Not Found","documentation_url":"https://docs.github.com/rest/repos/repos#get-a-repository","status":"404"}
gh: Not Found (HTTP 404)
```

The command exited 1. `gh auth status` lists the scopes `gist`, `read:org`, `repo` and `workflow` for the session's
account: no `delete_repo`.

**The local checkout was already absent.** The folder is
`SNAP="$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")/../ehpanda-snapshot"`, resolved from the
main checkout's common directory; it ends in `/ehpanda-snapshot` and is not this worktree or the main checkout. When
the plan reached it, `ls` answered "No such file or directory", and no folder with that name sits beside the main
checkout. So the plan removed nothing, listed no contents and kept no leftover file (untracked or ignored files of
that folder, such as a local instructions file, could not be listed or copied). Who removed it, and what it held at
the end, is not recorded. Its state when the owner was asked was clean and fully pushed (see "Confirmation").

Deviation: the plan's step 1 (`rm -rf "$SNAP"` after printing the path) did not run, because the folder was already
gone; the end state the plan wants is met.

**The V-1 extended search, run again** in a worktree of `0b9c964cb` (`git grep -n -i -E` over the plan 19-45 pattern,
outside `.planning` and `.capture`, lines carrying `v1-absence-guard` dropped) printed 7 lines, all in
`actions-tool/tests/test_workflows.py` (lines 43, 46, 1921, 1922, 1937, 1944, 1945): comments and absence assertions
naming `snapshot-gate.yml` and `require-snapshot-gate`, without the marker. No line names `ehpanda-snapshot`. The
search is therefore not empty; see the note in `19-VALIDATION.md`.

**The phase simulators are removed.** Resolved by exact name from `xcrun simctl list devices available`:

| Name | UDID |
|------|------|
| `EhPanda iPhone Air (phase19)` | `19DB23C0-8C35-49C7-9A7D-5D99566BF092` |
| `EhPanda iPad Pro 11-inch (M5) (phase19)` | `08F2F518-D3D3-4C55-8081-105511472B93` |

Both were already shut down (`simctl shutdown` answered code 405, "Unable to shutdown device in current state:
Shutdown", and changed nothing); `simctl delete <udid>` succeeded for each. Simulators named `EhPanda ` before: 3
(these two and one other); after: 1, the other one, untouched. `xcrun simctl list devices | grep -c -F '(phase19)'`
prints 0.
