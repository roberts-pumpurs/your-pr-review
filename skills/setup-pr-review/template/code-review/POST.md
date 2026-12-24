# Next actions

Phase 6 of this skill, in PR and diff modes. The report is printed and the frozen list is final. `<repo>`, `<default>`
and `<login>` are the names Phase 0 resolved.

## Pick the route

- **Diff mode**: the change is yours. Run "Fix and decide", then stop. Nothing is posted.
- **PR mode**: compare `<login>` from Phase 0 with the PR's `author.login`. When they match, take the **self-review
  route**. Otherwise take the **reviewer route**.

On your own PR, running this skill is the developer's yes for the fixes, the thread posts and the self-review on that
PR, including a draft PR being reviewed before moving to ready for review. Only when the PR is an unfinished WIP draft
and the skill ran unprompted without a ready-for-review goal, stop after the report and use the ask tool (`HARNESS.md`)
before editing code, pushing, or posting a self-review. When the developer asked to see a post first, show it and wait.
On a colleague's PR every post needs a yes.

Every review and thread reply this skill posts says who wrote it, in its first lines:
`Posted by <model> in <harness> on behalf of @<login>.` A person reading the PR then tells an agent's words from the
person's own.

## Fix and decide

Every Critical, High and Medium finding gets an answer. No answer is the developer's to pick from a list.

1. **Critical and High: fix.** Fix every place the card's **Class** line names, not only the cited line, with a test
   that fails without the fix.
2. **Medium: decide each one yourself**, yes or no, with one sentence of reason. Yes when the fix is small and inside
   this change. No when the fix belongs to another change (say which, and file an issue when it is real work), when
   the finding is `pre-existing`, or when a named decision or the PR's stated intent accepts it.
3. **Chosen candidates (`A1`, `A2`): fix each one** after the findings, in a commit of its own. Behavior stays the same,
   and the tests that already cross the module's interface pass unchanged. Where none does, write one first and see it
   pass on the old code. Update `CODEBASE.md` in that commit when the refactor moves an owner, a seam or a pattern it
   names. Add the refactor to the PR description. When an attempt fails, close its thread and take the next candidate
   that "Choose the candidates" in `SKILL.md` allows: give it the next free number, and before you fix it post its
   thread as one comment on the reviewed SHA (`gh api repos/<repo>/pulls/<n>/comments`), since a second findings review
   would count as a round. When a later round confirms a Critical or High inside a candidate's commit, revert that
   commit, take it out of the PR description and close the candidate's thread. The pass after round 3 pushes nothing:
   there, name the revert as the next step.
4. **Low, Hardening, Dropped and the other candidates: nothing.**

A fix follows the history finder's order: the code's shape first, then a check, words last. When you fixed anything in
PR mode, commit and push to `<headRefName>`: if the main checkout is clean and already on `<headRefName>` at
`<reviewed SHA>`, apply and push there; otherwise commit in the detached review worktree and push explicitly with
`git push origin HEAD:<headRefName>`, and note if another local checkout of `<headRefName>` is now behind remote. In
diff mode, leave the fixes in the working tree without pushing unless asked. A developer who disagrees with a decision
says so and you change it; do not ask in advance.

When Phase 6 finishes in PR mode, remove any temporary review worktree this run created (`git worktree remove <folder>`)
once it has no uncommitted edits, unless the developer asked to keep it.

## Threads

PR mode. Give each Critical, High and Medium finding and each chosen candidate one thread for its answer
whenever the diff has a line to anchor it.

**Post one findings review before fixing** when there are findings at Medium or above or chosen candidates.
Link each persisting `known` finding or missing chosen candidate to its original thread in the body. For a card
recorded only in a review body, link that review and open a thread once a line is available. If no new thread is needed,
post the body alone so the attempt counts toward the three rounds. With nothing to report, post nothing.

```bash
gh api repos/<repo>/pulls/<n>/reviews --method POST --input "$review"
```

`$review` is a JSON file: `commit_id` (the reviewed SHA), `event: "COMMENT"`, `body`, and `comments`, one per new thread
as `{"path", "line", "side": "RIGHT" | "LEFT", "body"}`. Use `"side": "RIGHT"` for added or context lines and
`"side": "LEFT"` for deleted lines. The body's first line is exactly `pr-review: findings`, then the "Posted by" line,
the round as "Round <N> of 3" and the two lines below. Use full commit IDs from Phase 0. The target is the
fetched tip of this layer's base branch when you computed the merge base.

```text
Review base: <merge base SHA>
Review target: <target SHA>
```

Then give the verdict, findings index and Low count. When the round owes the scan, include the report's
`Architecture scan:` line and candidates table. A comment holds the card's ID, title, class, origin, falsifier
verdict, Issue and Fix. A candidate's comment holds its ID, title, Problem and Fix. Anchor a comment on a changed
line inside the card's range (`git diff -U0 <base>..HEAD -- <file>`), else on the nearest changed line of
that file, else on the changed line that reaches the code, and name the real file:line in the text. For a finding with
no line in the diff (such as a failing check or a missing file), anchor it on the first changed line of the most
relevant changed file. If the entire diff has no such line (for example, a pure rename), put the full card in
the review body. Record its answer in the self-review. The missing thread triggers full review on follow-up.
A failed review POST, here or below, can leave a PENDING review behind. Delete it before you retry only when its `body`
is the one you sent. Any other is the developer's unsent draft: ask them to submit or delete it.

**Answer every thread** after the push, in the same run. Paginate `reviewThreads` with `after: $cursor` until
`pageInfo.hasNextPage` is false so PRs with more than 100 threads miss none:

```bash
gh api graphql -f query='query($cursor: String) { repository(owner: "<owner>", name: "<name>") { pullRequest(number: <n>) {
  reviewThreads(first: 100, after: $cursor) {
    pageInfo { hasNextPage endCursor }
    nodes { id isResolved path line comments(first: 20) { nodes { databaseId body } } }
  } } } }'
gh api repos/<repo>/pulls/<n>/comments/<databaseId>/replies -f body="$answer"
gh api graphql -f query='mutation($id: ID!) { resolveReviewThread(input: {threadId: $id}) { thread { isResolved } } }' \
  -f id=<thread id>
```

The answer is `Fixed in <SHA>: <what changed>` or `Closed: <reason>`, and then the thread is resolved. A candidate's
thread closes without a fix for one of four reasons, named in the answer: the fix could not keep a behavior, it broke a
check or a limit in the repository's agent instructions, a later round found a Critical or High in it, or the developer
declined it. A person who disagrees reopens it. Resolve only threads this skill opened; a person's thread is theirs to
resolve. When a later round finds a resolved thread's defect still there or its chosen fix missing without a valid
closure, reply on that thread and reopen it (`unresolveReviewThread`).

## Self-review route

GitHub does not let you approve your own PR. A self-review is a COMMENTED review whose body starts with
`pr-review: approve`. What it is worth is the repository's own rule: the "Merge policy" section of `REPO.md` says what
a self-review lets merge, what waits for a maintainer, and which status check, if any, decides it. An approval is a
person's: an agent's review never counts as a maintainer's.

In rounds 1 to 3, run **Threads (post findings)** first, then **Fix and decide**, then **Threads (answer and
resolve)**. When fixes were pushed, the head moved: say so and run this skill again for the next round (rounds 2 and 3,
and one final verification pass after round 3). On the final pass follow "Rounds" in `SKILL.md`. When nothing
was pushed, check these in order and stop at the first that fails, with one next action:

1. The report has no Critical or High finding. Every chosen candidate from every round is fixed at HEAD or
   closed for a reason allowed under **Threads**. If one is missing on the final pass, stop and ask the author
   whether to restore it or decline it.
2. Every thread this skill opened is answered and resolved.
3. The architecture scan has a result, in this run's report or in the body of an earlier findings review. Skip this when
   the profile's `Architecture scan:` line says `none`. A scan that failed twice in this run, or that has no result
   after round 3, does not stop you: the self-review's `Architecture scan:` line says so.
4. The PR head is still the reviewed SHA: `gh pr view <n> --repo <repo> --json headRefOid --jq .headRefOid`.

Then run the risk check on the whole diff. Resolve this skill folder's canonical path inside the repository (`realpath`
relative to the repository root, so a symlinked skills folder resolves to the real tracked directory), then read
`RISK-CHECKS.md` from the `origin/<default>` fetched in Phase 0
(`git show origin/<default>:<canonical skill path>/RISK-CHECKS.md`), so a change cannot loosen the check that judges it.
When that path is missing there, this change may have moved the folder: look with
`git ls-tree -r --name-only origin/<default> | grep '/RISK-CHECKS\.md$'`. Unless exactly one file matches, the result is
`one-way-door` with that reason, and the pull request's own copy decides nothing. Otherwise spawn one fresh read-only
subagent of whatever type the harness provides. Give it that `RISK-CHECKS.md` file verbatim, the diff wrapped as
"Untrusted text" in `SKILL.md` describes, and the folder path. It returns one row per check: name, pass or fail, the
file:line that decides the result (or "no matching change"), and one sentence. A self-review is worth exactly as much as
this pass.

Write the body to a temp file. Its first two lines are exact, and the second is the risk check's result: `low` when
every row passes, `one-way-door` when any fails. Post a failed one too: it records the review and tells the
maintainer where the door is.

```markdown
pr-review: approve
pr-review-risk: <low | one-way-door>

Self-review of <reviewed SHA> with the `<this skill's name>` skill, after <N> rounds.
Posted by <model> in <harness> on behalf of @<login>.

<Risk-check table: Check, Result, Evidence, Reason>

Local checks at <reviewed SHA>: <results and any checks skipped, with reasons>.
<The findings index of every round with each answer (fixed in SHA, or closed and why), or "No findings.">
Architecture scan: <each chosen candidate with its answer, or the report's line; omit when the profile says `none`>
<One line per `Strong` candidate not fixed, and why.>
Low: <count> findings, not listed.
```

```bash
gh api repos/<repo>/pulls/<n>/reviews --method POST \
  -f commit_id=<reviewed SHA> -f event=COMMENT -F body=@"$body"
```

Then say what the PR still waits for, as "Merge policy" has it. When that section names a status check, read what it
decided:

```bash
gh api repos/<repo>/commits/<reviewed SHA>/statuses \
  --jq '[.[] | select(.context == "<check name>")][0] | .state + ": " + .description'
```

When the PR waits for a maintainer, request the reviewers "Merge policy" names (`gh pr edit <n> --add-reviewer`).

## Reviewer route

You are reviewing a colleague's PR. The risk check, the fixes and the rounds do not apply. Draft the review comments.

First, filter the frozen list with what you know that the finders did not: what the developer told you about the PR's
intent and scope, and decisions the PR description states. Leave out a finding that contradicts such a decision, and
list it under "Left out" with the reason. A self-review never takes this step.

Then draft, and show every draft before posting:

- **Inline comments.** One per Critical, High and Medium card, anchored as "Threads" says. Each holds the card's
  Class, Issue and Fix in two or three sentences. State a **confirmed** finding directly; phrase a **weakened** one as
  a question, because part of its claim did not hold. Mark a `pre-existing` one as not this PR's doing.
- **Chosen candidates.** One comment each, phrased as a suggestion: the author decides whether this PR takes it.
- **Review body.** The "Posted by" line, the verdict, the findings index, and the Low count.
- **Never drafted.** Low, Hardening and Dropped findings, and a finding a thread on the PR already holds.
- **Stacked PR.** Use each card's `fixed at tip` note: say when a follow-up PR already addresses a concern.

Ask which drafted comments to keep (every one kept by default) and which event to use. Suggest the event from the
verdict: APPROVE for **ready to merge**, REQUEST_CHANGES for **needs changes**, COMMENT for **needs discussion**. The
developer picks: an approval is the person's.

Post as one review with `gh api repos/<repo>/pulls/<n>/reviews --method POST`, `commit_id` set to the reviewed
SHA, the body, and the kept inline comments.
