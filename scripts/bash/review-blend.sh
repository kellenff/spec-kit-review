#!/usr/bin/env bash
# Deterministic parts of the tiered review: diff filter, tier, verifier arms, verdict log, digest.
#
#   review-blend.sh scope [--tier TIER] [-- FILE...]
#   review-blend.sh arms  --id ID --severity SEVERITY --tier TIER
#   review-blend.sh log   --file PATH --id ID --severity SEVERITY --tier TIER --arm AGENT --verdict VERDICT --reason TEXT [--agent NAME]
#   review-blend.sh digest
#
# EXIT CODES: 0 success, 1 error, 2 nothing to review (scope)

set -eo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

die() { echo "ERROR: $1" >&2; exit "${2:-1}"; }

json_escape() {
    local s="$1"
    s="${s//\\/\\\\}"
    s="${s//\"/\\\"}"
    s="${s//$'\t'/\\t}"
    s="${s//$'\n'/\\n}"
    s="${s//$'\r'/\\r}"
    printf '%s' "$s"
}

json_array() {
    local out="" item
    for item in "$@"; do out+="${out:+,}\"$(json_escape "$item")\""; done
    printf '[%s]' "$out"
}

one_of() {
    local value="$1" allowed
    shift
    for allowed in "$@"; do [[ "$value" == "$allowed" ]] && return 0; done
    return 1
}

check_tier() { one_of "$1" SIMPLE MEDIUM COMPLEX REASONING || die "Invalid tier '$1'"; }
check_severity() { one_of "$1" Critical Important Suggestion || die "Invalid severity '$1'"; }

# Specs are critiqued as artifacts; snapshots, evidence, lockfiles and generated files go to nobody.
excluded() {
    case "$1" in
        *.snap|.specify/bridge-snapshots/*|.specify/reviews/*|specs/*) return 0 ;;
        *.lock|*.lockb|go.sum|*/go.sum) return 0 ;;
        package-lock.json|*/package-lock.json|pnpm-lock.yaml|*/pnpm-lock.yaml|npm-shrinkwrap.json|*/npm-shrinkwrap.json) return 0 ;;
        *.min.js|*.min.css|*.map|*.generated.*|*.g.dart|*.pb.go|*_pb2.py) return 0 ;;
    esac
    return 1
}

cmd_scope() {
    local forced="" explicit=false line detected="" status=0 base="HEAD" default=""
    local input=() files=() dirs=()
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --tier) [[ $# -ge 2 ]] || die "--tier needs a value"; forced="$2"; check_tier "$forced"; shift 2 ;;
            --) shift; explicit=true; input=("$@"); break ;;
            *) die "Unknown option '$1'" ;;
        esac
    done

    local root
    root="$(git rev-parse --show-toplevel 2>/dev/null)" || die "Not a git repository"
    cd "$root"
    export GIT_LITERAL_PATHSPECS=1
    # A repository with no commits yet diffs against the empty tree.
    git rev-parse --verify -q HEAD >/dev/null || base="$(git hash-object -t tree /dev/null)"

    detected="$(bash "$SCRIPT_DIR/detect-changed-files.sh")" || status=$?
    [[ $status -eq 0 || $status -eq 2 ]] || die "Change detection failed"
    while IFS= read -r line; do
        case "$line" in
            "DEFAULT_BRANCH: "*) default="${line#DEFAULT_BRANCH: }" ;;
            "MODE: Feature branch"*) base="$(git merge-base "origin/$default" HEAD)" ;;
            "  "*) $explicit || input+=("${line#  }") ;;
        esac
    done <<< "$detected"

    local f dir chars=0 n
    for f in ${input[@]+"${input[@]}"}; do
        if $explicit; then
            # Backslash is legal in POSIX names, so convert only when the path as typed does not exist.
            [[ -e "$f" ]] || f="${f//\\//}"
            while [[ "$f" == ./* ]]; do f="${f#./}"; done
        fi
        excluded "$f" && continue
        # Detected files deleted since an earlier branch commit have nothing to review.
        $explicit || [[ -e "$f" || -L "$f" ]] || continue
        files+=("$f")
        if git ls-files --error-unmatch -- "$f" >/dev/null 2>&1; then
            n=$(git diff "$base" -- "$f" | wc -c)
        else
            [[ -f "$f" ]] || die "No such file: $f (paths are relative to the repository root)"
            n=$(wc -c < "$f")
        fi
        chars=$((chars + n))
        dir="$(dirname "$f")"
        one_of "$dir" ${dirs[@]+"${dirs[@]}"} || dirs+=("$dir")
    done
    [[ ${#files[@]} -gt 0 ]] || die "No reviewable files after filtering" 2

    # shortcut: a "module" is a parent directory; use package boundaries if tiers look wrong.
    local tokens=$((chars / 4)) modules=${#dirs[@]} tier="$forced"
    if [[ -z "$tier" ]]; then
        if ((tokens < 5000 && modules <= 2)); then tier=SIMPLE
        elif ((tokens < 40000 && modules <= 5)); then tier=MEDIUM
        else tier=COMPLEX
        fi
    fi

    local agents=(code errors)
    [[ "$tier" == SIMPLE ]] || agents+=(tests)
    agents+=(types comments simplify)
    [[ "$tier" == SIMPLE || "$tier" == MEDIUM ]] || agents+=(second-code-pass)

    printf '{"base":"%s","tier":"%s","tokens":%d,"modules":%d,"agents":%s,"files":%s}\n' \
        "$base" "$tier" "$tokens" "$modules" "$(json_array "${agents[@]}")" "$(json_array "${files[@]}")"
}

# Parses --name value pairs into opt_name variables.
parse_opts() {
    local allowed="$1" name
    shift
    while [[ $# -gt 0 ]]; do
        name="${1#--}"
        [[ "$1" == --* ]] && one_of "$name" $allowed || die "Unknown option '$1'"
        [[ $# -ge 2 && -n "$2" ]] || die "$1 needs a value"
        printf -v "opt_$name" '%s' "$2"
        shift 2
    done
    for name in $allowed; do
        local var="opt_$name"
        [[ -n "${!var}" ]] || die "--$name is required"
    done
}

sha256() {
    if command -v sha256sum >/dev/null 2>&1; then sha256sum; else shasum -a 256; fi
}

cmd_arms() {
    local opt_id="" opt_severity="" opt_tier=""
    parse_opts "id severity tier" "$@"
    check_severity "$opt_severity"
    check_tier "$opt_tier"

    [[ "$opt_severity" == Suggestion ]] && return 0
    [[ "$opt_tier" == SIMPLE && "$opt_severity" != Critical ]] && return 0

    local hex n
    hex="$(printf '%s' "$opt_id" | sha256)"
    n=$((16#${hex:0:8}))
    local arms=(a b c d) primary=$((n % 4))

    [[ "$opt_tier" == REASONING && "$opt_severity" == Critical ]] && echo review-escalate
    echo "review-verify-${arms[$primary]}"
    # Paired check: every Critical, and one Important in five.
    if [[ "$opt_severity" == Critical ]] || ((n / 4 % 5 == 0)); then
        echo "review-verify-${arms[$(((primary + 1) % 4))]}"
    fi
}

cmd_log() {
    local opt_file="" opt_id="" opt_severity="" opt_tier="" opt_arm="" opt_verdict="" opt_reason="" opt_agent=""
    local names="file id severity tier arm verdict reason"
    # --agent is optional: it records the subagent that replaced the arm.
    one_of --agent "$@" && names+=" agent"
    parse_opts "$names" "$@"
    [[ "$opt_agent" =~ ^[A-Za-z0-9._/-]*$ ]] || die "Invalid agent '$opt_agent'"
    check_severity "$opt_severity"
    check_tier "$opt_tier"
    one_of "$opt_arm" review-verify-a review-verify-b review-verify-c review-verify-d review-escalate \
        || die "Invalid arm '$opt_arm'"
    one_of "$opt_verdict" confirmed refuted unsure || die "Invalid verdict '$opt_verdict'"

    mkdir -p "$(dirname "$opt_file")"
    local agent_field=""
    [[ -z "$opt_agent" ]] || agent_field=",\"agent\":\"$opt_agent\""
    printf '{"time":"%s","id":"%s","severity":"%s","tier":"%s","arm":"%s","verdict":"%s","reason":"%s"%s}\n' \
        "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$(json_escape "$opt_id")" "$opt_severity" "$opt_tier" \
        "$opt_arm" "$opt_verdict" "$(json_escape "$opt_reason")" "$agent_field" >> "$opt_file"
}

# Prints the git tree id of the working tree, so a gate can tell whether the reviewed content changed.
# It works on a copy of the index. Review output is left out: writing it must not change the digest.
cmd_digest() {
    [[ $# -eq 0 ]] || die "digest takes no options"
    local root index
    root="$(git rev-parse --show-toplevel 2>/dev/null)" || die "Not a git repository"
    cd "$root"
    index="$(git rev-parse --absolute-git-dir)/index"
    DIGEST_TMP="$(mktemp -d)"
    trap 'rm -rf "$DIGEST_TMP"' EXIT
    [[ ! -f "$index" ]] || cp "$index" "$DIGEST_TMP/index"
    export GIT_INDEX_FILE="$DIGEST_TMP/index"
    git -c advice.addEmbeddedRepo=false add -A 2>/dev/null || die "Could not read the working tree"
    git rm -r -q --cached --ignore-unmatch -- specs .specify/reviews
    git write-tree
}

sub="${1:-}"
[[ $# -gt 0 ]] && shift
case "$sub" in
    scope) cmd_scope "$@" ;;
    arms) cmd_arms "$@" ;;
    log) cmd_log "$@" ;;
    digest) cmd_digest "$@" ;;
    *) die "Usage: review-blend.sh scope|arms|log|digest [options]" ;;
esac
