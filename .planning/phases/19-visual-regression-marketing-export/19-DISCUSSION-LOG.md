# Phase 19: Visual Regression & Daily Live-Parsing Check - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md; this log preserves the alternatives considered.

**Date:** 2026-11-30
**Phase:** 19-visual-regression-marketing-export
**Areas discussed:** the gate's future under the language roadmap, the replacement shape, the snapshot repository;
then, auto-selected at the owner's instruction, requirements handling, the advisory trigger and the new-language
acceptance pass.

The owner and Claude discussed the screenshot gate in conversation, with a second opinion from a separate
reviewer agent whose claims were checked against the records. The owner then asked for the context
to be written without a further discussion ("i think you already know the context. run discuss phase but no
discussion, just write the context doc for me"), so the three open choices below took the recommended option
(`[auto]` in 19-CONTEXT.md).

---

## Keep, narrow or drop the gate (owner's choice)

| Option | Description | Selected |
|--------|-------------|----------|
| Keep the full D-04 matrix | 18,936 pictures today; about 158,000 and about 5 days per run at 50 languages | |
| Two tiers | About 6,300 to 7,400 pictures per PR, a thin per-language slice at release | |
| Drop the stored-baseline gate | Deterministic PR checks, nightly policy tests, advisory base-versus-head report, acceptance pass per new language | ✓ |

**User's choice:** drop it ("accepted. adopt the revised shape.").
**Notes:** the owner rejected the two tiers: "even the pr gate, ~6,300 to 7,400 pics, is a huge number for snapshot
tests because it became flaky after adopting liquid glass design language. and even running it weekly should be
considered a heavy task", and "the result will be unreliable because i assume it will fail every week". The
reviewer agreed with dropping the gate but moved the reason to upkeep (runs A and B were 99.06% byte-identical) and
added the acceptance pass, the nightly iPad policy tests and the noise floor.

## The snapshot repository (owner's choice)

| Option | Description | Selected |
|--------|-------------|----------|
| Delete it later | After the gate and its publish and fetch scripts are gone, with a confirmation then | ✓ |
| Archive it | Keep it read-only and public | |

**User's choice:** "Delete it later".

## Quick task or replanning (owner's choice)

| Option | Description | Selected |
|--------|-------------|----------|
| One quick task | Everything in one to three tasks | |
| Amend Phase 19 and replan | Context amendment, then `/gsd-plan-phase 19` | ✓ |

**User's choice:** "should we update phase 19 and replan instead? since it's too big for a quick task", then
the context written without a discussion.

## Requirements handling `[auto]`

| Option | Description | Selected |
|--------|-------------|----------|
| Amend within v3 (recommended) | Rewrite VIS-18-01, CAP-17-02, CAP-17-03 and criteria 1 to 4 to the new shape | ✓ |
| Move out of v3 | Mark them deferred; v3 no longer promises a screenshot check | |

**User's choice:** `[auto]` the recommended option (D-38).

## When the advisory report runs `[auto]`

| Option | Description | Selected |
|--------|-------------|----------|
| On request, required in UI verification (recommended) | Not automatic; every UI-changing phase or quick task links one report | ✓ |
| Automatic on UI PRs | Every PR touching views or catalogs, never blocking, about 2 hours each | |

**User's choice:** `[auto]` the recommended option (D-36).
**Notes:** the reviewer preferred the automatic run; it was not chosen because the owner ruled out heavy recurring
runs.

## New-language acceptance pass `[auto]`

| Option | Description | Selected |
|--------|-------------|----------|
| Required; the owner reviews the flagged pictures (recommended) | About 500 pictures through the machine pre-check, then the owner | ✓ |
| Required; an agent reviews | The owner sees only the conclusion | |
| Not required | Catalog checks and layout pins only | |

**User's choice:** `[auto]` the recommended option (D-37).

## Claude's Discretion

- Local script, dispatched workflow or both for the advisory run; how the report ranks a change; the
  text-measurement method; the acceptance pass's devices and orientations; the order of the new plans, with the
  repository deletion last.

## Not decided

- OQ-7, serial capture for the advisory and acceptance runs: only the owner can approve a serialized test under
  AGENTS.md, so auto mode left it open for the plan that builds the runner.

## Deferred Ideas

- An automatic advisory run on UI PRs; a small pixel canary over the byte-stable scenarios; adding the new
  languages themselves.
