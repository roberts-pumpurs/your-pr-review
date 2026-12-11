#!/bin/sh
# Verify an installed <project>-code-review skill folder against its git repository.
# Usage: sh verify-profile.sh <skill-folder> [REVIEW.md ...]
# Exits 0 when all hard checks pass (warnings print to stdout), 1 when any hard check fails.
set -eu

skill_dir=${1:?usage: verify-profile.sh <skill-folder> [REVIEW.md ...]}
shift
if [ ! -d "$skill_dir" ]; then
  printf 'FAIL: skill folder does not exist: %s\n' "$skill_dir" >&2
  exit 1
fi

root=$(git rev-parse --show-toplevel 2>/dev/null) || {
  printf 'FAIL: run verify-profile.sh inside a git repository\n' >&2
  exit 1
}

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT HUP INT TERM
failed=0
warnings=0

fail() {
  printf 'FAIL: %s\n' "$1"
  failed=1
}

warn() {
  printf 'WARN: %s\n' "$1"
  warnings=$((warnings + 1))
}

# 1. Required files and configured frontmatter.
for f in SKILL.md POST.md HARNESS.md DESIGN.md REPO.md PRODUCT.md SECURITY.md RISK-CHECKS.md; do
  [ -f "$skill_dir/$f" ] || fail "missing required file: $skill_dir/$f"
done

if [ -f "$skill_dir/SKILL.md" ]; then
  if grep -q '^name:[[:space:]]*PROJECT-code-review[[:space:]]*$' "$skill_dir/SKILL.md"; then
    fail "$skill_dir/SKILL.md still has placeholder name: PROJECT-code-review"
  fi
  if grep -q '^description:.*PROJECT' "$skill_dir/SKILL.md"; then
    fail "$skill_dir/SKILL.md description still contains placeholder PROJECT"
  fi
fi

# 2. No setup: comments remain anywhere in the skill folder.
if grep -rn 'setup:' "$skill_dir" > "$work/setup_markers.txt" 2>/dev/null; then
  while IFS= read -r line; do
    fail "setup marker left behind: $line"
  done < "$work/setup_markers.txt"
fi

# 3. Required REPO.md headings.
repo_md="$skill_dir/REPO.md"
if [ -f "$repo_md" ]; then
  for h in "Checks" "Units" "Boundaries" "Checklists" "Deep checklists" "Repo rules" \
           "Entry points" "Critical here" "Useful findings" "References" "Merge policy"; do
    grep -qx "## $h" "$repo_md" || fail "REPO.md missing required heading: ## $h"
  done
fi

# 4. Checklists rows: Reference column present and every "See <name>" matches a ### <name> under Deep checklists.
if [ -f "$repo_md" ]; then
  awk '
    /^## / {
      sec = substr($0, 4)
      next
    }
    sec == "Deep checklists" && /^### / {
      deep[substr($0, 5)] = 1
    }
    sec == "Checklists" && /^\|/ {
      if ($0 ~ /^\|[[:space:]]*Area and paths[[:space:]]*\|/ || $0 ~ /^\|[-[:space:]]*\|/) next
      n = split($0, col, "|")
      if (n < 4) next
      area = col[2]; verify = col[3]; ref = col[4]
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", area)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", verify)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", ref)
      if (ref == "") {
        printf "NOREF\t%d\t%s\n", NR, area
      }
      rest = verify
      while (match(rest, /See [^.;,|)]+/)) {
        name = substr(rest, RSTART + 4, RLENGTH - 4)
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", name)
        gsub(/^`+|`+$/, "", name)
        seen[++seen_n] = NR "\t" name
        rest = substr(rest, RSTART + RLENGTH)
      }
    }
    END {
      for (i = 1; i <= seen_n; i++) {
        split(seen[i], parts, "\t")
        if (!(parts[2] in deep)) {
          printf "MISSING_DEEP\t%s\t%s\n", parts[1], parts[2]
        }
      }
    }' "$repo_md" > "$work/checklists.tsv"

  while IFS="$(printf '\t')" read -r kind lineno val; do
    case "$kind" in
      NOREF) fail "REPO.md:$lineno Checklists row has empty Reference column ($val)" ;;
      MISSING_DEEP) fail "REPO.md:$lineno Checklists references 'See $val' with no '### $val' under Deep checklists" ;;
    esac
  done < "$work/checklists.tsv"
fi

# 5. Extract backticked path/glob candidates from the four profile files and verify each matches a tracked file.
git -C "$root" ls-files | awk -F/ '{ print $1 }' | sort -u > "$work/top_entries.txt"

extract_paths() {
  awk -v top_file="$work/top_entries.txt" '
    BEGIN {
      while ((getline e < top_file) > 0) top[e] = 1
      close(top_file)
    }
    /^```/ { in_fence = !in_fence; next }
    in_fence { next }
    {
      line = $0
      while (match(line, /`[^`]+`/)) {
        tok = substr(line, RSTART + 1, RLENGTH - 2)
        line = substr(line, RSTART + RLENGTH)
        if (tok ~ /[[:space:]]/) continue
        if (tok ~ /:\/\/|::|[<>|;&()]/ || tok ~ /\.\.\./ || tok ~ /…/) continue
        if (tok ~ /^[-@$#]/ || tok == "*" || tok == "/") continue
        # Strip optional :line or :start-end suffix.
        sub(/:[0-9]+(-[0-9]+)?$/, "", tok)
        # Skip single-segment leading-slash commands or routes such as /health or /status unless dotted.
        if (tok ~ /^\/[^\/]+$/ && tok !~ /\./) continue
        # Strip leading slash for CODEOWNERS-style root paths.
        sub(/^\//, "", tok)
        if (tok == "" || tok == "*") continue
        # Skip plain skill filenames unless they include a slash.
        if (tok ~ /^(SKILL|POST|HARNESS|DESIGN|REPO|PRODUCT|SECURITY|RISK-CHECKS)\.md$/) continue
        # Skip common MIME type wildcards such as image/* or application/*.
        if (tok ~ /^(image|text|audio|video|font|application|multipart)\/\*$/) continue
        if (tok ~ /\//) {
          first = tok
          sub(/\/.*$/, "", first)
          has_ext = (tok ~ /\.[A-Za-z0-9]{1,6}$/)
          is_dir_or_glob = (tok ~ /\/$/ || tok ~ /\*/)
          # Require either a tracked top-level segment, a file extension, a trailing slash, or a glob;
          # this skips bare package imports and GitHub owner/repo pairs like next/image or owner/repo.
          if (!(first in top) && !has_ext && !is_dir_or_glob) continue
          printf "%d\t%s\n", NR, tok
          continue
        }
        # Slashless tokens: accept root globs starting with *. or well-known root filenames;
        # skip code/SQL/crate wildcards like console.*, twilight-*, feed_*, export_*.
        if (tok ~ /^\*\.[A-Za-z0-9]+$/ ||
            tok ~ /^(README|AGENTS|CLAUDE|CONTRIBUTING|LICENSE)\.md$/ ||
            tok ~ /^(Cargo\.toml|package\.json|go\.mod|go\.work|pyproject\.toml|Makefile|Dockerfile)$/) {
          printf "%d\t%s\n", NR, tok
        }
      }
    }' "$1"
}

check_extracted_paths() {
  src_file=$1
  label=$2
  allow_ignored=$3
  extract_paths "$src_file" > "$work/paths_current.tsv"
  while IFS="$(printf '\t')" read -r lineno pat; do
    match=$(git -C "$root" ls-files -- ":(glob)$pat" | head -n 1 || true)
    if [ -z "$match" ]; then
      # Accept newly created root or subfolder REVIEW.md files that exist on disk before git add.
      case "$pat" in
        REVIEW.md|*/REVIEW.md)
          if [ -f "$root/$pat" ]; then
            continue
          fi
          ;;
      esac
      # Allow gitignored output directories or files (such as dist/ or node_modules/) outside SECURITY.md.
      if [ "$allow_ignored" = 1 ] && git -C "$root" check-ignore -q -- "$pat" 2>/dev/null; then
        continue
      fi
      fail "$label:$lineno path/glob matches no tracked file: $pat"
    elif [ ! -e "$root/$match" ]; then
      fail "$label:$lineno matched tracked file is missing on disk: $match"
    fi
  done < "$work/paths_current.tsv"
}

for pf in REPO.md PRODUCT.md SECURITY.md RISK-CHECKS.md; do
  [ -f "$skill_dir/$pf" ] || continue
  allow_ignored=1
  [ "$pf" = "SECURITY.md" ] && allow_ignored=0
  check_extracted_paths "$skill_dir/$pf" "$pf" "$allow_ignored"
done

# 5b. Verify any REVIEW.md files passed on the command line (authored or updated by setup-pr-review).
for rmd in "$@"; do
  if [ ! -f "$rmd" ]; then
    fail "REVIEW.md file does not exist: $rmd"
    continue
  fi
  if grep -n 'setup:' "$rmd" > "$work/rmd_setup.txt" 2>/dev/null; then
    while IFS= read -r line; do
      fail "setup marker left behind: $rmd:$line"
    done < "$work/rmd_setup.txt"
  fi
  check_extracted_paths "$rmd" "$rmd" 1
  rmd_lines=$(wc -l < "$rmd" | tr -d ' ')
  case "$rmd" in
    REVIEW.md|./REVIEW.md|"$root/REVIEW.md") rmd_limit=50 ;;
    *) rmd_limit=60 ;;
  esac
  if [ "$rmd_lines" -gt "$rmd_limit" ]; then
    warn "$rmd is $rmd_lines lines (target <= $rmd_limit to keep finder context tight)"
  fi
done

# 6. Entry points section names at least one tracked file unless "None."
if [ -f "$repo_md" ]; then
  awk '/^## Entry points$/ { p=1; next } /^## / { p=0 } p { print }' "$repo_md" > "$work/entry_points.md"
  if ! grep -qx 'None\.' "$work/entry_points.md"; then
    ep_count=$(extract_paths "$work/entry_points.md" | wc -l | tr -d ' ')
    if [ "$ep_count" -eq 0 ]; then
      fail "REPO.md Entry points section lists no tracked file paths"
    fi
  fi
fi

# 7. Profile size budgets (warnings).
if [ -f "$repo_md" ]; then
  repo_lines=$(wc -l < "$repo_md" | tr -d ' ')
  if [ "$repo_lines" -gt 220 ]; then
    warn "REPO.md is $repo_lines lines (target <= 220 to control per-finder token cost)"
  fi
  checks_lines=$(awk '/^## Checks$/ { p=1; next } /^## / { p=0 } p && NF { c++ } END { print c+0 }' "$repo_md")
  if [ "$checks_lines" -gt 30 ]; then
    warn "REPO.md Checks section has $checks_lines non-empty lines (target <= 30; every finder receives it verbatim)"
  fi
fi

# 8. SECURITY.md glob budget and trigger rate on recent commits (warnings).
sec_md="$skill_dir/SECURITY.md"
if [ -f "$sec_md" ]; then
  awk '/^## Paths that add this finder$/ { p=1; next } /^## / { p=0 } p { print }' "$sec_md" > "$work/sec_paths_section.md"
  extract_paths "$work/sec_paths_section.md" | cut -f2 | sort -u > "$work/sec_globs.txt"
  sec_glob_count=$(wc -l < "$work/sec_globs.txt" | tr -d ' ')
  if [ "$sec_glob_count" -gt 15 ]; then
    warn "SECURITY.md lists $sec_glob_count path globs (target <= 15 specific globs)"
  fi

  if [ "$sec_glob_count" -gt 0 ]; then
    : > "$work/sec_matched_files.txt"
    while IFS= read -r pat; do
      git -C "$root" ls-files -- ":(glob)$pat" >> "$work/sec_matched_files.txt" 2>/dev/null || true
    done < "$work/sec_globs.txt"
    sort -u "$work/sec_matched_files.txt" > "$work/sec_files_sorted.txt"

    git -C "$root" log -n 20 --format='%H' > "$work/commits.txt" 2>/dev/null || true
    total_commits=0
    hit_commits=0
    while IFS= read -r sha; do
      [ -n "$sha" ] || continue
      total_commits=$((total_commits + 1))
      git -C "$root" diff-tree --root --no-commit-id --name-only -r "$sha" | sort -u > "$work/cfiles.txt"
      if [ -n "$(comm -12 "$work/cfiles.txt" "$work/sec_files_sorted.txt" | head -n 1)" ]; then
        hit_commits=$((hit_commits + 1))
      fi
    done < "$work/commits.txt"

    if [ "$total_commits" -ge 10 ]; then
      pct=$((hit_commits * 100 / total_commits))
      printf 'INFO: SECURITY.md paths matched %d/%d recent commits (%d%%)\n' "$hit_commits" "$total_commits" "$pct"
      if [ "$pct" -ge 50 ]; then
        warn "SECURITY.md globs trigger on $pct% of recent commits (narrow broad folder globs unless the whole repo is security-critical)"
      fi
    fi
  fi
fi

if [ "$failed" -eq 0 ]; then
  printf 'OK: %s passed all checks (%d warnings)\n' "$skill_dir" "$warnings"
fi
exit "$failed"
