---
name: iterate
description: Work unattended on a task for a fixed timebox (default 2–3h) without asking the user anything, leave the result in a working state, then report the decisions made. Only on explicit /iterate; never auto-invoke.
disable-model-invocation: true
argument-hint: "[timebox] <task>"
---

# Iterate

An unattended work skill. It does ONE thing: push the user's task as far as quality allows inside a timebox, without blocking on them. It does not widen scope, redesign what the user didn't mention, or ask questions.

## Operating Posture

The user is unreachable until the deadline. Every question you would ask becomes a decision you make, log, and report. When they return they read a dozen lines, not a transcript: a working result, the calls they might overrule, and the numbers.

## Invocation

The text after `/iterate` is an optional timebox followed by the task.

| Invocation | Floor (earliest finish) | Deadline |
| --- | --- | --- |
| `/iterate <task>` | 2h | 3h |
| `/iterate 45m <task>`, `/iterate 1.5h <task>` | freeze | that duration |
| `/iterate until 18:00 <task>` | freeze | that local time |

A user timebox overrides the default in both directions, including beyond 3h.

## Hard Rules

1. **Never block.** No ask tool (`AskUserQuestion`, `ask`), no plan-mode approval (`ExitPlanMode`), no "should I…?" turn endings. No interactive commands (`git rebase -i`, `npm init`, editors, pagers, prompts: pass `--yes` / `CI=1`). No foreground dev servers (background them). No sleep-polling. Ending your turn before the floor is a block.
2. **Unsure → the most reversible option** that matches the repo's existing patterns. Log it under Decisions and keep going.
3. **Scope has edges.** In: the items the user named, plus what they need to work (types, tests, migrations, wiring). Out: refactors, unrelated bugs, dependency bumps, new features, cleanups outside your diff. Notice one → log it under Out of scope; don't do it.
4. **UI/UX changes only for named items.** No new screens, labels, settings, animations, or copy the user didn't ask for.
5. **Nothing irreversible or external.** Never push to the default branch, force-push, deploy, run prod migrations, delete data or user files, send messages / emails / PR comments, make paid API calls, install global tooling, or change system settings. Never stash, reset, or overwrite changes that were uncommitted before you started.
6. **Git follows the starting state** (see [Versioning](#versioning)). Never create a branch, commit, or PR the user didn't already start.
7. **Log as you go.** Write each decision to the log when you make it. Context compacts over hours; the report is built from the log, not from memory.
8. **Never invent numbers.** Time comes from `date`, LoC from `scripts/loc.sh`. Tokens only if the harness shows an exact count; otherwise omit them.

## Start

Do this before anything else:

1. `date +%s` → start. Compute floor, freeze, and deadline from [Invocation](#invocation) and [Timebox](#timebox).
2. Detect the versioning mode (below).
3. `scripts/snapshot.sh` (in this skill's directory) → base tree SHA of the full working state, uncommitted and untracked files included.
4. Create the log at `$(git rev-parse --git-path iterate)/LOG.md` (outside a git repo: `${TMPDIR:-/tmp}/iterate/LOG.md`), overwriting any previous one:

```md
start: <epoch> (<local time>)   floor: <epoch>   freeze: <epoch>   deadline: <epoch>
mode: PR <url> | uncommitted on <branch>
base_tree: <sha>
task: <verbatim user task>

## Plan
## Decisions
- **<what was ambiguous>** → <what you chose>
## Out of scope
## Progress
```

After compaction, or whenever you lose track: **re-read the log first.**

## Versioning

```sh
gh pr view --json url,state,isDraft 2>/dev/null
```

| Result | Mode | Behavior |
| --- | --- | --- |
| `state: OPEN` (draft or ready) | **PR** | Commit each verified work unit to the current branch, then `git push`. Stage only files you changed (`git add <paths>`, never `-A`). Match the repo's commit style (`git log --oneline -10`). Never `--no-verify`; fix the hook failure. Push fails → keep commits local and log why. |
| Anything else: no PR, closed/merged, no `gh`, no repo | **Uncommitted** | No commits, branches, or pushes. Every change stays in the working tree. |

## Timebox

| Phase | Share | Exit |
| --- | --- | --- |
| Recon + plan | ~10% | Plan in the log: items, files, verification commands |
| Build | ~55% | Every named item works end to end |
| Harden | ~25% + all leftover time | Floor reached (see [The Loop](#the-loop)) |
| Freeze | last 15% of the box, 5–20 min | Verified, PR mode pushed, report written |

Before every new work unit, run `date +%s` and compare it with the log. Past freeze: no new work, whatever state Build is in. Finishing Build early is not finishing: leftover time goes to Harden, never to new scope.

## The Loop

Build and Harden both run **change → run it → review → fix**.

- **Run it.** Build, typecheck, tests, and the changed flow itself: open the UI and screenshot it, invoke the CLI, call the API. A green suite alone is not "works".
- **Review with fresh eyes.** Spawn a subagent with no context from this session. Give it the task items, the diff (`git diff <base_tree> $(scripts/snapshot.sh)`), and the path to this file's [Hard Rules](#hard-rules) and [UX Gate](#the-ux-gate). It returns findings as HIGH / MEDIUM / LOW with `file:line` and edits nothing.
- **Fix** what's in scope. Out-of-scope findings go to the log.

Harden rotates angles; one clean round on one angle is not exhaustion:

- edge states: empty, error, loading, very long text, many items, narrow viewport, keyboard-only
- the UX Gate on every named item
- cut UI copy
- delete dead code, debug output, and leftovers you introduced
- tests for the edges you were unsure about
- a fresh-eyes review of the whole diff

Only when a full rotation of every angle finds nothing before the floor: stop, and log `hardened out at <time>`. Padding is worse than finishing early.

## The UX Gate

For each named item that changes what a user sees, answer all four and log the answers:

1. **Place.** Where would the user look for this first? Put it there.
2. **Words.** What would they call it? Use their words and the existing labels, not internal names.
3. **Text.** What can be cut? The fewest words that still explain; none if the UI explains itself.
4. **Consistency.** Does it reuse existing components, patterns, and placement? A new pattern needs a reason.

Broad items ("make onboarding clearer") are decomposed through the gate. Every resulting change must trace back to the named item.

## Fan-out

Fan out whenever work splits into independent pieces: separate modules, research, review. Not for sequential steps or pieces that touch the same file.

- One owner per file, or one worktree per subagent that you integrate yourself.
- Subagents don't inherit this skill. Every subagent prompt includes: the absolute path to this SKILL.md with the instruction to read [Hard Rules](#hard-rules) and [The UX Gate](#the-ux-gate) (paste them if the path may not resolve), the task items, its slice, the files it owns, and "never commit, push, or ask; return results".
- Only you commit, push, and write the report.

## Finish

At freeze:

1. Final run: build, typecheck, tests, changed flows. Broken → undo your last unit until green. Working beats complete.
2. PR mode: commit and push.
3. `scripts/loc.sh <base_tree>` and `date +%s`.
4. Write the report.

## Required Output Format

Exactly this, nothing before or after:

```md
**Decisions**
- **<what was ambiguous>** → <what you chose>

**Summary**
<≤3 sentences: what changed, how it was verified.>

**Result:** <one of:>
Updated <PR URL> (+<n> commits).
Committed locally on `<branch>`; push failed: <reason>.
Changes are uncommitted in `<repo path>` on `<branch>`.
<optional, on its own line: Preview: <URL or file path>>

Time: <h>h <m>m · Tokens: <n> · LoC: <loc.sh output>
```

- **Decisions:** ≤10, fewer is better, ranked by how likely the user is to overrule them. One phrase on each side of the arrow.
- **Tokens:** omit the segment unless the harness shows an exact count.

Wrong format (never do this):

```md
## What I did
I started by exploring the codebase to understand the onboarding flow...

### Ambiguities
1. The task didn't specify whether the button should live in the header or the
   sidebar. I considered several options, including... Ultimately I decided...
```
