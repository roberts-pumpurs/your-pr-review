# Risk check

<!-- setup: The risk-check subagent receives this file verbatim. Fill "One-way door" from this repository, then
delete every `setup:` comment. -->

The check that sets a self-review's risk line. It applies only when you review your own PR; a review of a
colleague's PR skips it. The skill reads this file from the default branch, so a change cannot loosen the check that
judges it.

The review already catches breakage: a confirmed Critical or High finding is fixed before a self-review. This check
catches what findings cannot: a correct change whose harm a revert would not undo. Every row passing is
`pr-review-risk: low` in the self-review. Any row failing is `pr-review-risk: one-way-door`, and the PR waits for a
maintainer.

<!-- setup: When the repository has a CODEOWNERS file or a ruleset that already sends some paths to a maintainer, say
so here in one paragraph, so this check concentrates on the mixed paths that list leaves out. -->

## One-way door

Fail when reverting the merged change would not undo its effect on users:

<!-- setup: Three to seven bullets, one per door this product has, each naming the real paths, formats or commands.
Keep those that apply:
- stored data written in a form released versions cannot read back: a schema, a migration, a file or wire format, a
  dropped reader;
- anything written onto users' machines or into other systems that stays after a revert: config files, installed
  hooks, sent messages, charges, published packages;
- a public API or contract outside callers already build on;
- a permission, a role, a key or a default that widens what the product or a user may do;
- a secret or a user's data reaching a new place: a log, a record, a page, a remote host;
- the install, update and release path. -->

Pass anything a revert or a fix repairs: bug fixes, refactors, internal tools, tests, docs. On a fail, name the
change and why a revert does not undo it, in one sentence.
