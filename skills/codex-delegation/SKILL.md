---
name: codex-delegation
description: >-
  Delegate heavy, multi-stage, or long-running coding and ML engineering tasks
  to local or remote Codex CLI (e.g., gpt-6.3-astra with ultra effort), resume
  previous Codex threads, and write high-signal delegation briefs. Use when a
  workload is large enough to hand off to Codex or parallelize across agents.
---

# Codex CLI Delegation Runbook

Use this skill to delegate heavy implementation, sweeping experiments, or
multi-module refactoring to **Codex CLI** (defaulting to `gpt-6.3-astra`,
`--effort ultra`) while keeping planning, review, and verification clean.

## 1. When to Delegate

- **Delegate to Codex**: Long training/evaluation pipelines, multi-file
  refactors, large test-suite fixes, or multi-stage goals that benefit from
  unattended execution and `--subagents`.
- **Keep in the coordinator agent**: Ambiguity resolution, experimental design,
  independent verification of results, and final git/release sign-off.

## 2. Verified Non-Interactive CLI Commands

### Fresh execution (`codex exec`)

```bash
codex exec -m gpt-6.3-astra --effort ultra --subagents \
  -C /path/to/repo -o /path/to/last_message.md - < /path/to/prompt.md
```

### Resume an existing session (`codex exec resume`)

Note: `codex exec resume` inherits the session's workspace and does **not** take
`-C` or `--subagents`; run it from the target repo directory (or pass `--all`):

```bash
codex exec resume <SESSION_ID> -m gpt-6.3-astra --effort ultra \
  -o /path/to/last_message.md - < /path/to/followup.md

# Or continue the most recent session:
codex exec resume --last -m gpt-6.3-astra --effort ultra \
  -o /path/to/last_message.md - < /path/to/followup.md
```

### Platform-Specific Binary Notes

- **Windows local**: VS Code's Codex extension bundles `codex.exe` under
  `%USERPROFILE%\.vscode\extensions\openai.chatgpt-*\bin\windows-x86_64\codex.exe`.
  Never hardcode a versioned folder—auto-discover the newest binary via
  [`scripts/run_codex.ps1`](./scripts/run_codex.ps1).
- **Remote Linux over SSH**: Non-interactive SSH shells often omit
  `~/.local/bin` from `$PATH`; invoke `~/.local/bin/codex` explicitly and wrap
  long jobs in `nohup ... > codex.log 2>&1 &`.

## 3. Local Helper Script (`scripts/run_codex.ps1`)

```powershell
# Dry-run: check discovered codex.exe path and constructed flags
.\scripts\run_codex.ps1 -PromptFile .\brief.md -WorkDir 'C:\path\to\repo' -Subagents -DryRun

# Execute locally
.\scripts\run_codex.ps1 -PromptFile .\brief.md -WorkDir 'C:\path\to\repo' -Subagents

# Resume the latest session
.\scripts\run_codex.ps1 -PromptFile .\followup.md -WorkDir 'C:\path\to\repo' -SessionId last
```

## 4. Concise Delegation Brief Template

Include these 5 parts in every `brief.md` sent to Codex:

1. **Goal**: Exact problem to solve and scope boundaries.
2. **Baseline**: Repo path, branch/commit, and existing files/metrics that must not regress.
3. **Constraints**: Resource rules (max 1 GPU, disk headroom, no touching others' files) and scientific/coding redlines.
4. **Deliverables**: Exact files, scripts, tables, or reports expected.
5. **Verification**: Exact test commands or checks that must pass, plus a concise summary of results and modified files.

## 5. Session Inspection & Credential Safety

- If inspecting local `~/.codex/state_*.sqlite` directly, always open SQLite
  **strictly read-only** (`file:<path>?mode=ro`, `uri=True`) to avoid locking
  active sessions.
- **NEVER** read, print, copy, or commit `~/.codex/auth.json` or any API keys
  in `~/.codex/config.toml`.
