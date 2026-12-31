#!/usr/bin/env bats

load "test_helper"

setup() {
    setup_temp_dir
    init_git_repo "$TEST_TEMP_DIR"
    cd "$TEST_TEMP_DIR"
}

teardown() {
    teardown_temp_dir
}

blend() { "$SCRIPTS_DIR/review-blend.sh" "$@"; }

@test "scope drops specs, snapshots and lockfiles" {
    mkdir -p src specs/001/evidence
    echo code > "src/a b.js"
    echo x > src/a.snap
    echo x > yarn.lock
    echo x > specs/001/evidence/dump.txt
    git add .
    run blend scope
    assert_success
    assert_output --partial '"tier":"SIMPLE"'
    assert_output --partial '"files":["src/a b.js"]'
    refute_output --partial '"tests"'
}

@test "scope exits 2 when everything is filtered out" {
    echo x > yarn.lock
    git add .
    run blend scope
    [ "$status" -eq 2 ]
}

@test "scope tiers by module count and diff size" {
    mkdir a b c
    echo 1 > a/f; echo 1 > b/f; echo 1 > c/f
    git add .
    run blend scope
    assert_output --partial '"tier":"MEDIUM"'
    head -c 200000 /dev/zero | tr '\0' 'x' > a/big
    git add .
    run blend scope
    assert_output --partial '"tier":"COMPLEX"'
    assert_output --partial 'second-code-pass'
}

@test "scope accepts a forced tier and explicit files" {
    echo hi > new.js
    run blend scope --tier REASONING -- new.js
    assert_success
    assert_output --partial '"tier":"REASONING"'
    assert_output --partial '"files":["new.js"]'
}

@test "scope rejects a missing file" {
    run blend scope -- nope.js
    [ "$status" -eq 1 ]
}

@test "arms pairs every Critical with the next arm" {
    run blend arms --id "code:a.js:1" --severity Critical --tier MEDIUM
    assert_success
    [ "${#lines[@]}" -eq 2 ]
    [ "${lines[0]}" != "${lines[1]}" ]
}

@test "arms is stable for a given id" {
    # sha256("abc") starts ba7816bf: arm index 3, not paired
    run blend arms --id abc --severity Important --tier MEDIUM
    assert_output "review-verify-d"
}

@test "arms skips Suggestions, and non-Criticals on SIMPLE" {
    run blend arms --id abc --severity Suggestion --tier COMPLEX
    assert_output ""
    run blend arms --id abc --severity Important --tier SIMPLE
    assert_output ""
}

@test "arms escalates REASONING Criticals first" {
    run blend arms --id abc --severity Critical --tier REASONING
    [ "${lines[0]}" = "review-escalate" ]
    [ "${#lines[@]}" -eq 3 ]
}

@test "log appends escaped JSON lines" {
    run blend log --file specs/f/reviews/verdicts.jsonl --id abc --severity Critical --tier MEDIUM \
        --arm review-verify-a --verdict refuted --reason 'says "no"'
    assert_success
    run cat specs/f/reviews/verdicts.jsonl
    assert_output --partial '"reason":"says \"no\""'
}

@test "log rejects an unknown verdict" {
    run blend log --file v.jsonl --id abc --severity Critical --tier MEDIUM \
        --arm review-verify-a --verdict maybe --reason x
    assert_failure
    [ ! -e v.jsonl ]
}

@test "scope measures the diff in a repo with no commits" {
    git init --quiet fresh
    cd fresh
    echo hello > a.js
    git add a.js
    run blend scope
    assert_success
    refute_output --partial '"tokens":0'
}

@test "scope skips files deleted after an earlier branch commit" {
    git commit --quiet --allow-empty -m base
    git update-ref refs/remotes/origin/main HEAD
    git checkout --quiet -b feat
    echo 1 > staged.js; echo 2 > unstaged.js; echo 3 > kept.js
    git add .
    git commit --quiet -m feat
    git rm --quiet staged.js
    rm unstaged.js
    run blend scope
    assert_success
    assert_output --partial '"files":["kept.js"]'
}

@test "scope normalizes explicit paths before filtering and counting modules" {
    mkdir -p src specs/001
    echo 1 > src/a.js; echo 2 > src/b.js; echo 3 > specs/001/spec.md; echo 4 > cargo.sum
    run blend scope -- ./src/a.js 'src\b.js' ./specs/001/spec.md 'specs\001\spec.md' cargo.sum
    assert_success
    assert_output --partial '"modules":2'
    assert_output --partial '"files":["src/a.js","src/b.js","cargo.sum"]'
}

@test "log records a replacement agent and rejects a bad name" {
    run blend log --file v.jsonl --id abc --severity Critical --tier MEDIUM \
        --arm review-verify-a --verdict refuted --reason x --agent my-verifier
    [ "$status" -eq 0 ]
    grep -q '"agent":"my-verifier"}' v.jsonl
    run blend log --file v.jsonl --id abc --severity Critical --tier MEDIUM \
        --arm review-verify-a --verdict refuted --reason x --agent 'a"b'
    [ "$status" -eq 1 ]
}

@test "digest changes when a file is edited, added or deleted" {
    echo a > a.js; echo b > b.js; git add .; git commit --quiet -m files
    one="$(blend digest)"
    echo more >> a.js; two="$(blend digest)"
    echo new > c.js; three="$(blend digest)"
    rm b.js; four="$(blend digest)"
    [ -n "$one" ]
    [ "$(printf '%s\n' "$one" "$two" "$three" "$four" | sort -u | wc -l)" -eq 4 ]
}

@test "digest ignores commits, staging and review output, and leaves the index alone" {
    echo a > a.js
    before="$(blend digest)"
    run git diff --cached --name-only
    assert_output ""
    mkdir -p specs/001/reviews; echo x > specs/001/reviews/report.md
    [ "$(blend digest)" = "$before" ]
    git add a.js; git commit --quiet -m a
    [ "$(blend digest)" = "$before" ]
}

@test "digest fails outside a repository" {
    cd "$(mktemp -d)"
    run blend digest
    assert_failure
    assert_output --partial 'Not a git repository'
}
