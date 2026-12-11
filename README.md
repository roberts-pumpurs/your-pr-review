<img src="assets/icon.svg" width="64" height="64" alt="">

# your-pr-review

[![skills.sh](https://skills.sh/b/roberts-pumpurs/your-pr-review)](https://skills.sh/roberts-pumpurs/your-pr-review)

A pull request review skill for coding agents, and the skill that tailors it to your repository.

A generic review finds generic bugs. The review a maintainer gives is better because the maintainer knows where the
seams are, which formats old versions still read, what broke last spring and what the product refuses to do.
`setup-pr-review` reads your code, your history and your past reviews, asks you what no file says, and writes that
knowledge down as a profile. The skill it installs, `<project>-code-review`, then reviews every change against it.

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

2. In your repository, run `/setup-pr-review`. It researches, asks you what no file says and writes a
   `<project>-code-review` skill into the repository's skills folder.
3. Run `/<project>-code-review 123` for a pull request, or give it paths for code as it is, or let your agent run it after
   it opens a pull request.
4. Run `/setup-pr-review` again when the repository has moved. It updates the engine and proposes profile edits as a
   diff.

Both skills need `git`. Pull request mode and the review gate also need an authenticated `gh`.

## What the review does

- One finder per file group reads the change with the checklists its paths trigger and any root or parent-folder
  `REVIEW.md` files read from the default branch. Larger diffs add a history finder and a product finder. Sensitive
  paths add a security finder.
- A falsifier with a clean context tries to disprove every finding. It must trace a path from a production entry
  point to the cited line. No path, no finding.
- Severity follows from the falsifier's verdict by rule. Style and naming never reach the report.
- On your own pull request it fixes each Critical and High finding, decides each Medium, answers every thread and
  posts a self-review with a risk line. On a colleague's it drafts comments and waits for your yes.
- Three rounds are the limit.

## Layout

```text
skills/setup-pr-review/
  SKILL.md           the setup steps
  RESEARCH.md        the six research passes
  REVIEW-MD.md       optional root and subfolder REVIEW.md forms and rules
  GATE.md            the optional review gate, and how to install it
  gate/              the gate's workflow, script and test
  scripts/           verify-profile.sh: checks markers, paths, headings and budgets
  template/          the installed skill, <project>-code-review
    SKILL.md.tmpl    engine: the pipeline, installed as SKILL.md
    POST.md          engine: fixes, threads, self-review, reviewer drafts
    HARNESS.md       engine: which tool asks, starts a subagent or runs in the background, per harness
    DESIGN.md        engine: default deep-module architecture rubric when the repository has no design skill
    REPO.md          profile: checks, units, boundaries, checklists, entry points, merge policy
    PRODUCT.md       profile: tenets and the product questions
    SECURITY.md      profile: sensitive paths and what to trace
    RISK-CHECKS.md   profile: the one-way doors
```

The engine holds no repository's names. It resolves the repository and its default branch with `gh` at run time and
cites the profile's sections by heading. So an engine update is a file copy, and a profile is plain markdown you can
edit by hand.

The template sits inside the setup skill as `SKILL.md.tmpl` for two reasons. Installed on its own, it is a review with
an empty profile, and the `.tmpl` suffix keeps recursive skill loaders from registering the unconfigured template.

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

MIT. See `LICENSE`.
