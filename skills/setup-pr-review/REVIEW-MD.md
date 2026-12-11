# Writing `REVIEW.md` files

Read this file only when the owner chose the `REVIEW.md` layout (or asked to update existing `REVIEW.md` files) in
step 3 of `SKILL.md`.

Both `<project>-code-review` and Claude Code's `/code-review` read root and parent-folder `REVIEW.md` files from
`origin/<default>`. Putting unit-scoped rules in `<unit>/REVIEW.md` gives both tools one source of truth.

## What goes where

- **In `<unit>/REVIEW.md`**: invariants local to that folder, past bug classes from that folder's history, and local
  paths reviewers should ignore.
- **In `REPO.md`**: `Checks`, `Units`, `Boundaries` (cross-folder seams), cross-folder `Checklists` (globs spanning
  folders and language rows), `Entry points`, `Critical here`, `Useful findings`, `References` and `Merge policy`.
- **Never duplicate.** Do not copy `<unit>/REVIEW.md` bullets into `REPO.md`'s "Checklists" or "Deep checklists". In
  `REPO.md`, keep one pointer row per unit that has a `REVIEW.md`:
  `| **<Unit>** \`<unit>/**\` | Follow \`<unit>/REVIEW.md\` | \`<unit>/REVIEW.md\` |`.

## Subfolder `<unit>/REVIEW.md` form

Target **at most 60 lines**. Omit `## Past regressions` or `## Skip` when empty. Every bullet must name something real
in this unit (a file, type, function, table, route or invariant) and fail the "could this stand unchanged in another
repository?" test. Leave out style, formatting, naming and any check CI already runs on pull requests.

```markdown
# <Unit name> review rules

## Always check
- **<Invariant>.** <What must hold, naming the concrete files, types, functions or contracts in this unit.>

## Past regressions
- **<Bug class>.** <What broke before (citing the commit or PR when known) and what a reviewer verifies in new changes.>

## Skip
- `<unit/generated/or/ignored/path>` (<why reviewers skip it>)
```

## Optional root `REVIEW.md` form

Write a root `REVIEW.md` only when the owner wants repo-wide rules shared with `/code-review`, or when the repository
already has one. Target **at most 50 lines**. Omit any section with nothing specific to say. Never repeat bullets that
live in `<unit>/REVIEW.md`, and do not copy `Checks`, `Entry points` or `Merge policy` from `REPO.md`.

```markdown
# Code review rules

## Repo rules
- **<Rule>.** <Repository-wide rule no CI check holds, naming exact files, configs or contracts.>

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

- Pass every authored or updated `REVIEW.md` file to `verify-profile.sh` in step 5:
  `sh <this setup skill folder>/scripts/verify-profile.sh <skill folder> <REVIEW.md ...>`.
- When the review gate is installed, list each `REVIEW.md` file explicitly in `.github/CODEOWNERS` (such as
  `/REVIEW.md` or `/bot/REVIEW.md`), as `GATE.md` says.
