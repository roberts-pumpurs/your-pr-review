#!/bin/sh
# Verify an installed <project>-code-review skill folder (and any repository REVIEW.md files) against its git repo.
# Usage: sh verify-profile.sh <skill-folder>
# Exits 0 when all hard checks pass (warnings print to stdout), 1 when any hard check fails.
set -eu

skill_dir=${1:?usage: verify-profile.sh <skill-folder>}
if [ ! -d "$skill_dir" ]; then
  printf 'FAIL: skill folder does not exist: %s\n' "$skill_dir" >&2
  exit 1
fi

root=$(git rev-parse --show-toplevel 2>/dev/null) || {
  printf 'FAIL: run verify-profile.sh inside a git repository\n' >&2
  exit 1
}

abs_skill=$(CDPATH='' cd -- "$skill_dir" && pwd)
abs_root=$(CDPATH='' cd -- "$root" && pwd)
rel_skill=''
case "$abs_skill" in
  "$abs_root"/*) rel_skill=${abs_skill#"$abs_root"/} ;;
esac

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

# 2. No <!-- setup: comments remain anywhere in the skill folder.
if grep -rnE '<!--[[:space:]]*setup:' "$skill_dir" > "$work/setup_markers.txt" 2>/dev/null; then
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

# 4. Architecture lens line under REPO.md ## References.
if [ -f "$repo_md" ]; then
  awk '
    /^## / { sec = substr($0, 4); next }
    sec == "References" && /^(-[[:space:]]*)?Architecture lens:/ {
      printf "%d\t%s\n", NR, $0
    }' "$repo_md" > "$work/arch_lens.tsv"
  lens_count=$(wc -l < "$work/arch_lens.tsv" | tr -d ' ')
  if [ "$lens_count" -eq 0 ]; then
    fail "REPO.md References missing required line: Architecture lens: \`DESIGN.md\`"
  elif [ "$lens_count" -gt 1 ]; then
    fail "REPO.md References has $lens_count Architecture lens lines (expected exactly 1)"
  else
    IFS="$(printf '\t')" read -r lens_line lens_text < "$work/arch_lens.tsv"
    lens_val=$(printf '%s\n' "$lens_text" | awk '
      /^(-[[:space:]]*)?Architecture lens:[[:space:]]*`[^`]+`[[:space:]]*$/ {
        sub(/^(-[[:space:]]*)?Architecture lens:[[:space:]]*`/, "")
        sub(/`[[:space:]]*$/, "")
        print
      }')
    if [ -z "$lens_val" ]; then
      fail "REPO.md:$lens_line Architecture lens line must be \`Architecture lens: \`DESIGN.md\`\` or a backticked SKILL.md path"
    elif [ "$lens_val" != "DESIGN.md" ]; then
      case "$lens_val" in
        */SKILL.md)
          if [ -z "$(git -C "$root" ls-files -- "$lens_val" | head -n 1 || true)" ] || [ ! -f "$root/$lens_val" ]; then
            fail "REPO.md:$lens_line Architecture lens path is not a tracked file: $lens_val"
          elif ! head -n 20 "$root/$lens_val" | grep -qE '^name:[[:space:]]*[^[:space:]]'; then
            fail "REPO.md:$lens_line Architecture lens skill lacks frontmatter name: $lens_val"
          fi
          ;;
        *)
          fail "REPO.md:$lens_line Architecture lens must be DESIGN.md or a tracked path ending in /SKILL.md (got: $lens_val)"
          ;;
      esac
    fi
  fi
fi

# 5. Checklists rows: Reference column has backticked path(s) or "none", never points to REVIEW.md,
#    and every "See <name>" matches a ### <name> under Deep checklists.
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
      } else if (tolower(ref) != "none") {
        tmp = ref
        found_bt = 0
        while (match(tmp, /`[^`]+`/)) {
          found_bt = 1
          tok = substr(tmp, RSTART + 1, RLENGTH - 2)
          tmp = substr(tmp, RSTART + RLENGTH)
          sub(/^\//, "", tok)
          if (tok == "REVIEW.md" || tok ~ /\/REVIEW\.md$/) {
            printf "REVIEW_REF\t%d\t%s\n", NR, tok
          }
        }
        if (!found_bt) {
          printf "UNBACKTICKED_REF\t%d\t%s\n", NR, ref
        }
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
      UNBACKTICKED_REF) fail "REPO.md:$lineno Checklists Reference must be \`none\` or backticked path(s) (got: $val)" ;;
      REVIEW_REF) fail "REPO.md:$lineno Checklists Reference must not point to REVIEW.md ($val); Phase 1 loads REVIEW.md automatically" ;;
      MISSING_DEEP) fail "REPO.md:$lineno Checklists references 'See $val' with no '### $val' under Deep checklists" ;;
    esac
  done < "$work/checklists.tsv"
fi

# 6. Position-aware path extraction and tracked-file verification.
# Modes:
#   strict: every slashed token, *.ext, or known root filename must resolve
#   semi:   like strict, except skips leading-slash HTTP routes (/health, /api/foo) lacking dot/glob/trailing-slash/top-dir
#   prose:  slashed tokens checked only when first segment is a tracked top-level entry, *, or ** (no extension heuristic)
git -C "$root" ls-files | awk -F/ '{ print $1 }' | sort -u > "$work/top_entries.txt"

extract_paths_typed() {
  src_file=$1
  file_kind=$2
  awk -v top_file="$work/top_entries.txt" -v kind="$file_kind" '
    BEGIN {
      while ((getline e < top_file) > 0) top[e] = 1
      close(top_file)
    }
    function emit_tokens(text, mode, lineno,    tok, had_lead_slash, first) {
      while (match(text, /`[^`]+`/)) {
        tok = substr(text, RSTART + 1, RLENGTH - 2)
        text = substr(text, RSTART + RLENGTH)
        if (tok ~ /[[:space:]]/) continue
        if (tok ~ /:\/\/|::|[<>|;&()]/ || tok ~ /\.\.\./ || tok ~ /…/) continue
        if (tok ~ /^[-@$#]/ || tok == "*" || tok == "/") continue
        sub(/:[0-9]+(-[0-9]+)?$/, "", tok)
        had_lead_slash = (tok ~ /^\//)
        if (had_lead_slash && tok ~ /^\/[^\/]+$/ && tok !~ /\./) continue
        sub(/^\//, "", tok)
        if (tok == "" || tok == "*") continue
        if (tok ~ /^(SKILL|POST|HARNESS|DESIGN|REPO|PRODUCT|SECURITY|RISK-CHECKS)\.md$/) continue
        if (tok ~ /\//) {
          first = tok
          sub(/\/.*$/, "", first)
          if (mode == "prose") {
            if (!(first in top) && first != "*" && first != "**") continue
          } else if (mode == "semi") {
            if (had_lead_slash && !(first in top) && tok !~ /\.[A-Za-z0-9]{1,6}$/ && tok !~ /\/$/ && tok !~ /\*/) continue
          }
          printf "%d\t%s\n", lineno, tok
          continue
        }
        if (tok ~ /^\*\.[A-Za-z0-9]+$/ ||
            tok ~ /^(README|AGENTS|CLAUDE|CONTRIBUTING|LICENSE)\.md$/ ||
            tok ~ /^(Cargo\.toml|package\.json|go\.mod|go\.work|pyproject\.toml|Makefile|Dockerfile)$/) {
          printf "%d\t%s\n", lineno, tok
        }
      }
    }
    /^```/ { in_fence = !in_fence; next }
    in_fence { next }
    /^## / { sec = substr($0, 4); next }
    {
      if (kind == "REPO") {
        if (sec == "Checklists" && $0 ~ /^\|/) {
          if ($0 ~ /^\|[[:space:]]*Area and paths[[:space:]]*\|/ || $0 ~ /^\|[-[:space:]]*\|/) next
          n = split($0, col, "|")
          if (n >= 4) {
            emit_tokens(col[2], "strict", NR)
            emit_tokens(col[3], "prose", NR)
            emit_tokens(col[4], "strict", NR)
          }
          next
        }
        if (sec == "Units" || sec == "Entry points") {
          emit_tokens($0, "semi", NR)
        } else {
          emit_tokens($0, "prose", NR)
        }
      } else if (kind == "SECURITY") {
        if (sec == "Paths that add this finder") {
          emit_tokens($0, "strict", NR)
        } else {
          emit_tokens($0, "prose", NR)
        }
      } else if (kind == "REVIEW") {
        if (sec == "Skip") {
          emit_tokens($0, "strict", NR)
        } else {
          emit_tokens($0, "prose", NR)
        }
      } else if (kind == "STRICT") {
        emit_tokens($0, "strict", NR)
      } else if (kind == "SEMI") {
        emit_tokens($0, "semi", NR)
      } else {
        emit_tokens($0, "prose", NR)
      }
    }' "$src_file"
}

check_extracted_paths() {
  src_file=$1
  label=$2
  file_kind=$3
  allow_ignored=$4
  extract_paths_typed "$src_file" "$file_kind" > "$work/paths_current.tsv"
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

[ -f "$skill_dir/REPO.md" ] && check_extracted_paths "$skill_dir/REPO.md" "REPO.md" "REPO" 1
[ -f "$skill_dir/PRODUCT.md" ] && check_extracted_paths "$skill_dir/PRODUCT.md" "PRODUCT.md" "PROSE" 1
[ -f "$skill_dir/SECURITY.md" ] && check_extracted_paths "$skill_dir/SECURITY.md" "SECURITY.md" "SECURITY" 0
[ -f "$skill_dir/RISK-CHECKS.md" ] && check_extracted_paths "$skill_dir/RISK-CHECKS.md" "RISK-CHECKS.md" "PROSE" 1

# 6b. Auto-discover and verify all non-ignored REVIEW.md files in the repository.
git -C "$root" ls-files --cached --others --exclude-standard -- ':(glob)**/REVIEW.md' | sort -u > "$work/review_mds.txt"
while IFS= read -r rmd; do
  [ -n "$rmd" ] || continue
  [ -f "$root/$rmd" ] || continue
  if grep -nE '<!--[[:space:]]*setup:' "$root/$rmd" > "$work/rmd_setup.txt" 2>/dev/null; then
    while IFS= read -r line; do
      fail "setup marker left behind: $rmd:$line"
    done < "$work/rmd_setup.txt"
  fi
  check_extracted_paths "$root/$rmd" "$rmd" "REVIEW" 1
  rmd_lines=$(wc -l < "$root/$rmd" | tr -d ' ')
  case "$rmd" in
    REVIEW.md) rmd_limit=50 ;;
    *) rmd_limit=60 ;;
  esac
  if [ "$rmd_lines" -gt "$rmd_limit" ]; then
    warn "$rmd is $rmd_lines lines (target <= $rmd_limit to keep finder context tight)"
  fi
done < "$work/review_mds.txt"

# 7. Entry points section names at least one tracked file unless "None."
if [ -f "$repo_md" ]; then
  awk '/^## Entry points$/ { p=1; next } /^## / { p=0 } p { print }' "$repo_md" > "$work/entry_points.md"
  if ! grep -qx 'None\.' "$work/entry_points.md"; then
    ep_count=$(extract_paths_typed "$work/entry_points.md" "SEMI" | wc -l | tr -d ' ')
    if [ "$ep_count" -eq 0 ]; then
      fail "REPO.md Entry points section lists no tracked file paths"
    fi
  fi
fi

# 8. Profile size budgets (warnings).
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

# 9. SECURITY.md glob budget and trigger rate on recent commits (warnings).
sec_md="$skill_dir/SECURITY.md"
if [ -f "$sec_md" ]; then
  awk '/^## Paths that add this finder$/ { p=1; next } /^## / { p=0 } p { print }' "$sec_md" > "$work/sec_paths_section.md"
  extract_paths_typed "$work/sec_paths_section.md" "STRICT" | cut -f2 | sort -u > "$work/sec_globs.txt"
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

# 10. When the review gate is installed, verify .github/CODEOWNERS covers the skill folder and every REVIEW.md.
if [ -f "$root/.github/workflows/review-gate.yml" ] || [ -f "$root/.github/scripts/review-gate.sh" ]; then
  codeowners="$root/.github/CODEOWNERS"
  if [ ! -r "$codeowners" ]; then
    fail "review gate is installed but .github/CODEOWNERS is missing or unreadable"
  else
    : > "$work/protected_paths.txt"
    [ -n "$rel_skill" ] && printf '%s/SKILL.md\n' "$rel_skill" >> "$work/protected_paths.txt"
    cat "$work/review_mds.txt" >> "$work/protected_paths.txt"

    awk -v owners="$codeowners" '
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
          # Only gate-supported forms count as valid coverage (invalid forms like **/REVIEW.md do not count).
          if (fields < 2 || pattern !~ /^\// || pattern ~ /[?!\\[]/ || stars > 1 || slash ~ /\*/) continue
          pattern = substr(pattern, 2)
          if (stars == 0) { sub(/\/$/, "", pattern); exact[++exacts] = pattern; continue }
          star = index(pattern, "*")
          before[++globs] = substr(pattern, 1, star - 1); after[globs] = substr(pattern, star + 1)
        }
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
      NF && !listed($0) { print $0 }' "$work/protected_paths.txt" > "$work/uncovered.txt"

    while IFS= read -r p; do
      [ -n "$p" ] || continue
      fail ".github/CODEOWNERS does not cover $p (required when review gate is installed)"
    done < "$work/uncovered.txt"
  fi
fi

if [ "$failed" -eq 0 ]; then
  printf 'OK: %s passed all checks (%d warnings)\n' "$skill_dir" "$warnings"
fi
exit "$failed"
