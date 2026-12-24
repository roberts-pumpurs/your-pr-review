#!/bin/sh
# Installs the template into a scratch repository with a filled profile, breaks one thing at a time, and checks what
# verify-profile.sh says. Prints nothing and exits 0 when every case is decided right.
# shellcheck disable=SC2016 # Backticks here are markdown.
set -eu

here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT HUP INT TERM
failed=0
skill=.claude/skills/acme-code-review
design=.claude/skills/acme-codebase-design
scan=.claude/skills/acme-improve-codebase-architecture
own=.claude/skills/house-rules

# A fresh repository in $work/repo whose installed profile passes.
setup() {
  rm -rf "$work/repo"
  mkdir -p "$work/repo/.claude/skills" "$work/repo/src"
  cd "$work/repo"
  git init -q
  printf 'main\n' > src/main.rs
  printf 'readme\n' > README.md
  cp -R "$here/../template/code-review" "$skill"
  cp -R "$here/../template/codebase-design" "$design"
  cp -R "$here/../template/improve-codebase-architecture" "$scan"
  for dir in "$skill" "$design" "$scan"; do
    sed 's/PROJECT/acme/g' "$dir/SKILL.md.tmpl" > "$dir/SKILL.md"
    rm "$dir/SKILL.md.tmpl"
  done
  for form in "$skill/REPO.md" "$skill/PRODUCT.md" "$skill/SECURITY.md" "$skill/RISK-CHECKS.md" "$design/CODEBASE.md"; do
    awk '
      { line = $0 }
      !hidden && (at = index(line, "<!-- setup:")) { printf "%s", substr(line, 1, at - 1); hidden = 1; line = substr(line, at) }
      hidden && (at = index(line, "-->")) { print substr(line, at + 3); hidden = 0; next }
      !hidden { print line }' "$form" > "$work/form"
    cp "$work/form" "$form"
  done
  replace "$skill/REPO.md" 's|SKILLS-FOLDER/PROJECT|.claude/skills/acme|'
  replace "$skill/REPO.md" 's/^## Entry points$/&\
\
- **The command**: `src\/main.rs`/'
  replace "$skill/REPO.md" 's/^\(| any other path .*|\)  *|$/\1 `README.md` |/'
  git add -A
}

replace() {
  sed "$2" "$1" > "$work/edited"
  cat "$work/edited" > "$1"
}

scan_line() {
  replace "$skill/REPO.md" "s|^Architecture scan:.*|$1|"
}

# expect NAME pass, or expect NAME fail TEXT: the script must fail and print TEXT.
expect() {
  if sh "$here/verify-profile.sh" "$skill" > "$work/out" 2>&1; then got=pass; else got=fail; fi
  if [ "$got" != "$2" ] || { [ "$2" = fail ] && ! grep -qF -- "$3" "$work/out"; }; then
    printf 'WRONG: %s: wanted %s %s, got %s:\n' "$1" "$2" "${3:-}" "$got"
    cat "$work/out"
    failed=1
  fi
}

setup
expect "a filled template" pass

for engine in "$skill/FOLLOW-UP.md" "$design/CODEBASE.md"; do
  setup
  rm "$engine"
  expect "no $engine" fail "missing required file: $engine"
done

setup
replace "$skill/REPO.md" 's|src/main.rs|src/gone.rs|'
expect "a path that is gone" fail "REPO.md:"
expect "a path that is gone, by name" fail "matches no tracked file: src/gone.rs"

setup
replace "$design/CODEBASE.md" 's/^|---|---|---|---|$/&\
| a command | `src\/` | `src\/gone.rs` | none |/'
expect "an example that is gone" fail "CODEBASE.md:"

setup
replace "$design/CODEBASE.md" 's/^## Owners$/## Owner/'
expect "a design map with a heading missing" fail "CODEBASE.md missing required heading: ## Owners"

setup
cp "$here/../template/codebase-design/CODEBASE.md" "$design/CODEBASE.md"
expect "a design map nobody filled" fail "setup marker left behind: $design/CODEBASE.md"

setup
cp "$here/../template/improve-codebase-architecture/SKILL.md.tmpl" "$scan/SKILL.md"
expect "a scan that names PROJECT" fail "left behind: $scan/SKILL.md"

setup
rm "$design/DEEPENING.md"
expect "a link to nothing" fail "$design/SKILL.md links to a missing file: DEEPENING.md"

setup
git rm -rq --cached .claude
expect "skills not yet added to git" pass

setup
scan_line 'Architecture scan: `none`'
expect "a repository with no scan" pass

setup
scan_line ''
expect "no scan line" fail "has 0 'Architecture scan:' lines"

setup
replace "$skill/REPO.md" 's|^Architecture lens:.*|Architecture lens: `none`|'
expect "a lens switched off" fail "Architecture lens must be"

setup
mkdir "$own"
printf -- '---\nname: house-rules\n---\n' > "$own/SKILL.md"
replace "$skill/REPO.md" "s|^Architecture lens:.*|Architecture lens: \`$own/SKILL.md\`|"
expect "the owner's own design skill" pass
scan_line "Architecture scan: \`$own/SKILL.md\`"
expect "a scan a review cannot call" fail "has no '## Called by a review' section"

setup
mkdir -p .github/scripts
: > .github/scripts/review-gate.sh
printf '/%s/ @acme/maintainers\n' "$skill" "$scan" > .github/CODEOWNERS
expect "a design map the gate leaves open" fail "does not cover $design/CODEBASE.md"
printf '/%s/ @acme/maintainers\n' "$design" >> .github/CODEOWNERS
expect "skills the gate protects" pass

exit "$failed"
