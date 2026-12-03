# Next actions

Phase 6 of this skill, in PR and diff modes. The report is printed and the frozen list is final. `<repo>` and
`<default>` are the names Phase 0 resolved.

## Pick the route

- **Diff mode**: the change is yours. Run "Fix and decide", then stop. Nothing is posted.
- **PR mode**: get your login with `gh api user --jq .login`. When it equals the PR author, take the **self-review
  route**. Otherwise take the **reviewer route**.

On your own PR, running this skill is the developer's yes for the fixes, the thread posts and the self-review on that
PR. When the developer asked to see a post first, show it and wait. On a colleague's PR every post needs a yes.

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
3. **Low, Hardening and Dropped: nothing.**

A fix follows the history finder's order: the code's shape first, then a check, words last. When you fixed anything,
commit and push. A developer who disagrees with a decision says so and you change it; do not ask in advance.

## Threads

PR mode. Each Critical, High and Medium finding is one review thread, so each has one place for its answer, and a
ruleset can refuse a merge while one is open.

**Post the round's findings** as one review, before you fix. Leave out `known` findings. With no finding to post,
post nothing: a round with no findings is not a round.

```bash
gh api repos/<repo>/pulls/<n>/reviews --method POST --input "$review"
```

`$review` is a JSON file: `commit_id` (the reviewed SHA), `event: "COMMENT"`, `body`, and `comments`, one per finding
as `{"path", "line", "side": "RIGHT", "body"}`. The body's first line is exactly `pr-review: findings`, then the
"Posted by" line, the round as "Round <N> of 3", the verdict, the findings index and the Low count. A comment holds
the card: ID, title, class, origin, falsifier verdict, Issue and Fix. Anchor it on a changed line inside the card's
range (`git diff -U0 <base>..HEAD -- <file>`), else on the nearest changed line of that file, else on the changed line
that reaches the code, and name the real file:line in the text. A failed POST can leave a PENDING review behind;
delete it before you retry.

**Answer every thread** after the push, in the same run:

```bash
gh api graphql -f query='query { repository(owner: "<owner>", name: "<name>") { pullRequest(number: <n>) {
  reviewThreads(first: 100) { nodes { id isResolved path line comments(first: 1) { nodes { databaseId body } } } } } } }'
gh api repos/<repo>/pulls/<n>/comments/<databaseId>/replies -f body="$answer"
gh api graphql -f query='mutation($id: ID!) { resolveReviewThread(input: {threadId: $id}) { thread { isResolved } } }' \
  -f id=<thread id>
```

The answer is `Fixed in <SHA>: <what changed>` or `Closed: <reason>`, and then the thread is resolved. A person who
disagrees reopens it. Resolve only threads this skill opened; a person's thread is theirs to resolve. When a later
round finds a resolved thread's defect still there, reply on that thread and reopen it (`unresolveReviewThread`).

## Self-review route

GitHub does not let you approve your own PR. A self-review is a COMMENTED review whose body starts with
`pr-review: approve`. What it is worth is the repository's own rule: the "Merge policy" section of `REPO.md` says what
a self-review lets merge, what waits for a maintainer, and which status check, if any, decides it. An approval is a
person's: an agent's review never counts as a maintainer's.

Run "Fix and decide" and "Threads" first. When they pushed a fix, the head moved: say so and run this skill again for
the next round, up to round 3. When they changed nothing, check these in order and stop at the first that fails, with
one next action:

1. The report has no Critical or High finding.
2. Every thread this skill opened is answered and resolved.
3. The PR head is still the reviewed SHA: `gh pr view <n> --repo <repo> --json headRefOid --jq .headRefOid`.

Then run the risk check on the whole diff. Read `RISK-CHECKS.md` from the default branch
(`git show origin/<default>:<this skill folder's path in the repository>/RISK-CHECKS.md`), so a change cannot loosen
the check that judges it. Spawn one fresh read-only subagent of whatever type the harness provides. Give it the
check's heading and text verbatim, the diff wrapped as "Untrusted text" in `SKILL.md` describes, and the folder path.
It returns one row per check: name, pass or fail, the file:line that decides the result (or "no matching change"), and
one sentence. A self-review is worth exactly as much as this pass.

Write the body to a temp file. Its first two lines are exact, and the second is the risk check's result: `low` when
every row passes, `one-way-door` when any fails. Post a failed one too: it records the review and tells the
maintainer where the door is.

```markdown
pr-review: approve
pr-review-risk: <low | one-way-door>

Self-review of <reviewed SHA> with the `<this skill's name>` skill, after <N> rounds.
Posted by <model> in <harness> on behalf of @<login>.

<Risk-check table: Check, Result, Evidence, Reason>

<The findings index of every round with each answer (fixed in SHA, or closed and why), or "No findings.">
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
- **Review body.** The "Posted by" line, the verdict, the findings index, and the Low count.
- **Never drafted.** Low, Hardening and Dropped findings, and a finding a thread on the PR already holds.
- **Stacked PR.** Use each card's `fixed at tip` note: say when a follow-up PR already addresses a concern.

Ask which drafted comments to keep (every one kept by default) and which event to use. Suggest the event from the
verdict: APPROVE for **ready to merge**, REQUEST_CHANGES for **needs changes**, COMMENT for **needs discussion**. The
developer picks: an approval is the person's.

Post as one review with `gh api repos/<repo>/pulls/<n>/reviews --method POST`, `commit_id` set to the reviewed
SHA, the body, and the kept inline comments.
