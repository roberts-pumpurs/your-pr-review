---
name: setup-pr-review
description: Install a code review skill tailored to this repository, named <project>-code-review, or refresh the one it has.
disable-model-invocation: true
---

# Set up PR review

Install a review skill into this repository and write its **profile** from evidence. The installed skill is named
`<project>-code-review`, so it clashes with no skill a user or a harness already has. `<project>` is the
repository's name in lower case, with each run of characters outside `a-z0-9` as one hyphen: `acme.io` gives
`acme-io-code-review`.

`template/` in this skill folder holds the skill in two parts:

- The **engine**, `SKILL.md`, `POST.md` and `HARNESS.md`: the review pipeline. It is the same in every repository. Copy it and
  leave it as it is.
- The **profile**, `REPO.md`, `PRODUCT.md`, `SECURITY.md` and `RISK-CHECKS.md`: what a reviewer who knows this
  repository knows. Each file is a form whose `<!-- setup: -->` comments say what belongs in each section. You fill
  it.

A profile is worth what its evidence is worth. Every path, type, command and rule you write into it exists in this
repository, and you have seen it. A line that would be true of any repository tells a finder nothing: cut it, or
name what makes it this repository's.

This skill asks the owner questions and starts subagents. Read `template/HARNESS.md` in this skill folder once per
session before step 1: it names the tool for each in your harness, and the rules for a question.

## 1. Survey

Run from the repository's root.

1. Resolve `<repo>` (`gh repo view --json nameWithOwner --jq .nameWithOwner`) and `<default>`
   (`--json defaultBranchRef --jq .defaultBranchRef.name`). Without a GitHub remote, stop and say so: the skill
   posts through `gh`.
2. Pick the skill folder. Use the skills folder the repository already has (`.claude/skills/`, `.agents/skills/`);
   with none, create `.claude/skills/`. When both exist, the skill lives where most of the real skill folders are, and
   the other holds a relative symlink to it. The folder's name is the skill's name, `<project>-code-review`.
3. Pick the mode. A skill folder that holds a `REPO.md` means **refresh**: read "Refresh" below first. No folder of
   that name means a **first install**. A folder of that name without a `REPO.md` is somebody's hand-written review
   skill: read its files as one more input to the research, and show the owner a diff before you write over any of
   them.
4. Look for a review rule already in force: `git grep -nE 'review: approve|risk: (low|one-way)'`, and any workflow
   or script that reads review bodies or posts a status. This skill's self-review opens with `pr-review: approve`
   and `pr-review-risk:`. A rule that reads other words is a conflict for step 3.
5. Size the research: `git ls-files | wc -l` and the languages by extension. Under about 300 tracked files, do the
   research yourself in one pass. Above that, run each pass of `RESEARCH.md` as one read-only subagent, all at once.

## 2. Research

Read `RESEARCH.md` in this skill folder and run its passes. Each pass returns an evidence list for the profile
sections it feeds: one line per fact, with the file:line, or the command and what it printed.

Done when every section of the four profile files has evidence or the words "none found", and every claim taken
from a doc was checked against the code it describes. Docs go stale; the code and the history do not.

## 3. Ask the owner

Some of the profile is the owner's to state, and no file holds it. Show what the research drafted in the
conversation, then ask every item below through the ask tool, as `HARNESS.md` says. A question printed as prose does
not count as asked. This step collects what the owner knows, so each question offers the research's own candidates
to pick from and says what to add in free text.

- **What reviews miss.** Which of these past breakages should a review have caught, and which changes would the
  owner never let an agent merge alone? Offer the worst bug classes and one-way doors the research found as the
  candidates. The owner may pick several, or all. The answers become checklist clauses, "Critical here" lines and
  one-way doors.
- **Tenets.** The drafted list for `PRODUCT.md`, each with its source. Which are wrong, and which are missing?
- **Out of scope.** What should a review never judge: strategy, a platform choice, release timing?
- **Merge policy.** What should a self-review let merge, what always waits for a maintainer, and whom to request?
  State what the branch rules and CODEOWNERS enforce today, so the owner answers against facts.
- **Conflicts.** Each place where the research found two sources that disagree. Which is right?
- **The review gate.** Offer it only when two or more people have write access
  (`gh api repos/<repo>/collaborators --jq '[.[] | select(.permissions.push)] | length'`): the gate's maintainer is a
  person with write access who is not the author, and with one person a risky change would wait for nobody. Then
  say so in one line and do not ask. Otherwise ask: should CI decide merges from the self-review? It is off unless
  the owner says yes. In one sentence: a status check lets a low-risk change merge on the author's self-review and
  holds a risky one for a maintainer. When the survey found a rule already in force, ask instead which side moves: that rule's words, or
  nothing, with the self-review then worth a record.

Write an unanswered item from the evidence alone and mark it in the handover.

## 4. Write

1. Copy `template/SKILL.md`, `template/POST.md` and `template/HARNESS.md` into the skill folder, unchanged but for the
   frontmatter of `SKILL.md`: put the skill's name in `name:` and the project's name for `PROJECT` in `description:`.
2. Fill the four profile files from the evidence and the owner's answers, section by section, as each `setup:`
   comment says. Then delete every `setup:` comment.
3. Only when the owner said yes to the review gate: read `GATE.md` in this skill folder and follow it.

Writing rules for the profile:

- A checklist row earns its place when a reviewer who knows the area would look there and a newcomer would not. One
  good row per real area beats a row per folder.
- A "Verify" clause states what must hold, in words a finder can check against a hunk: "a new request type has a
  case in `Router::dispatch`", not "routing is correct".
- A rule that past reviews or fix commits show was broken before goes in with the bug class its history shows.
- Write the product's own nouns, as its docs and types spell them.
- A section with nothing real to say holds "None." An empty section is honest. A padded one sends every finder
  after something that is not there.

## 5. Verify

Check the written skill, and fix what fails:

1. `grep -rn 'setup:' <skill folder>` prints nothing.
2. Every path and glob in the four profile files is written in full from the root and matches a file that exists:
   `git ls-files -- ':(glob)<pattern>' | head -1` prints a line, and that file is on disk. Every command they name
   runs, or shows in the repository's task runner, its `--help` or a tracked command table.
3. Every "Checklists" row has a reference that exists or says "none", and every "See <name>" has its subsection.
4. Every "Entry points" line names a file where the chain starts, and each kind of entry the research found has a
   line.
5. Read each profile file once more with one test per sentence: could this stand unchanged in another repository's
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

- the skill folder and the files in it;
- what the profile holds, as counts: checklist rows, deep checklists, entry points, tenets, one-way doors, security
  paths;
- each item written without the owner's answer, and each section that holds "None." with why;
- with the review gate installed, the two steps `GATE.md` leaves to the owner;
- how to run it: the skill's name with a PR number, a path, or nothing.

Then offer two things, and do each only on a yes: one line in the repository's `AGENTS.md` or `CLAUDE.md` that sends
an agent to the skill after it opens a pull request; and a commit of the skill folder on a new branch.

## Refresh

The skill folder already holds a profile. The engine moves forward and the profile keeps what people put into it.

1. Copy `template/SKILL.md`, `template/POST.md` and `template/HARNESS.md` over the installed ones, keeping the installed `name:` and
   `description:` lines. Show `git diff --stat` for the three files.
2. Run the research as on a first install, with the installed profile as one more input.
3. For each profile section, compare the evidence with the installed text. Propose an edit only for what the
   evidence shows: a path that no longer matches a file, an area with no row, a new entry point, a rule the history
   added, a section a newer template has and the installed file lacks. Hand-written tenets and owner's answers stay
   unless the evidence contradicts them; then ask.
4. Show the proposed edits as one diff per file. Apply them on a yes. Then run "5. Verify".
