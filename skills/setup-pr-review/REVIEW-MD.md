# Writing `REVIEW.md` files

Read this file only when the owner chose the `REVIEW.md` layout (or asked to update existing `REVIEW.md` files) in
step 3 of `SKILL.md`.

In PR mode, both `<project>-code-review` and Claude Code's `/code-review` read root and parent-folder `REVIEW.md`
files from `origin/<default>`. In diff and paths modes, `<project>-code-review` reads the working tree's copies so
local edits apply immediately. Putting unit-scoped rules in `<unit>/REVIEW.md` gives both tools one source of truth.

## What goes where

- **In `<unit>/REVIEW.md`**: invariants local to that folder, past bug classes from that folder's history, and local
  paths group finders should ignore.
- **In root `REVIEW.md` (optional)**: repository-wide rules no CI check holds (`## Repo rules`), concise finder
  severity guidance (`## Severity`), and repo-wide skip paths (`## Skip`). When root `REVIEW.md` exists, it owns
  repository-wide rules and `REPO.md`'s `## Repo rules` holds `None beyond root REVIEW.md.` (plus any skill-internal
  rules that do not belong in root `REVIEW.md`).
- **In `REPO.md`**: `Checks` (including `Generated`), `Units`, `Boundaries` (cross-folder seams), cross-folder
  `Checklists` (globs spanning folders and language rows), `Entry points`, `Critical here`, `Useful findings`,
  `References` (including `Architecture lens:` and `Architecture scan:`) and `Merge policy`.
- **In the design skill's `CODEBASE.md`**: how modules are built, where code goes, patterns, owners, seams and accepted
  shapes. A unit's own invariants stay in its `REVIEW.md`.
- **Never duplicate and never add pointer rows.** Do not copy `<unit>/REVIEW.md` bullets into `REPO.md`'s "Checklists"
  or "Deep checklists", do not add `Follow <unit>/REVIEW.md` pointer rows to "Checklists", and do not list `REVIEW.md`
  files under `## References`. Phase 1 discovers root and parent-folder `REVIEW.md` files automatically and delivers
  them with an explicit folder scope.
- **Paths are always repository-root relative.** Write every path from the repository root (for example,
  `bot/libs/bot/src/consts.rs`), not relative to the subfolder.
- **Engine semantics.** `## Skip` paths suppress file-group finder findings only (never the security finder, the risk
  check or the diff line count). `## Severity` lines guide finder estimates; Phase 4 still ranks strictly from the
  falsifier verdict and `REPO.md`'s `## Critical here`.

## Subfolder `<unit>/REVIEW.md` form

Target **at most 60 lines**. Omit `## Past regressions` or `## Skip` when empty. Every bullet must name something real
in this unit (a file, type, function, table, route or invariant) and fail the "could this stand unchanged in another
repository?" test. Leave out style, formatting, naming and any check CI already runs on pull requests.

```markdown
# <Unit name> review rules

## Always check
- **<Invariant>.** <What must hold, naming the concrete repository-root paths, types, functions or contracts in this unit.>

## Past regressions
- **<Bug class>.** <What broke before (citing the commit or PR when known) and what a reviewer verifies in new changes.>

## Skip
- `<unit/generated/or/ignored/path>` (<why group finders skip it>)
```

## Optional root `REVIEW.md` form

Write a root `REVIEW.md` only when the owner wants repo-wide rules shared with `/code-review`, or when the repository
already has one. Target **at most 50 lines**. Omit any section with nothing specific to say. Never repeat bullets that
live in `<unit>/REVIEW.md`, and do not copy `Checks`, `Entry points` or `Merge policy` from `REPO.md`.

```markdown
# Code review rules

## Repo rules
- **<Rule>.** <Repository-wide rule no CI check holds, naming exact repository-root files, configs or contracts.>

## Severity
- **Blocking**: <Harms that block merge here, in this product's own terms.>
- **Ignore**: <Noise to skip here, including checks CI already decides on every pull request.>

## Skip
- `<generated-or-vendored-glob>`
```

## Updating existing `REVIEW.md` files

When a `REVIEW.md` file already exists, treat it as human-authored:

- Keep its existing structure and voice where practical.
- Keep human-written rules unless the code or owner contradicts them; ask on any conflict.
- Show a diff before writing over an existing file.

## After writing

- Run `sh <this setup skill folder>/scripts/verify-profile.sh <skill folder>` in step 5: it discovers all non-ignored
  `REVIEW.md` files automatically and checks their paths, markers, line budgets and CODEOWNERS coverage.
- When the review gate is installed, list each `REVIEW.md` file explicitly in `.github/CODEOWNERS` (such as
  `/REVIEW.md` or `/bot/REVIEW.md`), as `GATE.md` says.
- Tell the owner in step 6 that newly created `REVIEW.md` files apply immediately in diff mode and take effect in PR
  mode once merged to the default branch.
