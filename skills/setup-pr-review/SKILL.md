---
name: setup-pr-review
description: Install a code review skill tailored to this repository, named <project>-code-review, with the design map and architecture skills it reads, or refresh the ones it has.
disable-model-invocation: true
---

# Set up PR review

Install three skills into this repository and write their **profile** from evidence:

- `<project>-code-review` reviews a change.
- `<project>-codebase-design` holds the design vocabulary and this repository's design map: its modules, patterns,
  owners and seams. Agents read it before they write code, and the review's finders judge a change against it.
- `<project>-improve-codebase-architecture` finds refactors that deepen shallow modules. A person runs it on the
  codebase, and the review runs its scan once per pull request.

The prefix keeps each name clear of the skills a user or a harness already has. `<project>` is the
repository's name in lower case, with each run of characters outside `a-z0-9` as one hyphen: `acme.io` gives
`acme-io-code-review`.

`template/` in this skill folder has one folder per skill. Its files are of two kinds:

- The **profile**, five files: `REPO.md`, `PRODUCT.md`, `SECURITY.md` and `RISK-CHECKS.md` in `code-review/`, and
  `CODEBASE.md` in `codebase-design/`. They say what a maintainer who knows this repository knows. Each file is a form
  whose `<!-- setup: -->` comments say what belongs in each section. You fill it.
- The **engine**, every other file. It is the same in every repository. Copy it, replace `PROJECT` as step 4 says, and
  leave the rest as it is. `SKILL.md.tmpl` is installed as `SKILL.md`.

A profile is worth what its evidence is worth. Every path, type, command and rule you write into it exists in this
repository, and you have seen it. A line that would be true of any repository tells a finder nothing: cut it, or
name what makes it this repository's.

This skill asks the owner questions and starts subagents. Read `template/code-review/HARNESS.md` in this skill folder
once per session before step 1: it names the tool for each in your harness, and the rules for a question.

## 1. Survey

Run from the repository's root. Set `GH_PAGER=cat` (or pass `--jq`) on `gh` commands so non-interactive shells never
hang on a pager.

1. Resolve `<repo>` and `<default>`. When GitHub is configured (`gh repo view --json nameWithOwner --jq .nameWithOwner`
   succeeds), read `<repo>` and `<default>` (`--json defaultBranchRef --jq .defaultBranchRef.name`). Without a GitHub
   remote, resolve `<default>` from `git symbolic-ref --short refs/remotes/origin/HEAD` (less `origin/`) or the current
   branch, skip `gh`-only history and review-gate steps, and note in the handover that the installed skill runs in diff
   and paths modes (PR mode needs `gh`).
2. Pick the skill folder. Use the skills folder the repository already has (`.claude/skills/`, `.agents/skills/`,
   `.cursor/skills/`, `.codex/skills/`); with none, create `.claude/skills/`. When more than one exists, the real skill
   folder lives where most real skill folders are, and the others hold a relative symlink to it (if the review gate is
   installed, list both the real path and any symlink in `.github/CODEOWNERS`). All three skills go side by side in it,
   each in a folder of its own name. "The skill folder" below is `<project>-code-review`.
3. Pick the mode. A `<project>-code-review` folder that holds a `REPO.md` means **refresh**: read "Refresh" below first.
   No folder of that name means a **first install**. A folder of that name without a `REPO.md` is somebody's
   hand-written review skill: read its files as one more input to the research, and show the owner a diff before you
   write over any of them. Also search both root and nested monorepo skills folders
   (`find . -path '*/skills/*/SKILL.md' -not -path '*/node_modules/*' -not -path '*/.git/*'`) for any existing code or
   PR review skill under another name (such as `code-review`, `pr-review`, or `*-pr-review`): read it as research input,
   and ask the owner in step 3 whether to keep, replace or remove it. List every rule an earlier review skill holds.
   Each one ends in the new profile, or in the handover as dropped with its reason. Do the same for a module-design
   skill and an architecture-improvement skill, under any name. Also check for existing root or subfolder `REVIEW.md`
   files (`git ls-files -- ':(glob)**/REVIEW.md'`): read them as research input.
4. Look for a review rule already in force: `git grep -nE 'review: approve|risk: (low|one-way)'`, and any workflow
   or script that reads review bodies or posts a status. This skill's self-review opens with `pr-review: approve`
   and `pr-review-risk:`. A rule that reads other words is a conflict for step 3. Until this install merges, the default
   branch's rule judges it, so the installing pull request needs the old words or a person's approval.
5. Size the research: `git ls-files | wc -l` and the languages by extension. Under about 300 tracked files, do the
   research yourself in one pass. Above that, run each pass of `RESEARCH.md` as one read-only subagent, all at once.

## 2. Research

Read `RESEARCH.md` in this skill folder and run its passes. Each pass returns an evidence list for the profile
sections it feeds: one line per fact, with the file:line, or the command and what it printed.

Done when every section of the five profile files has evidence or the words "none found", and every claim taken
from a doc or an earlier review skill was checked against the code it describes. Docs and review rules go stale without
a sign: the path is gone, or the name still exists and does something else.

## 3. Ask the owner

Some of the profile is the owner's to state, and no file holds it. Show what the research drafted in the
conversation, then ask every item below through the ask tool, as `HARNESS.md` says (batching independent questions up
to the tool's per-call limit). A question printed as prose does not count as asked. This step collects what the owner
knows, so each question offers the research's own candidates to pick from and says what to add in free text.

- **What reviews miss.** Which of these past breakages should a review have caught, and which changes would the
  owner never let an agent merge alone? Offer the worst bug classes and one-way doors the research found as the
  candidates. The owner may pick several, or all. The answers become checklist clauses, "Critical here" lines and
  one-way doors.
- **Tenets.** The drafted list for `PRODUCT.md`, each with its source. Which are wrong, and which are missing? Include
  a "None are wrong" choice as `HARNESS.md` says for draft confirmation questions.
- **Out of scope.** What should a review never judge: strategy, a platform choice, release timing?
- **Merge policy.** What should a self-review let merge, what always waits for a maintainer, and whom to request?
  State what the branch rules and CODEOWNERS enforce today, so the owner answers against facts.
- **Conflicts.** Each place where the research found two sources that disagree, plus any existing review skill found
  under another name in step 1. Which is right, and what should happen to an existing review skill? When the repository
  already has a module-design or architecture-improvement skill of its own, ask whether to replace it with the new one,
  which takes over what it knows (default), or to keep it. A kept one goes into `REPO.md`'s `Architecture lens:` or
  `Architecture scan:` line. The review can call a kept scan only when it has a `## Called by a review` section: propose
  the one in `template/improve-codebase-architecture/SKILL.md.tmpl` as a diff. Where another skill or doc says how to
  open, mark ready or merge a pull request and disagrees with this review's place in that flow, ask which one changes.
- **The design map.** Three things the code cannot settle. Where two shapes do the same job, which one is the pattern to
  copy? Which duplicates, thin wrappers and exceptions are accepted, and why? Which effect or rule with no owner, or
  with strays, should have one? Offer what the research found, with its counts.
- **Subfolder `REVIEW.md` layout.** Ask this only when the repository has two or more units, or already has one or
  more `REVIEW.md` files. For a single-unit repository with no `REVIEW.md`, keep all checklists inside `REPO.md` and
  do not ask. When asking, offer two layouts: keep all checklists in `REPO.md` (single folder inside skills, default),
  or place unit-scoped invariants in `<unit>/REVIEW.md` (and optionally repo-wide review rules in root `REVIEW.md`) so
  both this skill and Anthropic's `/code-review` follow the same files without duplication. Cross-folder seams, globs,
  checks, entry points and merge policy stay in `REPO.md` either way. When `REVIEW.md` files already exist, ask
  whether to keep them as is or update them from the research.
- **The review gate.** When GitHub is available, count human collaborators with write access
  (`gh api --paginate repos/<repo>/collaborators --jq '[.[] | select(.type == "User" and .permissions.push)] | length'`).
  The gate's maintainer is a person with write access who is not the author: with one person, a risky change would wait
  for nobody, so say so in one line and do not ask. If the collaborators endpoint returns 403 because you lack push or
  admin access, ask the owner whether two or more people have write access first. With two or more people, ask: should
  CI decide merges from the self-review? It is off unless the owner says yes. In one sentence: a status check lets a
  low-risk change merge on the author's self-review and holds a risky one for a maintainer. When the survey found a rule
  already in force, ask instead which side moves: that rule's words, or nothing, with the self-review then worth a
  record.
- **Profile check in CI.** Ask this only when a CI workflow runs on pull requests. A checklist whose path was renamed
  stops triggering, and nothing says so. Should CI fail when a path the profile or a `REVIEW.md` names matches no
  tracked file? Recommend yes.

If the owner explicitly skips an item, write it from the evidence alone and mark it in the handover. If the ask tool
returned before the owner answered (non-blocking, as in Codex), write the evidence-backed draft files, list each open
question clearly instead of reporting handover complete, and apply the answers when they arrive (`HARNESS.md`).

## 4. Write

1. Copy each folder of `template/` to its skill's folder, with `SKILL.md.tmpl` as `SKILL.md`. In the three `SKILL.md`
   files, replace every `PROJECT`: with `<project>` in a skill's name or a path, and with the project's own name in
   prose. Change nothing else in the engine files. Leave out a skill whose place the owner's own skill keeps. When only
   their design skill stays, point the architecture skill's links at it.
2. Fill the five profile files from the evidence and the owner's answers, section by section, as each `setup:`
   comment says. Write `CODEBASE.md` first: what it holds stays out of `REPO.md`. Then delete every `setup:` comment.
3. Only when the owner chose the `REVIEW.md` layout (or asked to update existing `REVIEW.md` files): read
   `REVIEW-MD.md` in this skill folder and follow it.
4. Only when the owner said yes to the review gate: read `GATE.md` in this skill folder and follow it.
5. Update the repository's existing root agent instruction file(s) (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`,
   `.github/copilot-instructions.md`). Resolve symlinks first so a symlinked pair (such as `CLAUDE.md -> AGENTS.md`)
   is edited once through its real target. In each real file that exists and does not already name
   `<project>-code-review`, add one concise line in the appropriate section:
   `Run \`<project>-code-review\` on every pull request you open; a pull request must pass it before moving from draft to ready for review.`
   If none of those files exists at the repository root, do not create one unasked; note it in step 6. Change each other
   instruction the owner's answer on conflicts named, in the same diff.
6. Only when the owner said yes to the profile check in CI: copy `scripts/verify-profile.sh` from this skill folder to
   `.github/scripts/verify-review-profile.sh`, and add one step that runs it with the skill folder's path to a workflow
   that runs on every pull request, in the repository's own style. A workflow with a path filter does not do: the pull
   request that moves a file is the one to catch.

Writing rules for the profile:

- A checklist row earns its place when a reviewer who knows the area would look there and a newcomer would not. One
  good row per real area beats a row per folder.
- An entry in `CODEBASE.md` names the one file to copy or the one module that owns. A pattern with no example, or an
  owner with no path, is an opinion: cut it.
- A "Verify" clause states what must hold, in words a finder can check against a hunk: "a new request type has a
  case in `Router::dispatch`", not "routing is correct".
- A rule that past reviews or fix commits show was broken before goes in with the bug class its history shows.
- Point at a rule the agent instructions already state, and leave its text there. Leave out a migration that is done:
  the review judges the change, not the port.
- Write the product's own nouns, as its docs and types spell them.
- A section with nothing real to say holds "None." An empty section is honest. A padded one sends every finder
  after something that is not there.

## 5. Verify

Check the written skill, and fix what fails:

1. Run the bundled verification script from the repository root:
   `sh <this setup skill folder>/scripts/verify-profile.sh <skill folder>` It discovers all non-ignored `REVIEW.md`
   files automatically and checks mechanically that no `<!-- setup:` markers remain, every engine file and required
   `REPO.md` and `CODEBASE.md` heading exists, `Architecture lens:` names a design `SKILL.md` and `Architecture scan:`
   one a review can call, or `none`, every "Checklists" row has an existing backticked reference or `none` (and never
   points to `REVIEW.md`), every "See `<name>`" has its `### <name>` subsection under "Deep checklists", backticked
   paths resolve against tracked files (`git ls-files -- ':(glob)<pattern>'`), every "Entry points" line names a tracked
   file, `REPO.md`, `CODEBASE.md` and `REVIEW.md` files stay within size budgets, `SECURITY.md` paths do not trigger on
   nearly every recent commit, and `.github/CODEOWNERS` covers all three skills and every `REVIEW.md` when the review
   gate is installed. Fix every error it reports and review any warning.
2. Check that every command named in "Checks" runs, or shows in the repository's task runner, its `--help` or a tracked
   command table.
3. The script sees that a path exists, not that a sentence is true. For every "Verify" clause, deep-checklist bullet,
   boundary, entry point, `REVIEW.md` rule, and pattern, owner and seam in `CODEBASE.md`, open the code it names and
   confirm that it does what the sentence says. Confirm that each cited pull request merged. A sentence that claims more
   than the code does sends every finder after a defect that is not there: narrow it to what you saw. Done when each has
   a file:line you read.
4. Read each profile file once more with one test per sentence: could this stand unchanged in another repository's
   profile? When it could, cut it or sharpen it. The lines the forms shipped with and the per-language checklist
   rows are exempt.

Then offer the **replay**, and run it on a yes: it spends several subagents. Pick one merged pull request from the
last months that got review comments from a person and has 100 to 600 changed lines. Run phases 0 to 5 of the new
skill on it in PR mode, read-only, and post nothing. Compare the report with what the people said:

- A defect a person caught and the report missed: add or sharpen the checklist row that would have sent a finder
  there.
- A finding the falsifier called unreachable for want of an entry point: add the entry point.
- A finding the owner would call noise: add what excuses it to "Checks", "Useful findings" or the tenets.

## 6. Hand over

Say, in this order:

- the three skill folders, any `REVIEW.md` files authored or updated (note that newly created `REVIEW.md`
  files apply immediately in diff mode and take effect in PR mode once merged to the default branch), and each root
  agent instruction file updated in step 4 (or a note when none existed);
- what the profile holds, as counts: checklist rows, deep checklists, `REVIEW.md` files (when used), entry points,
  tenets, one-way doors, security paths, patterns, owners, seams and accepted shapes;
- that the review makes one or two refactors from the architecture scan in each of the author's own pull requests, and
  that `none` on `REPO.md`'s `Architecture scan:` line turns this off;
- each item explicitly skipped by the owner (or, in a non-blocking ask tool, any question still awaiting an answer,
  without declaring the install final), and each section that holds "None." with why;
- each rule of a replaced review skill that the new profile drops, with the reason;
- with the review gate installed, the two steps `GATE.md` leaves to the owner;
- how to run them: the review with a PR number, a path, or nothing; the architecture skill with a part of the codebase,
  or nothing. Agents find the design skill by its description.

Then offer a commit of the three skill folders (plus any authored or updated `REVIEW.md` files and updated root agent
instruction files) on a new branch, and do it only on a yes.

## Refresh

The skill folder already holds a profile. The engine moves forward and the profile keeps what people put into it.

1. Measure how stale the profile is before you change it. Run `scripts/verify-profile.sh` on the skill folder for the
   paths that match nothing, and search the code for each type, function and command the profile names (`git grep -nF`).
   Tell the owner both counts. An error about a missing engine file, an `Architecture` line or `CODEBASE.md` only says
   the engine is older than this template.
2. Copy the engine files of all three skills over the installed ones (`SKILL.md.tmpl` as `SKILL.md`), with `PROJECT`
   replaced as in step 4 and the installed frontmatter kept. Delete the code review's `DESIGN.md`: the design skill took
   its place. Show `git diff --stat`. A profile from before the architecture skills has no `CODEBASE.md`: ask the step 3
   question about any such skill the repository has, write both as on a first install, and set the two `Architecture`
   lines. When `.github/scripts/verify-review-profile.sh` exists, copy `scripts/verify-profile.sh` over it too.
3. If the repository already has the review gate installed (`.github/scripts/review-gate.sh` or
   `.github/workflows/review-gate.yml` exists), copy `gate/review-gate.sh`, `gate/review-gate-test.sh` and
   `gate/review-gate.yml` over the installed files, show their diff, and run `sh .github/scripts/review-gate-test.sh`.
4. Run the research as on a first install, with the installed profile as one more input.
5. For each profile section, and for any existing `REVIEW.md` files the repository uses (following `REVIEW-MD.md`),
   compare the evidence with the installed text. Propose an edit only for what the evidence shows: a path that no longer
   matches a file, a name that is gone or now does something else, an area with no row, a new entry point, a rule the
   history added, a section or line a newer template has and the installed file lacks. When CI has no profile check, ask
   the step 3 question about it. Hand-written tenets, human-authored `REVIEW.md` rules and owner's answers stay unless
   the evidence contradicts them; then ask. Also check the repository's existing root agent instruction file(s)
   (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md`, deduplicating symlinks) and propose adding
   the one-line `<project>-code-review` draft-to-ready requirement if missing.
6. Show the proposed edits as one diff per file. Apply them on a yes. Then run "5. Verify" and "6. Hand over".
