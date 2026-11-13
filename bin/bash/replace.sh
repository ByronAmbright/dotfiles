#!/bin/bash

# ============================================================================
# Bulk string replacement tool: replaces text in file names and content
# based on a config file. Respects .gitignore (including nested repos and
# subdirectories). Previews all changes and prompts for confirmation.
#
# Usage: replace.sh [-c CONFIG_FILE] [-g GLOB] [-y] [TARGET_DIR]
# ============================================================================

# set -euo pipefail
# shopt -s globstar extglob nullglob  # enable ** glob patterns

readonly SCRIPT_NAME="$(basename "$0")"
readonly MAX_PREVIEW_LINES=20  # max changed lines shown per file in preview

TEMP_DIR=""
cleanup() {
    [[ -n "${TEMP_DIR:-}" && -d "${TEMP_DIR:-}" ]] && rm -rf "$TEMP_DIR"
}
trap cleanup EXIT

# Defaults
TARGET_DIR="."
CONFIG_FILE="${HOME}/.config/replacements.conf"
AUTO_APPLY=false
GLOB_PATTERNS=()

usage() {
    echo "Usage: $SCRIPT_NAME [-c CONFIG_FILE] [-g GLOB]... [-y] [TARGET_DIR]"
    echo ""
    echo "Options:"
    echo "  -c, --config  Config file (default: ~/.config/replacements.conf)"
    echo "  -g, --glob    Only process files matching this glob (repeatable)"
    echo "                Matched against filename and full path."
    echo "                Example: -g '*.ts' -g 'src/**/*.yaml'"
    echo "  -y, --yes     Apply changes without prompting"
    echo "  -h, --help    Show this help"
    echo ""
    echo "Config format: one FROM=TO replacement per line; # for comments"
    exit 0
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -c|--config) CONFIG_FILE="$2"; shift 2 ;;
        -g|--glob)   GLOB_PATTERNS+=("$2"); shift 2 ;;
        -y|--yes)    AUTO_APPLY=true; shift ;;
        -h|--help)   usage ;;
        -*)          echo "Error: unknown option: $1" >&2; usage ;;
        *)           TARGET_DIR="$1"; shift ;;
    esac
done

TARGET_DIR="$(cd "$TARGET_DIR" && pwd)"

# Validate inputs
[[ -d "$TARGET_DIR" ]] || { echo "Error: '$TARGET_DIR' is not a directory" >&2; exit 1; }
[[ -f "$CONFIG_FILE" ]] || {
    echo "Error: config file '$CONFIG_FILE' not found" >&2
    echo "Create it with lines in the format: FROM=TO" >&2
    exit 1
}

# ---------------------------------------------------------------------------
# Load replacements from config file
# Format: FROM=TO  (one per line, # = comment)
# ---------------------------------------------------------------------------
FROM_PATTERNS=()
TO_PATTERNS=()

while IFS= read -r line || [[ -n "${line:-}" ]]; do
    [[ "${line:-}" =~ ^[[:space:]]*# ]] && continue  # skip comments
    [[ -z "${line// }" ]] && continue                # skip blank lines
    from="${line%%=*}"
    to="${line#*=}"
    FROM_PATTERNS+=("$from")
    TO_PATTERNS+=("$to")
done < "$CONFIG_FILE"

[[ ${#FROM_PATTERNS[@]} -gt 0 ]] || { echo "Error: no replacements found in '$CONFIG_FILE'" >&2; exit 1; }

# ---------------------------------------------------------------------------
# Glob filter
# Matched against filename and full path so both '*.ts' and 'src/**/*.yaml' work.
# No globs = all files pass through.
# ---------------------------------------------------------------------------
matches_any_glob() {
    local file="$1" name pattern
    [[ ${#GLOB_PATTERNS[@]} -eq 0 ]] && return 0
    name="$(basename "$file")"
    for pattern in "${GLOB_PATTERNS[@]}"; do
        # shellcheck disable=SC2254
        [[ "$name" == $pattern || "$file" == $pattern ]] && return 0
    done
    return 1
}

# ---------------------------------------------------------------------------
# Git support
# ---------------------------------------------------------------------------
GIT_ROOT=""
IN_GIT_REPO=false
if git -C "$TARGET_DIR" rev-parse --is-inside-work-tree &>/dev/null; then
    GIT_ROOT="$(git -C "$TARGET_DIR" rev-parse --show-toplevel)"
    IN_GIT_REPO=true
fi

enumerate_files() {
    if $IN_GIT_REPO; then
        git -C "$GIT_ROOT" ls-files -z \
            --cached --others --exclude-standard \
            -- "$TARGET_DIR" \
        | while IFS= read -r -d '' rel; do
            printf '%s\0' "${GIT_ROOT}/${rel}"
        done
    else
        find "$TARGET_DIR" -type f -print0
    fi
}

enumerate_all_paths() {
    if $IN_GIT_REPO; then
        git -C "$GIT_ROOT" ls-files -z \
            --cached --others --exclude-standard \
            -- "$TARGET_DIR" \
        | while IFS= read -r -d '' rel; do
            abs="${GIT_ROOT}/${rel}"
            printf '%s\0' "$abs"
            dir="$(dirname "$abs")"
            while [[ "$dir" == "$TARGET_DIR"* && "$dir" != "$TARGET_DIR" ]]; do
                printf '%s\0' "$dir"
                dir="$(dirname "$dir")"
            done
            printf '%s\0' "$TARGET_DIR"
        done | sort -rz -u
    else
        find "$TARGET_DIR" -depth -print0
    fi
}

# ---------------------------------------------------------------------------
# Helper functions
# ---------------------------------------------------------------------------
is_binary() {
    file -b "$1" 2>/dev/null | grep -qiE 'binary|executable|ELF|compiled|image|archive|compressed'
}

needs_str_replacement() {
    local str="$1" from
    for from in "${FROM_PATTERNS[@]}"; do
        [[ "$str" == *"$from"* ]] && return 0
    done
    return 1
}

apply_str_replacements() {
    local str="$1" i
    for i in "${!FROM_PATTERNS[@]}"; do
        str="${str//${FROM_PATTERNS[$i]}/${TO_PATTERNS[$i]}}"
    done
    echo "$str"
}

count_hits() {
    local file="$1" total=0 n from
    for from in "${FROM_PATTERNS[@]}"; do
        n=$(grep -oF "$from" "$file" 2>/dev/null | wc -l) || true
        total=$((total + n))
    done
    echo "$total"
}

file_has_hits() {
    local file="$1" from
    for from in "${FROM_PATTERNS[@]}"; do
        grep -qF "$from" "$file" 2>/dev/null && return 0
    done
    return 1
}

build_sed_script() {
    local sedfile="$1" i from to
    for i in "${!FROM_PATTERNS[@]}"; do
        from="${FROM_PATTERNS[$i]}"
        to="${TO_PATTERNS[$i]}"
        from="${from//\\/\\\\}"; from="${from//\//\\/}"; from="${from//&/\\&}"
        to="${to//\\/\\\\}";     to="${to//\//\\/}";     to="${to//&/\\&}"
        echo "s/${from}/${to}/g" >> "$sedfile"
    done
}

# Prints a before/after diff of changed lines in a file.
# Uses the pre-built SED_SCRIPT to compute the replacement inline.
# Shows at most MAX_PREVIEW_LINES changed lines; summarises the rest.
preview_file_changes() {
    local file="$1" lineno=0 shown=0 total_changed=0 line new_line

    # First pass: count total changed lines so we can report how many are hidden
    while IFS= read -r line; do
        new_line="$(echo "$line" | sed -f "$SED_SCRIPT")"
        [[ "$line" != "$new_line" ]] && total_changed=$((total_changed + 1))
    done < "$file"

    # Second pass: print up to MAX_PREVIEW_LINES changes
    while IFS= read -r line; do
        lineno=$((lineno + 1))
        new_line="$(echo "$line" | sed -f "$SED_SCRIPT")"
        if [[ "$line" != "$new_line" ]]; then
            if [[ $shown -lt $MAX_PREVIEW_LINES ]]; then
                printf "    \033[31m- %4d %s\033[0m\n" "$lineno" "$line"
                printf "    \033[32m+ %4d %s\033[0m\n" "$lineno" "$new_line"
                shown=$((shown + 1))
            fi
        fi
    done < "$file"

    local hidden=$(( total_changed - shown ))
    if [[ $hidden -gt 0 ]]; then
        echo "    ... and $hidden more line(s)"
    fi
}

# ---------------------------------------------------------------------------
# Scan phase — build sed script and collect planned changes
# ---------------------------------------------------------------------------
TEMP_DIR="$(mktemp -d)"
SED_SCRIPT="${TEMP_DIR}/replacements.sed"
build_sed_script "$SED_SCRIPT"

echo "============================================================================"
echo "Scanning:  $TARGET_DIR"
echo "Config:    $CONFIG_FILE"
printf "Rules:     "
for i in "${!FROM_PATTERNS[@]}"; do
    printf "'%s' -> '%s'" "${FROM_PATTERNS[$i]}" "${TO_PATTERNS[$i]}"
    [[ $i -lt $(( ${#FROM_PATTERNS[@]} - 1 )) ]] && printf ", "
done
echo ""
if [[ ${#GLOB_PATTERNS[@]} -gt 0 ]]; then
    printf "Globs:     "
    printf "'%s' " "${GLOB_PATTERNS[@]}"
    echo ""
fi
if $IN_GIT_REPO; then
    echo "Git:       respecting .gitignore (root: $GIT_ROOT)"
else
    echo "Git:       not a git repo, processing all files"
fi
echo "============================================================================"
echo ""

CONTENT_FILES=()
CONTENT_COUNTS=()
RENAME_FROM=()
RENAME_TO=()

while IFS= read -r -d '' file; do
    [[ -f "$file" ]]         || continue
    matches_any_glob "$file" || continue
    is_binary "$file"        && continue
    file_has_hits "$file"    || continue
    count=$(count_hits "$file")
    [[ $count -gt 0 ]]       || continue
    CONTENT_FILES+=("$file")
    CONTENT_COUNTS+=("$count")
done < <(enumerate_files)

# Note: glob filter does not apply to renames — all non-ignored names are checked
while IFS= read -r -d '' path; do
    [[ -e "$path" ]] || continue
    name="$(basename "$path")"
    needs_str_replacement "$name" || continue
    new_name="$(apply_str_replacements "$name")"
    RENAME_FROM+=("$path")
    RENAME_TO+=("$(dirname "$path")/${new_name}")
done < <(enumerate_all_paths)

# ---------------------------------------------------------------------------
# Preview
# ---------------------------------------------------------------------------
echo "--- Content replacements ---"
if [[ ${#CONTENT_FILES[@]} -eq 0 ]]; then
    echo "  (none)"
else
    for i in "${!CONTENT_FILES[@]}"; do
        echo "  ${CONTENT_FILES[$i]}  (${CONTENT_COUNTS[$i]} occurrence(s))"
        preview_file_changes "${CONTENT_FILES[$i]}"
        echo ""
    done
fi

echo "--- File/directory renames ---"
if [[ ${#RENAME_FROM[@]} -eq 0 ]]; then
    echo "  (none)"
else
    for i in "${!RENAME_FROM[@]}"; do
        echo "  ${RENAME_FROM[$i]}"
        echo "    -> ${RENAME_TO[$i]}"
    done
fi

echo ""
total_content=${#CONTENT_FILES[@]}
total_renames=${#RENAME_FROM[@]}

if [[ $total_content -eq 0 && $total_renames -eq 0 ]]; then
    echo "No changes to make."
    exit 0
fi

echo "Total: $total_content file(s) with content changes, $total_renames rename(s)"
echo ""

# ---------------------------------------------------------------------------
# Confirm
# ---------------------------------------------------------------------------
if ! $AUTO_APPLY; then
    read -rp "Apply these changes? [y/N] " confirm
    [[ "$confirm" == "y" || "$confirm" == "Y" ]] || { echo "Aborted."; exit 0; }
fi

# ---------------------------------------------------------------------------
# Apply content changes
# ---------------------------------------------------------------------------
echo ""
echo "--- Applying content replacements ---"
for file in "${CONTENT_FILES[@]}"; do
    sed -i '' -f "$SED_SCRIPT" "$file"
    echo "  [done] $file"
done

# ---------------------------------------------------------------------------
# Apply renames
# ---------------------------------------------------------------------------
echo ""
echo "--- Applying renames ---"
for i in "${!RENAME_FROM[@]}"; do
    if [[ -e "${RENAME_FROM[$i]}" ]]; then
        mv "${RENAME_FROM[$i]}" "${RENAME_TO[$i]}"
        echo "  [done] ${RENAME_FROM[$i]} -> ${RENAME_TO[$i]}"
    fi
done

echo ""
echo "============================================================================"
echo "Done."
echo "============================================================================"
