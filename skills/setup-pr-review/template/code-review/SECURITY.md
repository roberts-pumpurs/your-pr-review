# Security finder

<!-- setup: A finder receives this file verbatim. Fill both sections from this repository, then delete every
`setup:` comment. -->

One finder for the whole diff, added when the diff touches a path below. The other finders ask whether the code is
right. Ask one other question of every hunk: **what can run, read, widen or sign after this change that could not
before**, and who can make it happen. Report in the finders' format; a finding names the actor, the step they take
and what they gain.

## Paths that add this finder

<!-- setup: One list of globs, each matching a tracked file: CI workflows and the scripts they run; release, signing and
packaging; install and update scripts; authentication, authorization, session and permission code; anything that reads a
secret; code that runs a shell or a subprocess with outside input; parsers of untrusted input; CODEOWNERS and the branch
rules. For each rule about who may do what, follow one real request from its entry point to the answer, and list every
file on the way that can change the answer: the file with the rule's name is rarely the only one. Name files, not their
whole folder: a glob most pull requests touch adds this finder to every review. Target under 15 specific globs, and
check with `verify-profile.sh` that they trigger on a minority of recent PRs unless the whole repository is
security-critical. Keep the two closing items. -->

This skill's own folder, the folders of the two architecture skills `REPO.md`'s "References" names, any `REVIEW.md`
file, and any dependency change: one added, removed or moved to another version, or a pinned action. A version bump of
this repository's own packages is not one.

## What to trace

<!-- setup: Three to six bullets, each opening with a bold label, each naming this repository's real files, secrets,
roles and commands. Keep those that apply, and keep "The review itself":
- **Secrets.** Where each token, key and credential is read, and every place its value can reach after the change:
  a log, a stored record, a page, an error text, a remote host, a workflow's output. A workflow's secrets and its
  `permissions`: which jobs hold them, on which trigger, from which ref, and whether code from a pull request runs
  beside them.
- **Who may do what.** The roles or grants of this product, where each is checked, and who can widen one.
- **What runs, with whose input.** Every command the product, an installer or a hook executes, and whether input
  from outside reaches a shell, a query or a path as anything but data.
- **Release and dependencies.** Which ref a release builds from, who can create or move it, where the signing key is
  used, what is verified before anything is unpacked. For a new or changed dependency: its pin, its source, what its
  build script runs. -->

- **The review itself.** A change to the merge policy, CODEOWNERS, the risk check, any `REVIEW.md` file or this
  skill: say what a later PR could merge with it that it could not before.

<!-- setup: Close with one "Out of scope:" line: the risks the owner accepts, each with the decision record or doc
that accepts it. Leave the line out when there are none. -->
