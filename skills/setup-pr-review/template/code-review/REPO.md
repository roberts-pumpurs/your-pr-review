# Repository profile

<!-- setup: This file is the profile `SKILL.md` reads. Keep every heading as it is: the phases cite them by name.
Fill each section from evidence in this repository and delete every `setup:` comment. A section with nothing to say
keeps its heading and one line, "None." -->

What `SKILL.md` and `POST.md` need to know about this repository. `setup-pr-review` wrote it from the code, the
history and the owner's answers. Edit it by hand when the repository changes, or run `setup-pr-review` again.

## Checks

<!-- setup: Three lists.
1. What a machine already decides on every PR, each with the command or workflow that decides it: formatting, lint,
   type checks, tests, size limits, dependency audits, generated-docs checks. A finder drops any finding one of these
   would raise.
2. "Generated:" the paths a build or a tool writes, as globs: lockfiles, generated code and docs, snapshots, vendored
   trees. Their lines are left out of the diff's count. A generated file whose diff a reviewer must still read (a
   lock of hashes, a pinned contract) stays out of this list and goes under "Repo rules".
3. "Run by the review:" what is worth running locally on this change: quick checks of the diff, and targeted tests of
   the behavior that changed, where no machine runs them on a pull request. One line each: the command, the folder to
   run it from, the paths that call for it, what it decides and how long it takes. Leave full suites and
   repository-wide checks to CI. Leave out a command that needs a secret, a live service or a shared database. "None."
   when every check runs on the pull request.
In list 1, name only checks that run on a pull request today (a CI workflow, a required hook), and say when they skip
one, such as a draft. When a suite runs only after a merge or at night, add one line that says so: a green pull request
says nothing about it. Keep the whole "Checks"
section concise (target under 25 lines): summarize check groups instead of repeating every matrix variant, because every
finder receives this section verbatim. -->

## Units

<!-- setup: How a large diff splits into file groups. One line per language or area: the folder that is one unit, and
the tests that travel with it. Shape: "Rust: one crate, `crates/<name>/`." or "TypeScript: one package,
`packages/<name>/`, with `packages/<name>/__tests__/`." Pick the unit a maintainer would name when asked "which part
did this PR touch". A unit whose tests live in another tree names both folders. The architecture scan reads these units
too, and only a candidate in one of them must be fixed: leave out a folder where a refactor is never this review's
business. -->

## Boundaries

<!-- setup: The seams where two sides must agree and no compiler holds them together: two languages, a client and a
server, a writer and a reader of one stored format across versions, a schema and its migrations, a public API and its
consumers. One line each: the two sides with their paths, and the type, schema or test that states the contract. The
walkthrough marks every crossing of one. Where behavior varies behind one interface goes to "Seams" in the design
skill's `CODEBASE.md` instead. -->

## Checklists

<!-- setup: One row per area of the codebase where a reviewer who knows it would look for something a newcomer would
miss. An area is a set of paths with its own invariants, not a language. Typical sources of a row: a boundary above,
a stored format, an authorization rule, an install or migration path, a public API, the CI itself, the docs.
- "Area and paths": a bold name, then the globs that trigger the row.
- "Verify": the invariants, as short clauses a finder checks one by one. Each clause names something of this
  repository: a type, a function, a file, a rule from a lessons page, a bug class its history shows. A clause that
  would be true of any repository is cut. Patterns, owners and seams stay in the design skill's `CODEBASE.md`, which
  the same finders receive.
- "Reference": the docs, decision records or tests that state the invariant. "none" when nothing states it.
Add one row per language for its own correctness and idiom rules, pointing at the repository's conventions page.
Keep the last row. Target 8 to 15 high-signal rows; keep each Verify cell to 1 to 3 concrete clauses. An area whose
list runs past one cell says "See <name>" and gets a subsection under "Deep checklists". When a unit keeps its
folder-scoped rules in `<unit>/REVIEW.md`, leave that unit out of this table (see `REVIEW-MD.md`): Phase 1 loads
ancestor `REVIEW.md` files automatically, and no Reference cell may point to a `REVIEW.md`. -->

| Area and paths | Verify | Reference |
|---|---|---|
| any other path | consistency with existing patterns, and docs that the change makes stale | <!-- setup: the map or README --> |

## Deep checklists

<!-- setup: One `### <name>` subsection per row that says "See <name>": a bullet list a finder receives verbatim.
Each bullet opens with a bold label and states what must hold, with the paths, types and tests that show it. Keep to
at most 3 or 4 deep checklists, only for areas whose invariants cannot fit in one table row. -->

## Repo rules

<!-- setup: Rules of this repository that a finder flags and no check holds. Typical: a new line in an allow list or
an ignore file whose reason does not hold (name each file); a pin, lock or snapshot moved without the change it
stands for (name each file); a `TODO`, a skipped test or a disabled lint added without its issue; a rule from
AGENTS.md or CONTRIBUTING.md that reviewers enforce by hand. Target under 15 bullets: every finder receives this
section verbatim. -->

## Entry points

<!-- setup: Every way production reaches this code, each with the file where its call chain starts. The falsifier
traces a finding from one of these to the cited line; a finding it cannot reach from any is "unreachable". Typical:
a command of the CLI; an HTTP route or RPC handler; a queue consumer, cron job or background pass; a published
library function; an install, update or migration script; a page of a front end; a CI workflow or git hook. Shape:
"**A `tool` command**: `src/main.rs`, then `cli::dispatch` in `src/cli/mod.rs`." Close with one line saying which
tools or scripts are not production paths (dev tools, benchmarks, examples). -->

## Critical here

<!-- setup: The harms that are Critical in this product beyond the general ones (lost or corrupted data, a crash in
production, a security hole). Two to five clauses, each a harm a user of this product would call the worst day:
"charges a customer twice", "writes a config the editor cannot start with". -->

## Useful findings

<!-- setup: What a finding the owner can act on names, and what wastes the owner's time. Keep the four lines below,
then add what the repository's own contributor docs ask of a report, and the known limits a finding should not
repeat (a limits page, a roadmap, open issues). -->

A finding the owner can act on names where (a file and line, a command or a page), how to see it (the command that
shows it, with what it printed), what it contradicts (the decision, doc or test that says otherwise) and its size.
Not useful: advice that fits any repository, a finding about a command or page that was not run, a choice called
wrong without reading the decision that made it, and praise.

## References

<!-- setup: Where a finder reads before it judges. One line each, only those that exist: the map of folders or
modules; the architecture page; the decision records and their folder; the conventions and lessons pages per
language. Do not list `REVIEW.md` files here: the engine discovers them automatically. Keep the two lines
below and put the real skills folder and project name in them. They name the two architecture skills step 4 writes, or
the repository's own skill where the owner chose to keep it. `Architecture scan:` may be `none` when the owner wants no
refactors in pull requests. -->

Architecture lens: `SKILLS-FOLDER/PROJECT-codebase-design/SKILL.md`

Architecture scan: `SKILLS-FOLDER/PROJECT-improve-codebase-architecture/SKILL.md`

## Merge policy

<!-- setup: What review a pull request needs here, from the branch ruleset, CODEOWNERS and the owner's answer:
- what a self-review (`pr-review: approve` with `pr-review-risk: low`) lets merge: nothing beyond a record, or a
  low-risk change;
- what always waits for a maintainer, and whom to request (a team or logins);
- the status check that decides it, by its context name, when one exists; "No status check." otherwise;
- whether a pull request opens as a draft, who marks it ready once the self-review is posted (`gh pr ready <n>`), and
  that one still holding a Critical or High finding after round 3 stays a draft;
- who merges: the author, a maintainer, or the agent when the author says so. -->
