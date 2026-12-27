Build or update the thorough-review tier table.

1. Read the shipped `tiers.yml` beside this file, then `~/.config/thorough-review/tiers.yml`, then `.thorough-review/tiers.yml` in the project. Skip any that do not exist.
2. Without Paseo: show the shipped `subagents` map. Write it to the user file only if the user changes it. Write nothing else. Stop.
3. With Paseo: read the `paseo` skill, then call `list_profiles`.
4. Give each profile a family: the prefix of its model id after any `provider/` part, so `litellm-review/qwen4-35b-a3b-complex` → `qwen` (`claude-` → `claude`, `gemini-` → `gemini`, `qwen` → `qwen`; `deepseek`, `glm`, `kimi`, `minimax` likewise), otherwise its provider id. Show each guess and let the user correct it.
5. Propose `SIMPLE`, `MEDIUM` and `COMPLEX` rows from each profile's notes and model. A profile may sit in more than one row. Key order in a row is preference order.
6. Propose `REASONING` empty unless the user names profiles for it. Say that row is used only when they force `REASONING`.
7. Name each of `claude`, `gemini`, `qwen` that has no profile. Say a profile must be created in Paseo. Never create one.
8. Show the whole proposed file and how it differs from the existing target. Write only after an explicit yes: to `~/.config/thorough-review/tiers.yml` by default, to `.thorough-review/tiers.yml` when the user asks for the project file. Write only `tiers`, plus `offsets`, `max-parallel` or `subagents` if the user changed them.
