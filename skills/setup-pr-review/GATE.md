# The review gate

Optional, and off unless the owner says yes in step 3 of `SKILL.md`. It needs two people with write access: one
authors, the other is the maintainer. Without it a self-review is a record. With it, a
status check named `Review gate` reads the self-review's two first lines and decides what a pull request waits for:

- **success** when a maintainer approved, or when the author's latest self-review holds `pr-review-risk: low` and no
  changed path is in `.github/CODEOWNERS`;
- **pending** otherwise, with what it waits for: no review, a path in CODEOWNERS, a self-review that names a
  one-way door, or a base that is neither the default branch nor a stack down to it;
- **failure** while a maintainer's latest review requests changes.

A maintainer is a person with write access who is not the author. The author needs write access too. The workflow
triggers on `pull_request_target` and `pull_request_review`, so GitHub runs the default branch's copy of the workflow,
script, and `.github/CODEOWNERS`, and never checks out the pull request's code. A pull request cannot loosen the
workflow, script, or list that judges it. A missing or unreadable `.github/CODEOWNERS` fails closed and waits for a
maintainer. No workflow approves a pull request.

A review counts on whichever commit of the pull request it names, so rebases and stack syncs keep it, while changed
paths are always re-checked against CODEOWNERS at HEAD. This means a push after a self-review to a non-CODEOWNERS path
keeps the earlier low-risk self-review unless a new self-review is posted. Tell the owner about this tradeoff when they
opt in.

## Install

`gate/` in this skill folder holds three files. Copy them unchanged:

| From | To |
|---|---|
| `gate/review-gate.sh` | `.github/scripts/review-gate.sh` |
| `gate/review-gate-test.sh` | `.github/scripts/review-gate-test.sh` |
| `gate/review-gate.yml` | `.github/workflows/review-gate.yml` |

Then:

1. **CODEOWNERS.** The gate needs `.github/CODEOWNERS`. It lists the paths where nearly every change is a one-way door,
   each block with a comment that says why, owned by the maintainers the owner named. Take the paths from the security
   and one-way-doors research, and show the list to the owner before you write it. It always holds `/.github/`, the
   skill folder (plus any symlink to it in another skills folder), and each root or subfolder `REVIEW.md` file the
   repository uses, listed explicitly by path (such as `/REVIEW.md` or `/bot/REVIEW.md`, not `**/REVIEW.md`). It also
   holds the folders of the two architecture skills `REPO.md` names. A change to the gate, to this list, to `REVIEW.md`,
   to those skills or to the risk check needs a person. With an existing file, propose the missing lines as a diff. The
   gate reads four forms: `*` alone, `/a/folder/`, `/a/file`, and one `*` in a file name. Any other form makes it count
   every path as listed.
2. **Run the test**: `sh .github/scripts/review-gate-test.sh`. It prints nothing and exits 0 when the script decides
   every case right, the CODEOWNERS file holds only forms the gate reads, and every path it names exists.
3. **Put the test in CI.** Add one step that runs it to a workflow that runs on every pull request, in the
   repository's own style.
4. **Merge policy.** Write the rule above into the "Merge policy" section of `REPO.md`, with `Review gate` as the
   status check and the maintainers as the reviewers to request. Say in `RISK-CHECKS.md` that CODEOWNERS already
   sends its paths to a maintainer.

## What the owner does

Tell the owner these two steps in the handover. They are an admin's, and this skill does not take them:

- The gate decides nothing until its files are on the default branch. Until then the status says so and passes.
- The status is advice until the default branch's ruleset lists `Review gate` as a required status check. With a
  required approval also in the ruleset, every pull request still needs a person. The owner chooses which rule
  holds.

A pull request from a fork gets a `pending` status from `pull_request_target` and waits for a maintainer.
