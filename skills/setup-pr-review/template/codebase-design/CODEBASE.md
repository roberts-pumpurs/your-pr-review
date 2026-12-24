# Design map

<!-- setup: This file is the profile both architecture skills and the code review read. Every group finder of a large
review receives it verbatim, so target under 150 lines. Keep every heading as it is. Fill each section from evidence
in this repository and delete every `setup:` comment. A section with nothing to say keeps its heading and one line,
"None." Write what a newcomer cannot see from one file: the choice, the owner, the exception. Write every path from the
repository's root. `REPO.md` in the code review skill already holds the units, the entry points and the boundaries two
sides must agree on: leave those there. -->

How this repository is designed. `setup-pr-review` wrote it from the code, the history and the owner's answers. Edit it
in the pull request that changes what it says.

## Modules

<!-- setup: Three to eight bullets. What a module is in each language here and what states its interface: "a crate, its
`pub` items in `lib.rs`", "a package, its `exports` in `package.json`". Which way dependencies point between the main
parts, as one line such as "`cli` -> `core` -> `store`", and what holds that: the compiler, a check, or nothing. Each
cycle between modules that exists today, with the import that closes it, so a finder does not take it for the norm.
Limits a proposed module must fit: file or function size, a framework's rules, load order. Each with the file or the
check that shows it. -->

## Where things go

<!-- setup: One row per kind of code people add here often: a route, a command, a job, a migration, a query, a
component, a setting, an error, an integration. Take the kinds from the last year's pull requests that added files.
"Goes in" is the folder or file. "Copy" is the one tracked file that shows the present shape best. "Also touch" is what
the compiler does not remind anyone of: a registry, a help text, a fixture, a doc. -->

| Kind of code | Goes in | Copy | Also touch |
|---|---|---|---|

## Patterns

<!-- setup: The shapes this codebase repeats on purpose: how an error travels, how configuration is read, how state is
held, how a dependency reaches a function, how a job retries, how a test is built. One bullet each: a bold name, the
shape in one or two sentences, and the file to copy. A pattern is a shape at least three places share today: record the
search and the count as its evidence. When an old and a new shape both exist, name the one to copy, name the one being
left behind, and say that a new use of the old one is a finding. The owner confirms which is which. -->

## Owners

<!-- setup: Each rule, format or effect that has one home, where a second home would be a defect: database access,
process starts, outgoing requests, file writes, the clock, money or time arithmetic, a permission decision, the
rendering of a format, the parsing of one. Shape: "**Starting a process**: `run` in `src/exec.rs`. Everything else calls
it." Say when a check holds the rule. Name each use outside the owner that exists today, so a finder does not take it
for the norm. -->

## Seams

<!-- setup: Where behavior really varies, with its adapters: the interface's file, each production adapter, the test
stand-in. Then where an outside name must stop: "Stripe's field names stop at `src/billing/stripe.ts`". Leave out an
interface with one adapter, or list it under "Accepted shapes" with its reason. -->

## Test stand-ins

<!-- setup: What a test here uses in place of each real dependency, with the file: the database, the file system, the
clock, the network, each outside service. Say which dependencies only a live or manual run covers. `DEEPENING.md` sorts
dependencies into four kinds: one line per kind that exists here. -->

## Accepted shapes

<!-- setup: What looks like a defect and is a choice: a rule kept in two places with the test that holds them equal, a
thin wrapper kept for a reason, an old module being retired in steps, a part that must stay in its language. Each with
the decision record, the comment or the owner's answer that accepts it. The architecture scan and the review do not
propose changing these. -->

## Words

<!-- setup: Where the names of modules come from: the glossary or the types page. Then only the words a newcomer
would misuse here: two words that look the same and are not, or a word the code uses in its own sense. -->
