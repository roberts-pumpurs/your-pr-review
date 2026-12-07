#!/bin/sh
# Decide whether a pull request has the review it needs to merge into the default branch.
# .github/workflows/review-gate.yml runs the default branch's copy of this file, with the default branch's CODEOWNERS,
# so a pull request cannot loosen the script or the list that judges it. The "Merge policy" section of the repository's
# code review skill (REPO.md) states the rule.
#
#   review-gate.sh REPO PR [CODEOWNERS]
#
# It reads the pull request, its reviews, each reviewer's permission and the changed paths with `gh api`, and prints
# one line: state, head commit and reason, separated by tabs. The state is a commit status for that head commit.
#
#   failure  a maintainer's latest review requests changes
#   success  a maintainer approves the pull request; or it is low risk and the author posted a self-review
#   pending  anything else, with what it waits for; a base that is neither the default branch nor a stack down to it
#
# A maintainer is a person with write, maintain or admin permission who is not the author. A self-review is the
# author's COMMENTED review whose first line is `pr-review: approve` (the code review skill's POST.md posts it); the
# author needs write permission too. A pull request is low risk when no changed path at its head is in CODEOWNERS and
# the self-review's second line is `pr-review-risk: low`: the skill's risk check found no one-way door. A missing or
# unreadable CODEOWNERS file fails closed and waits for a maintainer.
#
# A review counts on whichever commit of the pull request it names, so a push keeps it, as the ruleset keeps an
# approval ("dismiss stale approvals on push" is off). Earlier, a review counted only on a commit with the
# head's diff, and every fix or sync of a stack asked for a new one. The paths are still read at the head, so a push
# that adds a path in CODEOWNERS waits for a maintainer whatever the self-review said.
#
# A lookup that fails ends the script with an error and no decision: the job fails, and the status stays as it was.
set -eu
repo=${1:?usage: review-gate.sh REPO PR [CODEOWNERS]}
pr=${2:?usage: review-gate.sh REPO PR [CODEOWNERS]}
owners=${3:-.github/CODEOWNERS}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT HUP INT TERM
tab=$(printf '\t')

gh api "repos/$repo/pulls/$pr" > "$work/pr.json"
head=$(jq -r .head.sha "$work/pr.json")
author=$(jq -r .user.login "$work/pr.json")
base=$(jq -r .base.ref "$work/pr.json")
default=$(jq -r .base.repo.default_branch "$work/pr.json")
# A stacked pull request: its base is the head branch of another open pull request in this repository, and so on
# down to the default branch. GitHub's stack merge lands every layer on the default branch at once and holds each to
# the default branch's rules, so each layer is decided here as one against it, on its own reviews and paths; earlier a
# stacked layer was always pending, and no stack could merge. Any other base waits for the retarget.
below=$base
depth=0
while [ "$below" != "$default" ]; do
  depth=$((depth + 1))
  gh api -X GET "repos/$repo/pulls" -f state=open -f head="${repo%%/*}:$below" > "$work/below.json"
  next=$(jq -r --arg repo "$repo" '[.[] | select(.head.repo.full_name == $repo)] | if length == 1 then .[0].base.ref
    else "" end' "$work/below.json")
  if [ -z "$next" ] || [ "$depth" -gt 32 ]; then
    printf 'pending\t%s\tThe base is %s, not a stack down to %s: the gate decides once it targets %s.\n' \
      "$head" "$base" "$default" "$default"
    exit 0
  fi
  below=$next
done

# One review a line, oldest first: login, account type, state, commit, and for a self-review the risk it states.
gh api --paginate "repos/$repo/pulls/$pr/reviews" > "$work/reviews.json"
jq -rs 'add // [] | .[] | (.body // "") as $body
  | [(.user.login // "ghost"), (.user.type // "none"), .state, (.commit_id // "none"),
     (if ($body | test("\\Apr-review: approve[ \\t\\r]*(\\n|\\z)") | not) then "none"
      elif ($body | test("\\Apr-review: approve[ \\t\\r]*\\npr-review-risk: low[ \\t\\r]*(\\n|\\z)")) then "low"
      else "risky" end)]
  | @tsv' "$work/reviews.json" > "$work/reviews.tsv"

# One permission lookup per person. The API says `write` for the maintain role too.
cut -f1,2 "$work/reviews.tsv" | sort -u > "$work/people.tsv"
while IFS=$tab read -r login type; do
  [ "$type" = User ] || continue
  gh api "repos/$repo/collaborators/$login/permission" > "$work/permission.json"
  permission=$(jq -er .permission "$work/permission.json")
  printf '%s\t%s\n' "$login" "$permission"
done < "$work/people.tsv" > "$work/permissions.tsv"

# The first changed path CODEOWNERS lists, and how many it lists. A rename counts under both names.
gh api --paginate "repos/$repo/pulls/$pr/files" > "$work/files.json"
jq -rs 'add // [] | .[] | .filename, (.previous_filename // empty)' "$work/files.json" > "$work/paths.txt"
missing_owners=''
owned=''
if [ ! -r "$owners" ]; then
  missing_owners=1
else
  owned=$(awk -v owners="$owners" '
    # The forms this gate reads: `*` alone, /a/folder/, /a/file, and one `*` in the last part of a path. Any other
    # line makes every path owned, so a form the gate cannot read never lets a change through.
    BEGIN {
      while ((rc = (getline line < owners)) > 0) {
        sub(/\r$/, "", line)
        sub(/#.*/, "", line)
        fields = split(line, part, " ")
        if (fields == 0) continue
        pattern = part[1]
        if (pattern == "*" && fields >= 2) { all = 1; continue }
        stars = gsub(/\*/, "*", pattern)
        slash = pattern; sub(/[^\/]*$/, "", slash)
        if (fields < 2 || pattern !~ /^\// || pattern ~ /[?!\\[]/ || stars > 1 || slash ~ /\*/) { all = 1; continue }
        pattern = substr(pattern, 2)
        if (stars == 0) { sub(/\/$/, "", pattern); exact[++exacts] = pattern; continue }
        star = index(pattern, "*")
        before[++globs] = substr(pattern, 1, star - 1); after[globs] = substr(pattern, star + 1)
      }
      if (rc < 0) all = 1
    }
    function listed(path,    i, rest) {
      if (all) return 1
      for (i = 1; i <= exacts; i++)
        if (path == exact[i] || index(path, exact[i] "/") == 1) return 1
      for (i = 1; i <= globs; i++) {
        if (index(path, before[i]) != 1) continue
        rest = substr(path, length(before[i]) + 1)
        if (rest !~ /\// && length(rest) >= length(after[i]) &&
            substr(rest, length(rest) - length(after[i]) + 1) == after[i]) return 1
      }
      return 0
    }
    listed($0) { if (count++ == 0) first = $0 }
    END { if (count > 1) printf "%s and %d more", first, count - 1; else printf "%s", first }' "$work/paths.txt")
fi

OWNED="$owned" MISSING_OWNERS="$missing_owners" OWNERS_PATH="$owners" \
awk -F '\t' -v head="$head" -v author="$author" '
  FILENAME == ARGV[1] { permission[$1] = $2; next }
  { trusted = $2 == "User" && (permission[$1] == "admin" || permission[$1] == "write") }
  # A maintainer decides with their latest approval, change request or dismissal; a comment changes nothing.
  trusted && $1 != author && ($3 == "APPROVED" || $3 == "CHANGES_REQUESTED" || $3 == "DISMISSED") { state[$1] = $3 }
  # The latest self-review decides, so a later one can name a one-way door.
  trusted && $1 == author && $3 == "COMMENTED" && $5 != "none" { risk = $5; reviewed = substr($4, 1, 12) }
  END {
    owned = ENVIRON["OWNED"]
    missing_owners = ENVIRON["MISSING_OWNERS"]
    owners_path = ENVIRON["OWNERS_PATH"]
    short = substr(head, 1, 12)
    for (who in state) {
      if (state[who] == "CHANGES_REQUESTED") blockers = blockers " " who
      if (state[who] == "APPROVED") approvers = approvers " " who
    }
    if (blockers != "") printf "failure\t%s\tChanges requested by%s.\n", head, blockers
    else if (approvers != "") printf "success\t%s\tApproved by%s.\n", head, approvers
    else if (missing_owners != "") printf "pending\t%s\tNeeds a maintainer: %s is missing or unreadable.\n", head, owners_path
    else if (owned != "") printf "pending\t%s\tNeeds a maintainer: %s is in .github/CODEOWNERS.\n", head, owned
    else if (risk == "") printf "pending\t%s\tNo review of %s: the author posts a self-review, or a maintainer approves.\n", head, short
    else if (risk != "low") printf "pending\t%s\tNeeds a maintainer: the self-review of %s names a one-way door.\n", head, reviewed
    else printf "success\t%s\tLow risk: self-review of %s by %s.\n", head, reviewed, author
  }' "$work/permissions.tsv" "$work/reviews.tsv"
