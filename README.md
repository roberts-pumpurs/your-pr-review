<img src="assets/icon.svg" width="64" height="64" alt="">

# your-pr-review

[![skills.sh](https://skills.sh/b/roberts-pumpurs/your-pr-review)](https://skills.sh/roberts-pumpurs/your-pr-review)

A pull request review skill for coding agents, and the skill that tailors it to your repository.

A generic review finds generic bugs. The review a maintainer gives is better because the maintainer knows where the
seams are, which formats old versions still read, what broke last spring and what the product refuses to do.
`setup-pr-review` reads your code, your history and your past reviews, asks you what no file says, and writes that
knowledge down as a profile. The skill it installs, `<project>-code-review`, then reviews every change against it.

Part of that knowledge is a design map: which module owns what, which patterns to copy, where the seams are and which odd
shapes are on purpose. It goes into a second skill, `<project>-codebase-design`, which agents also read before they write
code. A third, `<project>-improve-codebase-architecture`, uses the map to find refactors worth making.

## Use

1. Install `setup-pr-review` where your agent finds skills:

   ```sh
   npx skills add roberts-pumpurs/your-pr-review
   ```

   Or copy it by hand, for one user or one repository:

   ```sh
   git clone https://github.com/roberts-pumpurs/your-pr-review
   cp -R your-pr-review/skills/setup-pr-review ~/.claude/skills/
   ```

2. In your repository, run `/setup-pr-review`. It researches, asks you what no file says and writes the three skills
   into the repository's skills folder.
3. Run `/<project>-code-review 123` for a pull request, or give it paths for code as it is, or let your agent run it after
   it opens a pull request.
4. Run `/<project>-improve-codebase-architecture` to scan a part of the codebase, or all of it. It writes an HTML report
   and works through the candidate you pick.
5. Run `/setup-pr-review` again when the repository has moved. It updates the engine and proposes profile edits as a
   diff.

All of them need `git`. Pull request mode and the review gate also need an authenticated `gh`.

## What the review does

- One finder per file group reads the change with the checklists its paths trigger and any root or parent-folder
  `REVIEW.md` files read from the default branch. Larger diffs add a history finder and a product finder. Sensitive
  paths add a security finder.
- Once per pull request, an architecture scan looks for refactors near the change that would put scattered complexity
  behind one interface. The best one or two that hold up are made in the same pull request, each in its own commit with
  its tests unchanged. A line in the profile turns the scan off.
- Every finder for a file group reads the design map, and reports a second owner for a rule, a pattern the code is
  leaving behind, a new dependency cycle, or a map the change makes untrue.
- A falsifier with a clean context tries to disprove every finding that could be Medium or worse, and every strong
  refactor. A finding needs a path from a production entry point to the cited line. No path, no finding.
- Severity follows from the falsifier's verdict by rule. Style and naming never reach the report.
- On your own pull request it fixes each Critical and High finding, decides each Medium, answers every thread and
  posts a self-review with a risk line. On a colleague's it drafts comments and waits for your yes.
- Each push of fixes gets another round, over what changed since the last one. After a rebase it compares the old
  patches with the new ones. The finders of a later round never see the earlier findings. The review checks each
  promised fix at the new head after they finish.
- Three rounds are the limit. When a Critical or High finding is still open after them, the review recommends another
  design or a split, and asks you.

## Layout

```text
skills/setup-pr-review/
  SKILL.md           the setup steps
  RESEARCH.md        the seven research passes
  REVIEW-MD.md       optional root and subfolder REVIEW.md forms and rules
  GATE.md            the optional review gate, and how to install it
  gate/              the gate's workflow, script and test
  scripts/           verify-profile.sh, which checks markers, paths, headings and budgets, and its test
  template/          the installed skills, one folder each
    code-review/                       <project>-code-review
      SKILL.md.tmpl    engine: the pipeline, installed as SKILL.md
      FOLLOW-UP.md     engine: what rounds after the first read, and how they check earlier fixes
      POST.md          engine: fixes, threads, self-review, reviewer drafts
      HARNESS.md       engine: which tool asks, starts a subagent or runs in the background, per harness
      REPO.md          profile: checks, units, boundaries, checklists, entry points, merge policy
      PRODUCT.md       profile: tenets and the product questions
      SECURITY.md      profile: sensitive paths and what to trace
      RISK-CHECKS.md   profile: the one-way doors
    codebase-design/                   <project>-codebase-design
      SKILL.md.tmpl    engine: the vocabulary and principles of deep modules
      CODEBASE.md      profile: modules, where things go, patterns, owners, seams, accepted shapes
      DEEPENING.md     engine: merging shallow modules, by kind of dependency
      DESIGN-IT-TWICE.md  engine: comparing several interfaces
    improve-codebase-architecture/     <project>-improve-codebase-architecture
      SKILL.md.tmpl    engine: the scan, for a person or for the review
      HTML-REPORT.md   engine: the report's layout and drawings
```

The engine holds no repository's names. It resolves the repository and its default branch with `gh` at run time and
cites the profile's sections by heading. So an engine update is a file copy, and a profile is plain markdown you can
edit by hand.

The templates sit inside the setup skill as `SKILL.md.tmpl` for two reasons. Installed on their own, they have an empty
profile, and the `.tmpl` suffix keeps recursive skill loaders from registering them unconfigured.

A profile goes stale when a path it names is renamed: the checklist stops triggering and nothing says so. Setup offers
to run `verify-profile.sh` in your CI, so the pull request that moves the file fails until the profile follows.

## The self-review and your merge rules

The self-review is a COMMENTED review whose first lines are `pr-review: approve` and `pr-review-risk: low` or
`pr-review-risk: one-way-door`. By itself it is a record.

`setup-pr-review` asks whether you want the **review gate**, and installs nothing for it unless you say yes. The
gate is one workflow and one shell script with its test. It posts a `Review gate` status on each pull request:
success when a maintainer approved, or when the author's self-review says low risk and no changed path is in
CODEOWNERS; pending while a risky change waits for a maintainer. It triggers on `pull_request_target` and
`pull_request_review` and checks out only the default branch, so a pull request cannot loosen the workflow, script or
CODEOWNERS list that judges it. It binds only after an admin makes the status a required check.

## License

MIT. See `LICENSE`. The two architecture skills are adapted from Matt Pocock's
[skills](https://github.com/mattpocock/skills), also MIT. Their folders carry that license.
