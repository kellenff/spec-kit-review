# Adversarial Critics Extension for Spec Kit

Adversarial critique of `spec.md` and `plan.md` before implementation. Findings go straight to you; nothing is auto-fixed.

| Command | Reads | Writes (under `specs/<feature>/reviews/`) | Agent | Hook |
|---------|-------|--------|-------|------|
| `/speckit.critic.spec` | spec, constitution | `spec-critique.md` | `review-spec-critic` | after clarify |
| `/speckit.critic.plan` | plan, spec, constitution | `plan-critique.md` | `review-plan-critic` | after plan |

## Installation

```bash
specify extension add --dev /path/to/spec-kit-review/extensions/critic
```

Define the agents named above in your harness. OpenCode and LiteLLM examples are in `../../examples/`. On a SIMPLE feature, decline the plan hook.
