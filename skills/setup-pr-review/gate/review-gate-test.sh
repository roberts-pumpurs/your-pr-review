#!/bin/sh
# The review gate's decision (.github/scripts/review-gate.sh) against the pull requests it can meet. A stand-in `gh` on PATH
# answers each API call from a file, so the test runs the whole script: who counts, the risk, a push after a review.
# Run from any folder; needs jq. Run it in CI on every pull request, so a change to the gate or to CODEOWNERS is tested.
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
gate="$here/review-gate.sh"
api=$(mktemp -d)
trap 'rm -rf "$api"' EXIT HUP INT TERM
failed=0

# The stand-in: the argument that starts with `repos/` names the file, and a `head=` field, sent as `-f`, is added to
# the name; a missing file is a failed call.
mkdir "$api/bin"
cat > "$api/bin/gh" <<'EOF'
#!/bin/sh
path='' head=''
for arg in "$@"; do
  case "$arg" in
    repos/*) path=$(printf '%s' "${arg#repos/o/r/}" | tr '/' '_') ;;
    head=*) head="?$arg" ;;
  esac
done
[ -n "$path" ] && exec cat "$API/$path$head"
exit 1
EOF
chmod +x "$api/bin/gh"

# start [BASE]: a pull request by author with head aaaa that changes docs/a.md, no review yet. author and maintainer have
# write permission, admin is an admin, reader reads.
start() {
  rm -f "$api"/*_* "$api"/pulls\?* "$api/owners"
  printf '{"head":{"sha":"aaaa"},"user":{"login":"author"},"base":{"ref":"%s","repo":{"default_branch":"main"}}}' \
    "${1:-main}" > "$api/pulls_7"
  printf '/owned/ @org/maintainers\n' > "$api/owners"
  for who in author:write maintainer:write admin:admin reader:read; do
    printf '{"permission":"%s"}' "${who#*:}" > "$api/collaborators_${who%:*}_permission"
  done
  reviews=''
  paths docs/a.md
}
# paths PATH...: the changed paths.
paths() { printf '"%s"\n' "$@" | jq -s 'map({filename: .})' > "$api/pulls_7_files"; }
# review LOGIN STATE COMMIT [BODY] [TYPE]: one more review, after the ones before it.
review() {
  reviews="$reviews$(jq -n --arg l "$1" --arg s "$2" --arg c "$3" --arg b "${4:-}" --arg t "${5:-User}" \
    '{user: {login: $l, type: $t}, state: $s, commit_id: $c, body: $b}')"
  printf '%s' "$reviews" | jq -s . > "$api/pulls_7_reviews"
}
# below BRANCH JSON...: the open pull requests whose head is BRANCH, as the API lists them.
below() { branch=$1; shift; printf '%s' "$*" | jq -s 'add // []' > "$api/pulls?head=o:$branch"; }
# layer BASE [REPO]: one open pull request onto BASE, its head in REPO (this repository by default).
layer() { printf '[{"base":{"ref":"%s"},"head":{"repo":{"full_name":"%s"}}}]' "$1" "${2:-o/r}"; }
# check DESCRIPTION EXPECTED: EXPECTED is the state and the first words of the reason.
check() {
  [ -f "$api/pulls_7_reviews" ] || printf '[]' > "$api/pulls_7_reviews"
  if actual=$(API="$api" PATH="$api/bin:$PATH" sh "$gate" o/r 7 "$api/owners" 2> /dev/null); then
    actual=$(printf '%s' "$actual" | cut -f1,3 | tr '\t' ' ')
  else
    actual='no decision'
  fi
  case "$actual" in
    "$2"*) ;;
    *) printf 'FAIL: %s (expected %s, got %s)\n' "$1" "$2" "$actual"; failed=1 ;;
  esac
}
low='pr-review: approve
pr-review-risk: low

Self-review.'
door='pr-review: approve
pr-review-risk: one-way-door'

start; check "no review" "pending No review"
start other; below other '[]'; review maintainer APPROVED aaaa; check "a base that is not main" "pending The base is other"

# A stack: the base is the head of another open pull request, down to main.
start layer2; below layer2 "$(layer main)"; review author COMMENTED aaaa "$low"
check "a stacked layer is decided as one against main" "success Low risk"
start layer3; below layer3 "$(layer layer2)"; below layer2 "$(layer main)"; review maintainer APPROVED aaaa
check "a layer two above main" "success Approved"
start layer2; below layer2 "$(layer main)"; check "a stacked layer with no review" "pending No review"
start layer2; below layer2 "$(layer main)"; paths owned/x.rs; review author COMMENTED aaaa "$low"
check "a stacked layer's own owned path" "pending Needs a maintainer: owned/x.rs"
start layer2; below layer2 "$(layer release)"; below release '[]'; review author COMMENTED aaaa "$low"
check "a stack down to another branch" "pending The base is layer2, not a stack"
start layer2; below layer2 "$(layer main fork/r)"; review author COMMENTED aaaa "$low"
check "a base that is a fork's head" "pending The base is layer2, not a stack"
start layer2; below layer2 "$(layer main) $(layer main)" ; review author COMMENTED aaaa "$low"
check "a base two pull requests share" "pending The base is layer2, not a stack"
start a; below a "$(layer b)"; below b "$(layer a)"; review author COMMENTED aaaa "$low"
check "a stack that loops" "pending The base is a, not a stack"
start layer2; review author COMMENTED aaaa "$low"; check "a failed lookup of the stack decides nothing" "no decision"
start layer2; below layer2 "$(layer main)"; review author COMMENTED bbbb "$low"
check "a stacked layer keeps its review over a sync" "success Low risk"
start 'a#b'; below 'a#b' "$(layer main)"; review author COMMENTED aaaa "$low"
check "a base whose name a URL would cut" "success Low risk"

# A maintainer's review.
start; review maintainer APPROVED aaaa; check "maintainer approved head" "success Approved"
start; review maintainer APPROVED bbbb; check "maintainer approved an earlier commit" "success Approved"
start; review maintainer APPROVED aaaa; review maintainer COMMENTED aaaa
check "maintainer comment keeps the approval" "success Approved"
start; review maintainer APPROVED aaaa; review maintainer DISMISSED aaaa
check "maintainer approval dismissed" "pending No review"
start; review admin CHANGES_REQUESTED bbbb; check "maintainer change request" "failure Changes requested"
start; review maintainer APPROVED aaaa; review admin CHANGES_REQUESTED aaaa
check "change request beats an approval" "failure Changes requested"
start; review maintainer CHANGES_REQUESTED bbbb; review maintainer APPROVED aaaa
check "approval after a change request" "success Approved"

# Who counts.
start; review reader APPROVED aaaa; check "approval without write access" "pending No review"
start; review reader CHANGES_REQUESTED aaaa; review author COMMENTED aaaa "$low"
check "change request without write access" "success Low risk"
start; review helper APPROVED aaaa '' Bot; check "approval by a bot" "pending No review"
start; review author APPROVED aaaa; check "the author's own approval" "pending No review"
start; review maintainer COMMENTED aaaa "$low"; check "a self-review marker by someone else" "pending No review"
start; rm "$api/collaborators_maintainer_permission"; review maintainer CHANGES_REQUESTED aaaa
review author COMMENTED aaaa "$low"; check "a failed permission lookup decides nothing" "no decision"

# The self-review and the risk.
start; review author COMMENTED aaaa "$low"; check "low-risk self-review of head" "success Low risk"
start; review author COMMENTED bbbb "$low"; check "self-review of an earlier commit" "success Low risk: self-review of bbbb"
start; review author COMMENTED aaaa 'pr-review: approve'; check "self-review with no risk line" "pending Needs a maintainer: the self-review"
start; review author COMMENTED aaaa "$door"; check "self-review names a one-way door" "pending Needs a maintainer: the self-review"
start; review author COMMENTED aaaa "$(printf 'pr-review: approve\npr-review-risk: one-way-door\n\nNotes:\npr-review-risk: low')"
check "one-way-door quoting low later in body stays risky" "pending Needs a maintainer: the self-review"
start; review author COMMENTED aaaa "$(printf 'pr-review: approve\n\npr-review-risk: low')"
check "blank line before risk line stays risky" "pending Needs a maintainer: the self-review"
start; review author COMMENTED aaaa "$(printf 'pr-review: approve\r\npr-review-risk: low\r\n')"
check "CRLF self-review markers pass" "success Low risk"
start; review author COMMENTED aaaa "$low"; review author COMMENTED aaaa "$door"
check "a later self-review names a one-way door" "pending Needs a maintainer: the self-review"
start; review author COMMENTED aaaa "Notes. $low"; check "the marker is not the first line" "pending No review"
start; printf '{"permission":"read"}' > "$api/collaborators_author_permission"; review author COMMENTED aaaa "$low"
check "self-review without write access" "pending No review"
start; review author COMMENTED aaaa "$door"; review maintainer APPROVED aaaa
check "a maintainer approves a one-way door" "success Approved"
start; review author COMMENTED aaaa "$low"; review admin CHANGES_REQUESTED aaaa
check "change request beats a self-review" "failure Changes requested"

# Paths in CODEOWNERS.
start; paths docs/a.md owned/x.rs; review author COMMENTED aaaa "$low"
check "an owned path needs a maintainer" "pending Needs a maintainer: owned/x.rs is"
start; paths owned/x.rs owned/y.rs; check "two owned paths" "pending Needs a maintainer: owned/x.rs and 1 more"
start; paths owned/x.rs; review maintainer APPROVED aaaa; check "a maintainer approves an owned path" "success Approved"
start; jq -n '[{filename: "docs/a.md", previous_filename: "owned/a.md"}]' > "$api/pulls_7_files"
review author COMMENTED aaaa "$low"; check "a file moved out of an owned folder" "pending Needs a maintainer: owned/a.md"
start; paths unowned/x.rs owned.rs; review author COMMENTED aaaa "$low"; check "a name that only starts alike" "success Low risk"
start; printf '* @org/maintainers\n' > "$api/owners"; review author COMMENTED aaaa "$low"
check "every path owned" "pending Needs a maintainer: docs/a.md"
start; printf '/src/In*.rs @m\n/VERSION @m # the release\n' > "$api/owners"; review author COMMENTED aaaa "$low"
paths src/Install.rs; check "a star in a file name" "pending Needs a maintainer: src/Install.rs"
paths src/In/deep.rs src/Other.rs src/Install.ts VERSIONS; check "what the star does not reach" "success Low risk"
paths VERSION; check "an owned file" "pending Needs a maintainer: VERSION"
for line in 'docs/ @m' '/src/**/x @m' '/src/*/x.rs @m' '/a*b*c @m' '/unowned/'; do
  start; printf '%s\n' "$line" > "$api/owners"; review author COMMENTED aaaa "$low"
  check "a form the gate does not read: $line" "pending Needs a maintainer: docs/a.md"
done
start; rm "$api/owners"; review author COMMENTED aaaa "$low"
check "missing CODEOWNERS fails closed" "pending Needs a maintainer:"
start; rm "$api/owners"; review maintainer APPROVED aaaa
check "maintainer can still approve when CODEOWNERS is missing" "success Approved"

# A push after a review keeps it, and the paths are read at the head.
start; paths docs/a.md owned/x.rs; review author COMMENTED bbbb "$low"
check "a push that adds an owned path after a self-review" "pending Needs a maintainer: owned/x.rs"
start; review author COMMENTED bbbb "$low"; review author COMMENTED cccc "$door"
check "the latest self-review decides, whichever commit" "pending Needs a maintainer: the self-review of cccc"

# When installed under .github/scripts/, verify the repository's real CODEOWNERS holds only supported forms
# and every named path exists.
if [ "$(basename -- "$here")" = scripts ] && [ "$(basename -- "$(dirname -- "$here")")" = .github ]; then
  root=$(CDPATH='' cd -- "$here/../.." && pwd)
  codeowners="$root/.github/CODEOWNERS"
  if [ ! -r "$codeowners" ]; then
    printf 'FAIL: %s is missing or unreadable\n' "$codeowners"
    failed=1
  else
    has_wildcard=0
    awk '
      {
        sub(/\r$/, "")
        sub(/#.*/, "")
        fields = split($0, part, " ")
        if (fields == 0) next
        pattern = part[1]
        if (pattern == "*" && fields >= 2) { print "WILDCARD"; next }
        stars = gsub(/\*/, "*", pattern)
        slash = pattern; sub(/[^\/]*$/, "", slash)
        if (fields < 2 || pattern !~ /^\// || pattern ~ /[?!\\[]/ || stars > 1 || slash ~ /\*/) {
          printf "BAD\t%s\n", $0
          next
        }
        printf "PATH\t%s\n", pattern
      }' "$codeowners" > "$api/parsed"
    while IFS="$(printf '\t')" read -r kind val; do
      case "$kind" in
        WILDCARD) has_wildcard=1 ;;
        BAD)
          printf 'FAIL: CODEOWNERS line uses a form the gate does not read: %s\n' "$val"
          failed=1
          ;;
        PATH)
          # shellcheck disable=SC2086  # the pattern is a glob on purpose
          ls -d "$root"$val > /dev/null 2>&1 || {
            printf 'FAIL: CODEOWNERS names %s, which does not exist\n' "$val"
            failed=1
          }
          ;;
      esac
    done < "$api/parsed"
    if [ "$has_wildcard" -eq 0 ]; then
      start; cp "$codeowners" "$api/owners"; paths __review_gate_unowned_sentinel__; review author COMMENTED aaaa "$low"
      check "the repository's CODEOWNERS is readable" "success Low risk"
    fi
  fi
fi
exit "$failed"
