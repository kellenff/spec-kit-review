# Adversarial Review Blend for Spec Kit (non-Anthropic)

Dec 2, 2026 · @Kellen Frodelius-Fujimoto

## The blend at a glance

The blend runs on OpenCode Go, a local model of 14B or fewer parameters, and a rotating set of verifiers, for about **$
16.70 a month** against a $25 budget. Finders and critics draw on Go's $10 allowance. When Go hits a limit, each role
falls through to the same model on OpenRouter. The verifier rotates across four model families until the data shows
which one is the best value. Zero Anthropic models.

| Role                                    | Spec Kit step                                       | Model (effort)                                                 | Billing                                         | Why                                                                  |
|-----------------------------------------|-----------------------------------------------------|----------------------------------------------------------------|-------------------------------------------------|----------------------------------------------------------------------|
| Spec critic                             | after /speckit.clarify                              | GLM-5.3 (high)                                                 | OpenCode Go                                     | Strongest Zhipu model; a different family from the plan critic       |
| Plan critic                             | after /speckit.plan                                 | Qwen4-Max (high)                                               | OpenCode Go                                     | Adds the Alibaba family; race against GPT-6.2 Sol before trusting it |
| Consistency analyzer                    | /speckit.analyze, task verification                 | Local ≤14B model                                               | Free                                            | Mechanical cross-reference; findings go to your gate anyway          |
| Code finder                             | review.code                                         | DeepSeek V4.1 Flash (high)                                     | OpenCode Go                                     | Highest recall on MacroscopeBench                                    |
| Error-handling finder                   | review.errors                                       | DeepSeek V4.1 Flash (high)                                     | OpenCode Go                                     | Same model; cheap high recall                                        |
| Test analyzer, COMPLEX second code pass | review.tests                                        | GLM-5.3 (max)                                                  | OpenCode Go                                     | Most balanced open model on MacroscopeBench                          |
| Type, comment and simplify analyzers    | review.types, review.comments, review.simplify      | Local ≤14B model                                               | Free                                            | Advisory only; never gates                                           |
| Local overflow                          | when a diff will not fit locally                    | GLM-5.3                                                        | OpenCode Go                                     | Escalation only for the largest diffs                                |
| Verifier (skeptic)                      | after any review fan-out, Critical + Important only | Rotation: GPT-6.2 Sol, Gemini 4 Neon, Kimi K3.1 Pro, Qwen4-Max | Sol and Neon pay as you go; Kimi and Qwen on Go | No family shares a finder's; see the bake-off below                  |

Cash per month: OpenCode Go at $10, plus about $6.70 for the Sol and Neon shares of the rotation, paired checks
included. GPT-6.2 Astra and Gemini 4 Carbon remain only for a manual REASONING flag, outside the budget. MiniMax-M3,
GPT-6 Luna and Gemini 3.8 Flash stay out: their review recall is too low.

## What the first week of data changed

Over Nov 25 – Dec 2 (41 slices in 10 repos, from Claude Code, Codex and Antigravity logs), the original frontier blend
would have cost **$25.94** for the week with reviewers reading code only. That is 2.6% of the $1,013 API-equivalent
agent spend. The $25 budget later replaced those models, but five findings about how reviewers are fed and routed still
hold.

1. **Reviewers read a filtered code diff.** Full diffs were 3.3× larger, mostly golden snapshots, spec copies and
   evidence dumps. The largest full input (1.11M tokens) would not fit any reviewer; filtered, the largest is 187K.
2. **Tiers come from measured code-diff size,** computed before dispatch. No slice this week carried a routing label.
3. **Stage needs no router; size gets **one narrow one, which moves oversized diffs off the local model.
4. **Critics read the spec or plan plus the constitution,** because no repo has ADRs yet. Spec plus constitution has a
   median of 5.7K tokens, inside the 8K budget.
5. **Remediation is the real review bill.** Analyze-and-fix loops cost $248 this week, 24% of agent spend and almost 10×
   the original blend. Each false positive the verifier passes buys a remediation turn, so verifier precision now
   matters more than finder price.

## Design principles

1. **Decorrelate from the author.** Claude writes the specs and code, so every reviewer comes from another family.
   Within the blend, a verifier never shares a family with the finder it checks.
2. **Split finding from judging.** Finders are chosen for recall, the verifier for precision. In Kodus, adding
   specialist agents raised recall about 10 points but cut precision about 7 points at 2.5× cost. speckit-review's six
   agents are exactly that heavy mode, so a verifier pass is what keeps the report readable.
3. **Pareto per role, not per blend.** Quality need scales with the cost of a miss; spend scales with input size × how
   often the step runs. Spec and plan are small and run once per feature, and a miss there spreads to every slice, so
   they get the strongest models the Go plan covers, and frontier models under the REASONING flag. Code review runs per
   slice on large diffs, so cheap finders and a precise verifier win.
4. **Advisory where nothing is measured.** Comments, types and simplify have no public benchmark. Their findings never
   block a gate on their own.
5. **Disputed is not deleted.** When the verifier refutes a Critical finding, it stays in the report as disputed with
   both arguments. Precision-first models also have lower recall, so a confident refutation can still be wrong.

## The pipeline

&#91;embedded content: review pipeline · 3 planning checkpoints, 6 review agents, 4-arm verifier rotation\]

Planning checkpoints go straight to you; implementation findings pass the verifier rotation first, and a disputed
Critical is kept for you, never dropped.

## Adversarial steps by stage

Four checkpoints, each with one job and a clear output; only the last one runs speckit-review.

| Checkpoint            | Model                                    | Brief to the reviewer                                                                                               | Blocks the gate when                                 |
|-----------------------|------------------------------------------|---------------------------------------------------------------------------------------------------------------------|------------------------------------------------------|
| Spec critique         | GLM-5.3                                  | Find ambiguity, contradictions, missing edge cases and untestable requirements; emit each as a clarify marker       | Any Critical finding is unresolved                   |
| Plan critique         | Qwen4-Max                                | Attack the architecture: constitution conflicts, hidden coupling, failure modes, slices that cannot run in parallel | Any Critical, or a constitution conflict             |
| Consistency analysis  | Local ≤14B model                         | Cross-check spec ↔ plan ↔ tasks ↔ constitution; after implement, flag tasks marked done with no matching code       | You decide at the gate; the local model only reports |
| Implementation review | speckit-review blend + verifier rotation | Six aspects fan out, then dedupe and verify                                                                         | Any verified Critical                                |

Spec and plan findings go straight to your human gate without a verifier. They are short enough to read yourself, and
you are the better judge of product intent. Plan critique uses a different family from spec critique, so the plan is not
judged by the same blind spots that passed the spec.

## speckit-review on the blend

Run `/speckit.review.run all parallel` with each of the extension's six aspect agents pinned to its own model, then add
one verify step the extension does not ship.

| Aspect command           | What it checks                                                        | Model                    | Output weight    |
|--------------------------|-----------------------------------------------------------------------|--------------------------|------------------|
| /speckit.review.code     | Guideline compliance, bugs, quality                                   | DeepSeek V4.1 Flash (Go) | Gating           |
| /speckit.review.errors   | Silent failures, catch blocks, error logging                          | DeepSeek V4.1 Flash (Go) | Gating           |
| /speckit.review.tests    | Behavioral coverage, critical gaps, test resilience                   | GLM-5.3 (Go)             | Gating           |
| /speckit.review.types    | Encapsulation, invariants, enforcement                                | Local ≤14B model         | Advisory         |
| /speckit.review.comments | Comment accuracy, comment rot                                         | Local ≤14B model         | Advisory         |
| /speckit.review.simplify | Needless complexity, redundant abstractions                           | Local ≤14B model         | Advisory         |
| verify (new)             | Confirm or refute each Critical and Important with file:line evidence | Bake-off rotation        | Decides the gate |

The verify step reads the consolidated report, not the whole diff. For each finding it gets the cited lines plus the
enclosing function, and returns confirmed, refuted or unsure with a one-line reason. A Critical that comes back refuted
or unsure stays in the report marked disputed, for you to settle. Only REASONING slices send it to GPT-6.2 Astra first.
Suggestions skip the verifier entirely; that halves the verifier's cost.

The extension reads the constitution or an equivalent file as review criteria. No repo has ADRs yet, so point it at the
constitution for now, and switch to ADRs when Prograde produces them.

## Verifier bake-off

The verifier decides every gate, so it is chosen by measurement, not benchmark: four arms rotate for four weeks, and the
best value on your own findings wins. Every arm comes from a family none of the finders use.

| Arm | Model         | Billing       | List price (in / out per 1M) | Est. per month at a quarter share           |
|-----|---------------|---------------|------------------------------|---------------------------------------------|
| A   | GPT-6.2 Sol   | Pay as you go | $2 / $10                     | \~$1.80 cash                                |
| B   | Gemini 4 Neon | Pay as you go | $3 / $15                     | \~$2.75 cash                                |
| C   | Kimi K3.1 Pro | OpenCode Go   | $2 / $10                     | \~$1.80 of Go usage, \~12% of the allowance |
| D   | Qwen4-Max     | OpenCode Go   | $1.50 / $4.50                | \~$1 of Go usage, \~7% of the allowance     |

Kimi K3 is left out: it shares a family and an allowance tier with K3.1 Pro, and a fifth arm would thin the data. Swap
it in for D if you would rather compare the two Kimis.

**Assignment.** The coordinator picks the arm, not a LiteLLM shuffle, so every verdict is traceable. Each finding goes
to `arms[hash(finding_id) % 4]`, which balances arms across slices, tiers and severities. Every arm is its own alias,
from `review-verify-a` to `review-verify-d`.

**Paired checks.** Every Critical gets a second verdict from a different arm, and so do 20% of Important findings,
picked by hash. When two arms disagree, the finding goes to you as disputed. Your call becomes the label, and the
disagreements are exactly where the arms differ. Paired checks add about 45% more verifier calls, roughly $2 more cash a
month and 9% more of the Go allowance; the totals at the top include them.

**Labels, from cheapest to most certain:**

1. Your decision on each disputed finding at the gate.
2. A confirmed finding you dismiss at the gate counts as a false confirmation.
3. A confirmed finding whose fix you keep, with tests passing, counts as a true confirmation.
4. A refuted finding whose cited lines get a bug-fix commit within 30 days counts as a false refutation.

**Value per arm.** Expected cost per verdict = price + P(false confirmation) × cost of one remediation loop + P(false
refutation) × your penalty for a missed bug. Take the remediation cost from your agent logs; last week's analyze-and-fix
loops cost $248. Set the miss penalty yourself, higher for Criticals. Also track latency and the wrongly-refuted rate on
Criticals alone.

**Decision.** At about 120 verified findings a week, each arm gets about 30 verdicts a week. After four weeks, roughly
120 per arm, drop any arm that is worse on both cost and error. That is enough to see differences of about 10–15 points
in error rate, not finer. Keep the winner, plus the runner-up as the paired check on Criticals. Rerun the bake-off when
a candidate ships a new version. False-refutation labels can arrive up to 30 days after a verdict, so recheck the choice
a month after the cut-over.

**Later, optionally:** once labels flow automatically, LiteLLM's `adaptive: true` can Thompson-sample within a verifier
pool and shift traffic toward the winner without a manual cut-over.

## Scale review to the change tier

The coordinator computes the tier from the filtered code diff before it dispatches anything, because the tier decides
which agents run. Labels from the routing helper win when present; none existed this week.

| Tier      | Rule (filtered code diff)            | Slices last week | Implementation review                                | Verifier                                       | Spec / plan critique                     |
|-----------|--------------------------------------|------------------|------------------------------------------------------|------------------------------------------------|------------------------------------------|
| SIMPLE    | under 5K tokens, 2 or fewer modules  | 7                | errors + code on DeepSeek V4.1 Flash; local advisory | Criticals only, two arms each                  | Skip plan critique                       |
| MEDIUM    | under 40K tokens, 5 or fewer modules | 29               | Full blend                                           | One arm per finding; two on Criticals          | GLM-5.3 spec, Qwen4-Max plan             |
| COMPLEX   | anything larger                      | 5                | Full blend, plus a second code pass on GLM-5.3       | One arm per finding; two on Criticals          | GLM-5.3 spec, Qwen4-Max plan             |
| REASONING | manual flag only, outside the budget | 0                | As COMPLEX                                           | Rotation, plus GPT-6.2 Astra on every Critical | Gemini 4 Carbon spec, GPT-6.2 Astra plan |

Tiering saves little money: SIMPLE cost $0.20 for the whole week. Its value is speed on small changes. COMPLEX is where
the money goes: 5 slices made up 47% of last week's original cost.

## Evidence behind the code-review picks

The two public review benchmarks disagree on absolute recall by about 2×, but agree on the shape. OpenAI models are the
most precise, DeepSeek V4.1 Flash is the cheapest high-recall finder, and Kimi and GLM find the most bugs among open
models.

| Model               | Kodus recall | Kodus precision | Kodus $/PR | Macroscope recall | Macroscope precision | Macroscope $/review | Role here                                                           |
|---------------------|--------------|-----------------|------------|-------------------|----------------------|---------------------|---------------------------------------------------------------------|
| Kimi K3.1 Pro       | 68.6%        | 49.1%           | $1.24      | 66.7% (K3, max)   | 80.3%                | $2.82               | Verifier arm C (K3.1 Pro, on Go)                                    |
| GPT-6.1 Sol         | 43.0%        | 62.7%           | $0.79      | —                 | —                    | —                   | Verifier arm A (as 6.2 Sol)                                         |
| GPT-6 Astra (max)   | —            | —               | —          | 67.8%             | 91.7%                | $7.87               | REASONING only (as 6.2 Astra)                                       |
| GLM-5.3             | 41.3%        | 43.5%           | $1.17      | 76.4% (max)       | 78.4%                | $3.86               | Tests, spec critic, overflow (on Go)                                |
| DeepSeek V4.1 Flash | 40.5%        | 43.4%           | $0.13      | 77.5% (high)      | 64.6%                | $0.38               | Code + error finder                                                 |
| GLM-5.3 Flash       | 35.5%        | 39.8%           | $0.10      | —                 | —                    | —                   | Not used; a cheaper swap for GLM-5.3 if the Go allowance runs short |
| Qwen3.8-27B         | 28.1%        | 51.5%           | $0.20      | —                 | —                    | —                   | Over the 14B limit                                                  |
| MiniMax-M3          | 19.8%        | 38.1%           | $0.15      | —                 | —                    | —                   | Excluded                                                            |
| GPT-6 Luna          | 6.6%         | 61.5%           | $0.02      | —                 | —                    | —                   | Excluded                                                            |

Kodus: 30 merged PRs, 121 bugs, one run per model, recall interval about ±20 points. Its answer key was built by Claude
Opus 5.5, which may favor Claude-like findings. Macroscope: over 12,000 mined bugs plus clean control commits, three
runs averaged.

No public review numbers exist yet for Gemini 4, GPT-6.2 or Qwen4-Max. Those slots rest on general coding rank and
price, so calibrate them first.

## Wiring it through your LiteLLM gateway

Give every role a stable alias on the gateway, so harness configs name roles and the model behind a role can change
without touching Spec Kit. None of the model ids below is confirmed: check the Go ids at its /v1/models endpoint and the
OpenRouter ids in its model list.

```yaml
# No YAML anchors: every entry spells out its own settings.
# OpenCode Go entries: check model ids at https://opencode.ai/inference/go/v1/models.
#   User-Agent: Go asks for your own user agent.
#   Costs set to 0: Go is a flat plan, so it stays off the budget key.
# OpenRouter entries: every pay-as-you-go call, plus same-model twins used only when Go refuses.

model_list:
  # --- Critics (OpenCode Go) ---
  - model_name: review-spec-critic
    litellm_params:
      model: openai/glm-5.3
      reasoning_effort: high
      api_base: https://opencode.ai/inference/go/v1
      api_key: os.environ/OPENCODE_GO_API_KEY
      extra_headers: { User-Agent: kellen-review/1.0 }
      input_cost_per_token: 0
      output_cost_per_token: 0
  - model_name: review-plan-critic
    litellm_params:
      model: openai/qwen4-max
      reasoning_effort: high
      api_base: https://opencode.ai/inference/go/v1
      api_key: os.environ/OPENCODE_GO_API_KEY
      extra_headers: { User-Agent: kellen-review/1.0 }
      input_cost_per_token: 0
      output_cost_per_token: 0

  # --- Finders (OpenCode Go) ---
  - model_name: review-code
    litellm_params:
      model: openai/deepseek-v4.1-flash
      reasoning_effort: high
      api_base: https://opencode.ai/inference/go/v1
      api_key: os.environ/OPENCODE_GO_API_KEY
      extra_headers: { User-Agent: kellen-review/1.0 }
      input_cost_per_token: 0
      output_cost_per_token: 0
  - model_name: review-errors
    litellm_params:
      model: openai/deepseek-v4.1-flash
      reasoning_effort: high
      api_base: https://opencode.ai/inference/go/v1
      api_key: os.environ/OPENCODE_GO_API_KEY
      extra_headers: { User-Agent: kellen-review/1.0 }
      input_cost_per_token: 0
      output_cost_per_token: 0
  - model_name: review-tests          # also the COMPLEX second code pass
    litellm_params:
      model: openai/glm-5.3
      reasoning_effort: max
      api_base: https://opencode.ai/inference/go/v1
      api_key: os.environ/OPENCODE_GO_API_KEY
      extra_headers: { User-Agent: kellen-review/1.0 }
      input_cost_per_token: 0
      output_cost_per_token: 0
  - model_name: review-overflow
    litellm_params:
      model: openai/glm-5.3
      api_base: https://opencode.ai/inference/go/v1
      api_key: os.environ/OPENCODE_GO_API_KEY
      extra_headers: { User-Agent: kellen-review/1.0 }
      input_cost_per_token: 0
      output_cost_per_token: 0

  # --- Local: types, comments, simplify, analyze ---
  - model_name: review-local
    litellm_params:
      model: lm_studio/<your-14b-or-smaller-model>
      api_base: http://<host>:1234/v1
    model_info:
      max_input_tokens: <tested window>

  # --- Verifier bake-off arms ---
  - model_name: review-verify-a       # OpenRouter
    litellm_params:
      model: openrouter/openai/gpt-6.2-sol
      reasoning_effort: high
      api_key: os.environ/OPENROUTER_API_KEY
      extra_body: { provider: { data_collection: deny } }
  - model_name: review-verify-b       # OpenRouter
    litellm_params:
      model: openrouter/google/gemini-4-neon
      reasoning_effort: high
      api_key: os.environ/OPENROUTER_API_KEY
      extra_body: { provider: { data_collection: deny } }
  - model_name: review-verify-c       # OpenCode Go
    litellm_params:
      model: openai/kimi-k3.1-pro
      reasoning_effort: high
      api_base: https://opencode.ai/inference/go/v1
      api_key: os.environ/OPENCODE_GO_API_KEY
      extra_headers: { User-Agent: kellen-review/1.0 }
      input_cost_per_token: 0
      output_cost_per_token: 0
  - model_name: review-verify-d       # OpenCode Go
    litellm_params:
      model: openai/qwen4-max
      reasoning_effort: high
      api_base: https://opencode.ai/inference/go/v1
      api_key: os.environ/OPENCODE_GO_API_KEY
      extra_headers: { User-Agent: kellen-review/1.0 }
      input_cost_per_token: 0
      output_cost_per_token: 0
  - model_name: review-escalate       # REASONING flag only; OpenRouter
    litellm_params:
      model: openrouter/openai/gpt-6.2-astra
      reasoning_effort: high
      api_key: os.environ/OPENROUTER_API_KEY
      extra_body: { provider: { data_collection: deny } }

  # --- OpenRouter twins: same model as the Go alias they back up ---
  - model_name: review-deepseek-or
    litellm_params:
      model: openrouter/deepseek/deepseek-v4.1-flash
      reasoning_effort: high
      api_key: os.environ/OPENROUTER_API_KEY
      extra_body: { provider: { data_collection: deny } }
  - model_name: review-glm-or
    litellm_params:
      model: openrouter/z-ai/glm-5.3
      reasoning_effort: high
      api_key: os.environ/OPENROUTER_API_KEY
      extra_body: { provider: { data_collection: deny } }
  - model_name: review-qwen-or
    litellm_params:
      model: openrouter/qwen/qwen4-max
      reasoning_effort: high
      api_key: os.environ/OPENROUTER_API_KEY
      extra_body: { provider: { data_collection: deny } }
  - model_name: review-kimi-or
    litellm_params:
      model: openrouter/moonshotai/kimi-k3.1-pro
      reasoning_effort: high
      api_key: os.environ/OPENROUTER_API_KEY
      extra_body: { provider: { data_collection: deny } }

router_settings:
  num_retries: 0               # a Go limit refusal should fall through at once
  fallbacks:
    - review-code: [ review-deepseek-or ]
    - review-errors: [ review-deepseek-or ]
    - review-tests: [ review-glm-or ]
    - review-overflow: [ review-glm-or ]
    - review-spec-critic: [ review-glm-or ]
    - review-plan-critic: [ review-qwen-or ]
    - review-verify-c: [ review-kimi-or ]
    - review-verify-d: [ review-qwen-or ]
```

Every Go-backed alias falls back to the same model on OpenRouter, so a Go limit changes the bill, not the reviewer or
the bake-off labels. Check the OpenRouter model ids before use. Leave Go's Extra Usage off: with it on, Go never refuses
and the OpenRouter twins never run. Go also needs a stable `x-opencode-session` header on every conversation; have
LiteLLM forward the client's, which your earlier OpenCode session-header work covers. OpenRouter does not need it.

Keep these aliases out of adaptive routing: the role, not the router, picks the model here. Tag each call with the
feature and checkpoint, so Honeycomb can show cost per confirmed finding.

**Harness.** The extension's docs do not describe any model setting. The cleanest route is OpenCode: define one agent
per aspect in opencode.json, each pointing at its alias, and let `/speckit.review.run all parallel` dispatch them. First
read the extension's command files to confirm how it names and launches its subagents. Claude Code subagents only take
Anthropic model names, so routing them to this blend needs gateway alias tricks; avoid that. Add
`/speckit.review.verify` as a small custom command after the run.

**Coordinator.** `/speckit.review.run` does not filter diffs, compute tiers, rotate verifiers or log verdicts, so this
design needs a thin wrapper command of your own. It builds the filtered diff, computes the tier, and calls the aspect
commands with that file list as their scope; the extension accepts scope instructions and then skips its own change
detection. It then dedupes the findings, assigns verifier arms, and writes each verdict to a log the bake-off can score.

**Diff filter.** Before dispatch, the coordinator builds the review diff from code, tests and config only. It drops
golden `*.snap` files, `.specify/bridge-snapshots/` and `specs/*/evidence/`, which the baseline found inflating diffs.
It also drops lockfiles and generated files; that part is my addition, not measured. Specs still go to the critics, not
to the code reviewers.

**Routers.** Under the budget, only one auto\_router earns its place:

- **No router for stage.** Each Spec Kit command already knows whether it is spec, plan or analyze work, so it calls its
  alias directly.
- **No router for the code finder.** Every tier now uses DeepSeek V4.1 Flash, so there is nothing to choose between.
- **No router for fan-out.** The tier decides which agents run, and a router picks one model per call, so the
  coordinator computes the tier itself.
- **`review-local-routed`** keeps all four local roles on the ≤14B model until a prompt will not fit. With
  context-window escalation on, LiteLLM moves only those calls up a tier, to GLM-5.3 on OpenCode Go. The largest
  filtered input last week was 187K tokens.

```yaml
  - model_name: review-local-routed
    litellm_params:
      model: auto_router/complexity_router
      complexity_router_default_model: review-local
      complexity_router_config:
        classifier_type: custom
        classifier_plugin: classifiers.always_simple
        classifier_fallback: default_model
        enable_context_window_escalation: true
        tiers:
          SIMPLE: review-local
          MEDIUM: review-overflow
          COMPLEX: review-overflow
          REASONING: review-overflow
```

```python
# classifiers.py, next to the LiteLLM config
class AlwaysSimple:
    async def classify(self, context):
        return "SIMPLE"


always_simple = AlwaysSimple()
```

Point the OpenCode types, comments, simplify and analyze agents at `review-local-routed`. The COMPLEX second code pass
calls `review-tests` with the code brief. Leave `session_affinity` off, since each review is a single call. Keep one
local model loaded for all four roles, so the review run never waits on a model swap.

## What to build: five pieces

OpenCode does let each subagent name its own model, so the blend is five small pieces. Each one only names the piece
below it: Spec Kit commands name agents, agents name LiteLLM aliases, and aliases name models.

| # | Piece                                              | Lives in                                                             | Status                                                       |
|---|----------------------------------------------------|----------------------------------------------------------------------|--------------------------------------------------------------|
| 1 | LiteLLM aliases and fallbacks                      | LiteLLM `config.yaml`                                                | Defined in the wiring section above                          |
| 2 | OpenCode provider and subagents                    | `~/.config/opencode/opencode.jsonc` and `~/.config/opencode/agents/` | Defined below                                                |
| 3 | speckit-review augmentation                        | This extension and `examples/preset/`                                | Built                                                        |
| 4 | Preset that hands `/speckit.analyze` to a subagent | A Spec Kit preset                                                    | Sketched below; check the manifest against the presets guide |
| 5 | Extension for the spec and plan critics            | A Spec Kit extension                                                 | Sketched below                                               |

### 2. OpenCode provider and subagents

Register the gateway once as an OpenAI-compatible provider. Each key in `models` is a LiteLLM alias, so an agent's model
reads `litellm/<alias>`.

```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "providers": {
    "litellm": {
      "name": "LiteLLM",
      "env": ["LITELLM_REVIEW_KEY"],            // the max_budget: 15 virtual key
      "package": "@opencode/ai/providers/openai-compatible",
      "settings": { "baseURL": "https://<your-gateway>/v1" },
      "models": {
        "review-spec-critic": {}, "review-plan-critic": {},
        "review-code": {}, "review-errors": {}, "review-tests": {},
        "review-local-routed": {},
        "review-verify-a": {}, "review-verify-b": {},
        "review-verify-c": {}, "review-verify-d": {},
        "review-escalate": {}
      }
    }
  }
}
```

Each subagent is one Markdown file; the body is its system prompt. All share the same read-only frontmatter and differ only
in model and brief, except the two critics, which may also edit `specs/*/reviews/*`:

```markdown
---
description: Adversarial code reviewer. Finds bugs and guideline violations in a scoped diff.
mode: subagent
model: litellm/review-code
permissions:
  - action: edit
    resource: "*"
    effect: deny
---

You are an adversarial reviewer. Review only the files you are given.
Report each finding as: severity (Critical / Important / Suggestion), file:line, one-line claim, evidence.
Do not fix anything. Do not praise. If you find nothing, say so.
```

| Agent file                                                    | Model                             | Used by |
|---------------------------------------------------------------|-----------------------------------|---------|
| `review-spec-critic.md`                                       | `litellm/review-spec-critic`      | Piece 5 |
| `review-plan-critic.md`                                       | `litellm/review-plan-critic`      | Piece 5 |
| `review-analyze.md`                                           | `litellm/review-local-routed`     | Piece 4 |
| `review-code.md`                                              | `litellm/review-code`             | Piece 3 |
| `review-errors.md`                                            | `litellm/review-errors`           | Piece 3 |
| `review-tests.md`                                             | `litellm/review-tests`            | Piece 3 |
| `review-types.md`, `review-comments.md`, `review-simplify.md` | `litellm/review-local-routed`     | Piece 3 |
| `review-verify-a.md` to `review-verify-d.md`                  | `litellm/review-verify-a` to `-d` | Piece 3 |
| `review-escalate.md`                                          | `litellm/review-escalate`         | Piece 3 |
| `review-budget.md`                                            | `local/<model>`, no gateway       | Piece 3 |

Reasoning effort is set on the LiteLLM alias, so the agents need no variant.

### 3. speckit-review augmentation

Two changes:

1. **Pin each aspect to its agent.** The preset in `examples/preset/` wraps the six `speckit.review.*` aspect commands
   and adds `agent: review-code` (and so on). OpenCode runs a command in a child session when its agent has
   `mode: subagent`. The base extension names no agent, so other users are unaffected.
2. **Add an entry point.** `/speckit.review.blend` calls the `review-blend` script for the filtered file list, tier and
   agents, dispatches the subagents at most three at a time, merges findings, then runs `/speckit.review.verify`, which
   takes verifier arms from the script and logs each verdict. See `commands/blend.md` and `commands/verify.md`.

Hashing and arm assignment live in the script; merging duplicate findings is still left to the model.

### 4. Preset: `/speckit.analyze` on a named subagent

A preset can replace a core command file. This one ships a copy of the stock analyze command with one added frontmatter
line, `agent: review-analyze`.

```yaml
# preset.yml (analyze entry only; the full file is examples/preset/preset.yml)
schema_version: "1.0"
preset:
  id: "review-blend"
  name: "Review blend"
  version: "0.1.0"
  description: "Runs /speckit.analyze on the review-analyze subagent"
provides:
  templates:
    - type: "command"
      name: "speckit.analyze"
      file: "commands/speckit.analyze.md"
      description: "Analyze, delegated to the review-analyze subagent"
      replaces: "speckit.analyze"
requires:
  speckit_version: ">=0.1.0"
```

Spec Kit passes `agent` through when it writes Markdown command files for OpenCode, but not in skills mode.

### 5. Extension: spec and plan critics

Two commands and two hooks. Spec Kit offers each hook after the core command finishes.

```yaml
# extension.yml
schema_version: "1.0"
extension:
  id: "critic"
  name: "Adversarial critics"
  version: "0.1.0"
  description: "Adversarial critique of spec.md and plan.md by non-Anthropic models"
  category: "docs"
  effect: "read-only"
requires:
  speckit_version: ">=0.1.0"
provides:
  commands:
    - name: "speckit.critic.spec"
      file: "commands/spec.md"
      description: "Critique spec.md; emit findings as clarify markers"
    - name: "speckit.critic.plan"
      file: "commands/plan.md"
      description: "Critique plan.md against the spec and constitution"
hooks:
  after_clarify:
    command: "speckit.critic.spec"
    optional: true
    prompt: "Run the adversarial spec critique?"
  after_plan:
    command: "speckit.critic.plan"
    optional: true
    prompt: "Run the adversarial plan critique?"
```

Each command file carries `agent: review-spec-critic` or `agent: review-plan-critic`, reads the feature's `spec.md` or
`plan.md` plus `.specify/memory/constitution.md`, and writes `specs/<feature>/reviews/spec-critique.md` or
`plan-critique.md`. On a SIMPLE feature, decline the plan hook. The same frontmatter question from piece 4 applies here.

## Budget: $25 a month

Cash spend is about $16.70 a month: OpenCode Go at $10 and about $6.70 for the pay-as-you-go verifier arms. That leaves
about $8 of the $25 for overflow and heavy weeks. Go's allowance, not dollars, is the constraint to watch.

**How Go's allowance works.** The paid models share one allowance. Each model has a monthly limit that shows what it
would use on its own: about $200 of usage for GLM-5.3, $100 for DeepSeek V4.1 Flash, and $15 for Kimi K3.1 Pro or
Qwen4-Max. Those limits come from a third-party tracker; confirm them in the console. A 5-hour window is capped at 20%
of the month and a week at 50%.

| Use, at last week's volume                                             | Go usage per month | Share of the allowance |
|------------------------------------------------------------------------|--------------------|------------------------|
| DeepSeek V4.1 Flash: code and errors                                   | \~$7.75            | \~8%                   |
| GLM-5.3: tests, spec critic, second code pass, overflow                | \~$26              | \~13%                  |
| Qwen4-Max: plan critic                                                 | \~$1               | \~7%                   |
| Kimi K3.1 Pro and Qwen4-Max: verifier arms C and D, with paired checks | \~$4               | \~27%                  |
| **Total**                                                              |                    | **\~55%**              |

| Cash item                                                                | Est. per month              |
|--------------------------------------------------------------------------|-----------------------------|
| OpenCode Go                                                              | $10.00                      |
| GPT-6.2 Sol and Gemini 4 Neon: verifier arms A and B, with paired checks | \~$6.70                     |
| OpenRouter overflow when Go refuses                                      | $0 normally; capped at \~$8 |
| **Total**                                                                | **\~$16.70, at most $25**   |

**When Go hits a limit,** each alias falls through to the same model on OpenRouter, so reviews never stall. At last
week's volume, Go usage is about 55% of the monthly allowance. Overflow should only happen on a heavy day that crosses
the 5-hour cap (20% of the month) or in a month with double the volume. If everything ran on OpenRouter, the Go-backed
roles would cost about $39 a month at list price, so the $8 cap covers about six days of full overflow.

**Caps.** Put every review call on one LiteLLM virtual key with `max_budget: 15` and `budget_duration: 30d`; the Go
deployments are priced at zero, so only the verifier arms and OpenRouter count against it. All pay-as-you-go traffic now
goes through OpenRouter, so set a $15 credit limit on the OpenRouter key as a second backstop. OpenRouter's fee on
credit purchases comes out of that $15. If the LiteLLM key runs dry, the coordinator drops to local-only review and
marks the report budget-limited. When the bake-off ends, the verifier cost falls to whichever arm wins.

## Calibrate before trusting it

Treat the table as a hypothesis: run it through router-bench on your own repositories and keep a model only if no
alternative beats it on both cost and the role's metric.

1. **Build a seeded set.** Take 20–30 merged diffs from your own repos with bugs that were later fixed, add
   mutation-injected bugs, and add clean control commits. Without the controls, precision cannot be measured.
2. **Race each slot.** Run the pick plus one or two challengers per role, three runs each; single runs swing recall by
   about 20 points. Good challengers: GLM-5.3 against DeepSeek V4.1 Flash for code, Kimi K3.1 Pro against GLM-5.3 for
   tests, GPT-6.2 Sol against Qwen4-Max for plan critique; the verifier is chosen by the bake-off above.
3. **Score by role.** Finders on recall and cost per true finding; the verifier on how many real bugs it wrongly
   refutes; spec and plan critics on findings you accept at the gate.
4. **Judge outside the loop.** The judge should come from a family that is neither the finder nor the verifier, or be
   you for the spec and plan stages.
5. **Shadow for two weeks.** Run the blend as advisory beside your current review, logging to Honeycomb, before it gates
   anything. The verifier bake-off starts in this shadow period, so its first two weeks decide no gates.
6. **Re-race on new releases.** Several of these models are under a month old; the frontier moves quarterly.

## Risks and open questions

- **Code leaves your network.** OpenCode Go serves most of these models from US and European regions with 0-day
  retention, but DeepSeek V4.1 Flash needs Go's Global regions turned on, and OpenRouter overflow can land on other
  providers. That is fine for personal repos. For work repos, check policy; a work-safe variant uses only OpenAI, Google
  and the local model.
- **Verifier over-refutes.** A precision-first verifier can discard real bugs. Keep refuted Criticals visible as
  disputed, and track the wrongly-refuted rate.
- **Thin evidence for new models.** Gemini 4, GPT-6.2 and Qwen4-Max have no public review benchmarks, and Qwen4-Max's
  launch numbers are self-reported.
- **Token cost scales by six.** Each speckit-review agent reads the changed files on its own. Tier scaling and prompt
  caching are the main controls.
- **Slow tests slot.** GLM-5.3 at max effort took a median 12.5 minutes per review on Macroscope. That is fine in
  parallel mode, slow in sequential mode.
- **Resolved:** speckit-review commands can be pinned without forking, using a `wrap` preset (piece 3).

* **Remediation loops dwarf review.** Analyze-and-fix work cost $248 last week; the #2 session ($118) was fixing High
  and Critical findings. Only fix verified findings, cap fix iterations per slice, and track cost per remediated
  finding.
* **Local window.** The four local roles share one local model. Escalation only works if `max_input_tokens` on that
  deployment is set to what it can really hold.
* **COMPLEX and REASONING are too small to calibrate.** Last week had 5 COMPLEX slices and 0 REASONING; rerun the
  baseline after more weeks of data.

- **Less finder diversity.** Code and errors now both run on DeepSeek, so their blind spots overlap; GLM-5.3 on tests is
  the only other family among the finders. If verified bugs start slipping through, try GLM-5.3 as a second code finder
  on MEDIUM slices first; it draws on the Go allowance, not cash.
- **Local model choice.** Your earlier delegation tests found Gemma 4 E4B stronger than Qwen3.5-9B; race both on the
  seeded set for the four local roles. The ≤14B limit is read as total parameters. If you meant active parameters, Gemma
  4 26B A4B also qualifies. Consistency analysis is the hardest local role: if the local model misses seeded gaps, move
  analyze to DeepSeek V4.1 Flash on Go, about 1% of the allowance.
- **Budget cap behavior.** A hard key budget fails calls instead of degrading them. The coordinator has to catch that
  error and fall back to local-only review, or reviews stop at the end of a heavy month.

* **Go limits come from a tracker.** The per-model monthly limits used here come from a third-party plan tracker, not
  OpenCode's docs. Confirm them in the console before the first full month.
* **Plan terms can change.** Go's model list, limits and client rules have changed before. Keep the OpenRouter twins
  configured and the budget caps in place even when they go unused.
* **Small bake-off samples.** About 120 verdicts per arm after four weeks can separate large differences only. If two
  arms stay within the noise, keep the cheaper one.

- **OpenRouter privacy differs from Go.** Go keeps 0-day retention for most of these models; OpenRouter depends on which
  provider serves the call. The config denies providers that collect data; also turn on zero-retention routing in your
  OpenRouter settings if you want the same guarantee.

## Sources

- [speckit-review extension page](https://speckit-community.github.io/extensions/review)
- [Kodus: best LLMs for code review, 13 models](https://kodus.io/en/best-llms-for-code-review/)
- [Kodus: open-source LLMs for code review](https://kodus.io/en/open-source-llms-for-code-review/)
- [MacroscopeBench code review leaderboard, Dec 1 2026 snapshot](https://macroscope.com/content/ai-code-review-benchmark-best-models)
- [BenchLM coding rankings, December 2026](https://benchlm.ai/coding)
- [Morph: best AI model for coding, November 2026](https://www.morphllm.com/best-ai-model-for-coding)
- [GPT-6.2 Astra and Sol pricing](https://aicatchup.com/news/openai-gpt-6-2-astra-sol)
- [Gemini 4 Hydrogen vs Argon vs Carbon pricing](https://smartscope.blog/en/blog/gemini-4-hydrogen-vs-argon-vs-carbon-differences-2026/)
- [Qwen4-Max pricing and access](https://www.developersdigest.tech/blog/qwen4-max-alibaba-flagship-api-2026)
- [OpenCode Go docs](https://opencode.ai/docs/go/)
- [Coding plan tracker: Go per-model limits and prices](https://jia.je/kb/en/software/coding_plan.html)
- [LiteLLM auto routing](https://docs.litellm.ai/docs/proxy/auto_routing)
