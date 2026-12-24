# Research passes

Seven read-only passes over the repository. Each feeds named sections of the profile and returns an evidence list:
one line per fact, with the file:line that shows it, or the command and what it printed. A fact with no evidence is
left out. When a pass runs as a subagent, give it this opening, its section of this file, the repository's root, and the
`setup:` comments of the profile sections it feeds, so it knows the shape of what it gathers for. The passes run at
once and none waits for another.

Start every pass with what the repository says about itself: `README.md`, `AGENTS.md`, `CLAUDE.md`,
`CONTRIBUTING.md`, any `REVIEW.md` files (`git ls-files -- ':(glob)**/REVIEW.md'`), and the index of `docs/`. Then
check each claim against the code. Set `GH_PAGER=cat` (or pass `--jq`) on every `gh` command so non-interactive
shells never hang on a pager.

## 1. Map

Feeds `REPO.md`: "Units", "References", the "Generated" list of "Checks", and the per-language rows of
"Checklists".

- The languages, by tracked lines, and the workspace each lives in: the manifest that lists the crates, packages,
  modules or apps (`Cargo.toml`, `package.json` workspaces, `go.work`, `pyproject.toml`, a build file). The unit is
  what that manifest lists.
- Where tests live for each unit: beside the code, in a mirror tree, or in one folder.
- What each top-level folder is for, in one line each.
- Generated and vendored paths: `.gitattributes` (`linguist-generated`, `linguist-vendored`), lockfiles, files with
  a "generated" or "do not edit" header (`git grep -il 'do not edit'`), snapshot folders, and output a build
  commits.
- The docs a reviewer reads: a map or architecture page, decision records (`adr`, `decisions`, `rfcs`), conventions
  and lessons pages per language, any existing root or subfolder `REVIEW.md` files, and a module-design skill or an
  architecture-improvement skill among the repository's skills.

## 2. Entry points and boundaries

Feeds `REPO.md`: "Entry points", "Boundaries".

- Every way production reaches the code, each with the file and function where its chain starts: binaries and their
  `main`; the CLI's command table; HTTP routes and RPC handlers, with the router that registers them; queue
  consumers, schedulers and background loops; the exported surface of a published library; install, update and
  migration scripts; pages of a front end; CI workflows and git hooks.
- For each, follow one call two or three steps in, so the profile names the dispatch function and not only `main`.
- Every seam where two sides must agree and no compiler joins them: two languages over FFI, a process boundary or a
  wire format; a client and a server; a schema with its migrations and the code that reads old rows; a file format
  with a writer and readers of other versions; a public API with outside callers. For each, the two paths and the
  type, schema file or test that states the contract. A seam with no stated contract is itself a fact to report.
- What is not production: dev tools, examples, benchmarks, fixtures.

## 3. Guardrails

Feeds `REPO.md`: "Checks", "Repo rules", "Merge policy" (the facts; the owner states the intent).

- For each check, when it runs: on a pull request, only after a merge, at release, or by hand. Read each workflow's
  `on:` block, its path filters and its conditions on drafts. For a check that never runs on a pull request, find its
  targeted form: the command that runs one test, one package or the changed files, and how long it takes. That form
  goes to "Run by the review". The full suite stays with CI.
- Every check that runs on a pull request, with what it decides: each job of each CI workflow, pre-commit and
  pre-push hooks, the task runner's `check`, `lint` and `test` targets. Read the workflow files; do not trust a
  README's list.
- The linters' own configuration: which rules are denied, and which are switched off.
- Allow lists, ignore files and baselines (`*allow*`, `*ignore*`, `*baseline*`, lint suppressions with a count),
  and pins, locks and snapshots that move only with the change they stand for. Each with its path.
- Rules a person enforces because no machine does: every "always", "never" and "must" in `AGENTS.md`, `CLAUDE.md`,
  `CONTRIBUTING.md` and any `REVIEW.md` that no check above covers. Report any `REVIEW.md` rule that disagrees with
  the code or with `AGENTS.md` as a conflict for step 3.
- What merging needs today: `gh api repos/<repo>/rulesets` and `gh api repos/<repo>/branches/<default>/protection`
  (either may answer 404), the CODEOWNERS file, required status checks, and who has merged the last 20 pull
  requests (`gh pr list --repo <repo> --state merged --limit 20 --json number,author,mergedBy,reviews`).
- What the repository already tells an agent about opening, marking ready and merging a pull request: search the agent
  instruction files, every skill, the contributor docs and the pull request template
  (`git grep -niE 'gh pr (create|ready|merge)|draft|code.review|self.review'`). Report each instruction a review
  before "ready for review" would contradict as a conflict for step 3, with its file:line.

## 4. History

Feeds `REPO.md`: "Checklists" (the Verify clauses), "Deep checklists", "Critical here", "Useful findings".

This pass finds what has gone wrong here before, which is what a review of this repository should look for first.

- Where change concentrates: `git log --since='12 months ago' --name-only --format= | sort | uniq -c | sort -rn |
  head -50`. The areas at the top need rows. Leave out a path that no longer exists.
- What was fixed: `git log --since='12 months ago' --format='%h %s' | grep -iE '^[0-9a-f]+ (fix|revert)|regress'`.
  Read the 20 to 30 that touch the hot areas, with their diffs. Group them into bug classes, each with its
  commits and the invariant it broke. Cite a pull request only when it merged
  (`gh pr view <n> --repo <repo> --json mergedAt`).
- What people say in review. First count the reviews on the last 50 merged pull requests
  (`gh pr list --repo <repo> --state merged --limit 50 --json reviews --jq '[.[] | .reviews | length] | add'`). At zero,
  nobody reviews here: skip the rest of this item and give its time to the fix commits. Otherwise read the review
  comments of the last 30 to 50 merged pull requests: both inline comments
  (`gh api 'repos/<repo>/pulls/comments?sort=created&direction=desc&per_page=100'`, a page at a time, stopping at 50
  pull requests) and top-level review bodies
  (`gh pr list --repo <repo> --state merged --limit 30 --json number,reviews,comments`), where maintainers often write
  architectural and product pushback. Leave out bots and style remarks. Set apart what an agent wrote under a person's
  login (a "Posted by" line, a card format): a person's own words weigh more. Group the rest: what do maintainers ask
  for again and again, and what do they refuse? Each group is a "Verify" clause, a repo rule or a tenet, with two or
  three comment links as its evidence.
- Incidents and postmortems, when the docs or the issues hold any
  (`gh issue list --repo <repo> --state all --label bug --limit 50`, or the label or title prefix this repository gives
  a bug): the worst days of this product are its "Critical here".
- A young repository has little of this. Say so, and lean on passes 2 and 5.

## 5. Product

Feeds `PRODUCT.md`, and "Useful findings" in `REPO.md`.

- What the product is and who uses it, from the README and the docs' first pages, in three sentences. Check each
  against what the code does today: a README often describes last year's product, or next year's.
- The tenets, as candidates: the claims the README makes to users; the choices decision records defend; the rules
  design docs repeat; and, only when Pass 4's review count on the last 50 merged pull requests is non-zero (check with
  `gh pr list --repo <repo> --state merged --limit 50 --json reviews --jq '[.[] | .reviews | length] | add'` if running
  in parallel, or reuse Pass 4's review pushback when running inline), top-level review bodies and comments from a
  sample of 20 merged pull requests. For each candidate, name the source and one place in the code that holds it. A
  claim with no code behind it is an aspiration: report it as one.
- The variants the product must hold across: platforms, clients, providers, database engines, tenants, versions of
  its own stored data. Which do tests cover, and which does only a person's run cover?
- Where a user or an agent learns a capability: help text, a manual, a changelog, examples, shipped skills.
- What the product admits it does not do: a limits page, a roadmap, known-issue lists.

## 6. Security and one-way doors

Feeds `SECURITY.md` and `RISK-CHECKS.md`.

- Secrets: each one's name and where it is read (`git grep -nE 'secrets\.|_TOKEN|_KEY|_SECRET|password'`, the
  workflows' `env` and `permissions` blocks, config loaders). Which workflows run on `pull_request_target` or run a
  pull request's code beside a secret?
- Authority: where the product decides who may do what (authentication, roles, grants, tenancy checks), and the
  files that hold those rules.
- Execution: where the code runs a shell or a subprocess, builds a query or a path from outside input, or parses
  untrusted bytes.
- The release path: what builds a release, from which ref, who can move that ref, where signing happens, how an
  install or update script verifies what it downloads, and how dependencies are pinned.
- One-way doors: what the product writes that outlives a revert. Stored data and its migrations; files it writes on
  users' machines; messages, charges or packages it sends out; a published API with outside callers; defaults that
  widen access. For each, the paths, and what a released version does with the new form.
- Risks the owner has accepted in writing, with the record that says so.

## 7. Design

Feeds `CODEBASE.md` in the design skill, every section.

This pass maps how the code is built, so that the next change follows it. Read code, not docs: open the files. Above
about 2000 tracked files, run it as one subagent per group of units, at most four, each with the whole of this section.
Then merge their lists: a pattern that holds in one group only says so.

- **Modules.** For five central modules, what a caller sees and what stays inside: the export list, the public items,
  the entry file. Which main part imports which, and any check that holds the direction. Use the dependency graph a tool
  of this repository already prints, or read the import statements. Report each cycle between modules and each import
  against the main direction, with the file:line of every import in the chain, and say when it is made only of type
  imports.
- **Kinds of code.** What people add here: `git log --since='12 months ago' --diff-filter=A --name-only --format=`
  grouped by folder. For each of the ten most common kinds, open the three newest examples. Report the folder, the
  clearest example, and every other file the same commits had to touch.
- **Patterns.** For errors, configuration, state, dependencies, concurrency, retries, logging and test setup, the shape
  the code uses. It is a pattern when at least three places share it: give the search and its count. When two shapes do
  the same job, give both counts and the date each was last added. The one still being added is the candidate to copy.
  The owner decides.
- **Owners.** For each effect (database, process, network, file write, clock, randomness) and each format the product
  reads or writes, search for every place that performs it. One module: that is its owner. One module and a few strays:
  report the owner and the strays. Many: report "no owner".
- **Seams.** Every interface, trait, abstract class or injected function with two or more implementations, tests
  included, with each implementation's file. Report those with one implementation apart. For each outside service or
  client, how far its own names travel into the code.
- **Test stand-ins.** The fakes, fixtures, temporary databases and recorded responses the tests share, and which
  dependency each replaces. What only a live or a manual run covers.
- **Accepted shapes.** Duplicates, thin wrappers and exceptions that a comment, a decision record, a test of equality or
  a review reply defends. Take the reason from there. One with no stated reason is a question for the owner.
- **Words.** The glossary, and words the code uses in a sense of its own.
