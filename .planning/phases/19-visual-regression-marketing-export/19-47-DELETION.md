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

**The local checkout was already removed outside this plan**, between the 404 check and Task 3. The folder is
`SNAP="$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")/../ehpanda-snapshot"`, resolved from the
main checkout's common directory; it ends in `/ehpanda-snapshot` and is not this worktree or the main checkout. When
the plan reached it, `ls` answered "No such file or directory", and no folder with that name sits beside the main
checkout. It was still present a moment earlier (2026-12-07 16:37, +08:00) and gone by 16:38. So the plan removed
nothing, listed no contents and kept no leftover file (untracked or ignored files of that folder, such as a local
instructions file, could not be listed or copied). What it held at the end is not recorded. Its state when the owner
was asked was clean and fully pushed (see "Confirmation").

Deviation: the plan's step 1 (`rm -rf "$SNAP"` after printing the path) did not run, because the folder had already
been removed outside this plan; the end state the plan wants is met.

**The V-1 extended search, run again** in a worktree of `0b9c964cb` (`git grep -n -i -E` over the plan 19-45 pattern,
outside `.planning` and `.capture`, lines carrying `v1-absence-guard` dropped) printed 7 lines, all in
`actions-tool/tests/test_workflows.py` (lines 43, 46, 1921, 1922, 1937, 1944, 1945): comments and absence assertions
naming `snapshot-gate.yml` and `require-snapshot-gate`, without the marker. No line names `ehpanda-snapshot`.

Why 19-45 and 19-46 recorded V-1 clean: those lines did not exist on the phase branch. At `254b323f7` (19-45),
`eb4ad29f0` and `503317129` (19-46) and at the branch tip `14088b122`, `actions-tool/tests/test_workflows.py` (1081 to
1450 lines) has no `snapshot-gate` or `require-snapshot-gate` line and no `RELEASE_WORKFLOWS`. Develop's own copy
(`6003033df`) still tested the gate as present (`GATE_SCRIPT`, the gate workflow's presence). The merge of the phase
into develop (`4453f98ee`, 2026-12-07) resolved that file's collision by rewriting develop's release-workflow tests to
say the gate is gone, and that resolution introduced the 7 lines. So V-1 was clean on the phase branch and became open
only at the merge.

**V-1 fixed** in `898c97943` (`actions-tool/tests/test_workflows.py` only): the comment and the docstring that merely
named the removed files were reworded without the names, and the four lines that assert a name's absence (the
`GATE_MENTIONS` constant, the `assertNotIn` and the two `assertFalse(...exists())`) carry the `# v1-absence-guard`
marker, as `Scripts/visual/test_snapshot_report.py` does (ruling 2026-12-01 in `19-VALIDATION.md`). No assertion
changed. The search, with the plan 19-45 pattern and with the V-1 row's pattern, prints nothing, and
`python3 -m unittest discover -s actions-tool/tests -p 'test_*.py'` ran 567 tests, OK, none skipped.

**The phase simulators are removed.** Resolved by exact name from `xcrun simctl list devices available`:

| Name | UDID |
|------|------|
| `EhPanda iPhone Air (phase19)` | `19DB23C0-8C35-49C7-9A7D-5D99566BF092` |
| `EhPanda iPad Pro 11-inch (M5) (phase19)` | `08F2F518-D3D3-4C55-8081-105511472B93` |

Both were already shut down (`simctl shutdown` answered code 405, "Unable to shutdown device in current state:
Shutdown", and changed nothing); `simctl delete <udid>` succeeded for each. Simulators named `EhPanda ` before: 3
(these two and one other); after: 1, the other one, untouched. `xcrun simctl list devices | grep -c -F '(phase19)'`
prints 0.
