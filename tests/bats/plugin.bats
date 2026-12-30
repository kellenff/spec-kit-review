#!/usr/bin/env bats

load "test_helper"

@test "plugin manifest is valid and its setup command file exists" {
    run cat "$PROJECT_ROOT/.claude-plugin/plugin.json"
    assert_success
    assert_valid_json "$output"
    assert_equal "$(json_field "$output" name)" "thorough-review"
    src="$(echo "$output" | python3 -c "import json,sys; print(json.load(sys.stdin)['commands']['setup']['source'])")"
    assert_equal "$src" "./skills/thorough-review/setup.md"
    [ -f "$PROJECT_ROOT/$src" ]
}

@test "marketplace lists the plugin at the repository root" {
    run cat "$PROJECT_ROOT/.claude-plugin/marketplace.json"
    assert_success
    assert_valid_json "$output"
    entry="$(echo "$output" | python3 -c "import json,sys; p=json.load(sys.stdin)['plugins'][0]; print(p['name'], p['source'])")"
    assert_equal "$entry" "thorough-review ./"
}

@test "shipped tier table has empty tiers, the family cap and the fallback models" {
    t="$PROJECT_ROOT/skills/thorough-review/tiers.yml"
    grep -Eq '^tiers: \{\}$' "$t"
    grep -Eq '^max-parallel: \{qwen: 1\}$' "$t"
    grep -Eq '^subagents: \{SIMPLE: haiku, MEDIUM: sonnet, COMPLEX: opus, REASONING: fable\}$' "$t"
}

@test "the spec-kit files the skill reads still exist" {
    for f in commands/code.md commands/errors.md commands/tests.md commands/types.md \
             commands/comments.md commands/simplify.md commands/tasks.md commands/alignment.md \
             scripts/bash/review-blend.sh scripts/powershell/review-blend.ps1; do
        [ -f "$PROJECT_ROOT/$f" ]
    done
}

@test "alignment command is declared in extension.yml, has frontmatter, and hides authorship" {
    f="$PROJECT_ROOT/commands/alignment.md"
    [ -f "$f" ]
    head -1 "$f" | grep -q '^---$'
    grep -q '^description:' "$f"
    for sev in Critical Important Suggestion; do
        grep -qF -- "$sev" "$f"
    done
    run grep -iE '\b(claude|opus|sonnet|haiku|fable|anthropic)\b' "$f"
    assert_failure
    grep -A1 'name: "speckit.review.alignment"' "$PROJECT_ROOT/extension.yml" \
        | grep -q 'file: "commands/alignment.md"'
}

@test "skill is named thorough-review, links its files and carries the labels" {
    s="$PROJECT_ROOT/skills/thorough-review"
    grep -q '^name: thorough-review$' "$s/SKILL.md"
    for word in code-review.md artifact.md author.md setup.md tiers.yml single-family in-chat \
                alignment 'Task context' '~/.config/thorough-review/tiers.yml' '.thorough-review/tiers.yml'; do
        grep -qF -- "$word" "$s/SKILL.md"
    done
}

@test "skill files use no Claude-only path variables and name both scripts" {
    s="$PROJECT_ROOT/skills/thorough-review"
    run grep -rE 'CLAUDE_(PLUGIN_ROOT|SKILL_DIR|PLUGIN_DATA)' "$s"
    assert_failure
    grep -rq 'scripts/bash/review-blend.sh' "$s"
    grep -rq 'scripts/powershell/review-blend.ps1' "$s"
}

@test "code review reference carries its file formats and labels" {
    f="$PROJECT_ROOT/skills/thorough-review/code-review.md"
    for word in '# Findings:' 'No findings.' '# Verdict' 'review-escalate' 'same-family pair' \
                'below-author' '- author:' 'Confirmed' 'Disputed' 'Refuted' 'Unverified' 'Advisory' \
                'alignment' 'Task context' '--no-renames --diff-filter=MD' 'trusted Task context' \
                'Gate: clear' 'Gate: blocked by' 'Gate: incomplete' \
                'gatekeeper' 'gate.md' 'scope.md' 'decisions.md' '.failed.md' 'digest'; do
        grep -qF -- "$word" "$f"
    done
}

@test "artifact reference uses one critic and never a committee" {
    f="$PROJECT_ROOT/skills/thorough-review/artifact.md"
    run grep -qi 'committee' "$f"
    assert_failure
    grep -qF -- '-critique.md' "$f"
    grep -qF 'Prompt alignment' "$f"
    grep -qF 'Task context' "$f"
}

@test "speckit.implement always loads the test rules through a declared command" {
    m="$PROJECT_ROOT/extension.yml"
    grep -A2 '^  before_implement:$' "$m" | grep -q 'command: "speckit.review.test-rules"'
    grep -A2 '^  before_implement:$' "$m" | grep -q 'optional: false'
    grep -A1 'name: "speckit.review.test-rules"' "$m" | grep -q 'file: "commands/test-rules.md"'
    [ -f "$PROJECT_ROOT/commands/test-rules.md" ]
}

@test "speckit.tasks always loads the task rules, and the test rules cover the refactor task" {
    m="$PROJECT_ROOT/extension.yml"
    grep -A2 '^  before_tasks:$' "$m" | grep -q 'command: "speckit.review.task-rules"'
    grep -A2 '^  before_tasks:$' "$m" | grep -q 'optional: false'
    grep -A1 'name: "speckit.review.task-rules"' "$m" | grep -q 'file: "commands/task-rules.md"'
    [ -f "$PROJECT_ROOT/commands/task-rules.md" ]
    grep -q '^## Refactor each story$' "$PROJECT_ROOT/commands/test-rules.md"
}

@test "specify, clarify, plan, tasks and implement each offer the thorough review as an optional hook" {
    m="$PROJECT_ROOT/extension.yml"
    for step in specify clarify plan tasks implement; do
        grep -A2 "^  after_$step:\$" "$m" | grep -q 'command: "speckit.review.thorough"'
        grep -A2 "^  after_$step:\$" "$m" | grep -q 'optional: true'
    done
    grep -A1 'name: "speckit.review.thorough"' "$m" | grep -q 'file: "commands/thorough.md"'
    grep -qF '.specify/extensions/review/skills/thorough-review/SKILL.md' "$PROJECT_ROOT/commands/thorough.md"
    [ -f "$PROJECT_ROOT/skills/thorough-review/SKILL.md" ]
}

@test "artifact critiques cut first, remember findings and end in a reviewer's gate" {
    s="$PROJECT_ROOT/skills/thorough-review"
    for word in 'constitution.md' '## Cut' '## Settled' '- review: ' '- size: ' '- reviewed: ' \
                '-reviewed.md' 'git hash-object' 'Gate: ready' 'Gate: revise' 'Gate: incomplete'; do
        grep -qF -- "$word" "$s/artifact.md"
    done
    grep -q '^## 10. Gates$' "$s/SKILL.md"
}
