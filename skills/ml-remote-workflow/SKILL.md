---
name: ml-remote-workflow
description: >-
  Apply clean engineering and evaluation practices for remote ML/AI research:
  reproducible detached runs, zero data leakage, imbalanced/cross-cohort
  metrics, Windows PowerShell 5.1 SSH pitfalls, and public GitHub privacy
  sanitization. Use when setting up experiments, reviewing metrics, or
  preparing a repository for commit and push.
---

# Remote ML & Research Engineering Workflow

Concise, reusable practices for reproducible ML experiments and clean public
repositories.

## 1. Reproducible Remote Runs

- Never overwrite a frozen baseline folder. Save every new run into an isolated
  directory `runs/<stage>_<YYYYMMDD_HHMMSS>/` with `cmd.sh`, `stdout.log`
  (`python -u`), `pid.txt`, `metrics.json`, and checksums (`sha256sum`) for key
  artifacts.
- Launch long jobs detached (`nohup ... > stdout.log 2>&1 &`) and inspect via
  `ps`, `nvidia-smi`, and `tail`.

## 2. Data Provenance & Anti-Leakage

- Tag dataset origins explicitly (`local_original`, `external_public`,
  `synthetic`, `blind_test`) and never silently mix external cohorts into
  original benchmark tables.
- Fit all scalers, encoders, feature selectors, and decision thresholds
  **strictly on training splits/cohorts**, splitting by subject/patient ID.
- Decouple numeric classification from LLM explanation: keep calibrated
  predictions in the classifier, and let the LLM generate grounded explanations
  plus a clear disclaimer from structured evidence.

## 3. Evaluation Discipline (Anti-Cheat)

- On imbalanced or cross-cohort datasets, never judge by raw Accuracy alone.
  Report **Balanced Accuracy (BA)**, **Sensitivity (Se)**, **Specificity (Sp)**,
  **AUROC**, and **confusion matrices**.
- Back up comparative claims with **paired bootstrap 95% CIs** (`B >= 1000`)
  and verify **negative controls** (label permutation / swap) collapse to ~0.50
  chance level.
- Keep zero-shot, fixed-K shot, and fixed-ratio adaptation regimes strictly
  separated in tables.

## 4. Windows PowerShell 5.1 + Linux Pitfalls

- PowerShell 5.1 does not support `&&` or `||`; chain with `;` and check
  `$LASTEXITCODE`.
- Native `ssh.exe` strips inner double quotes on PowerShell 5.1; pipe scripts
  via stdin (`bash -s` / `python3 -`) and convert `\r\n` to `\n`.
- Non-interactive SSH skips `~/.bashrc`; use explicit interpreter/tool paths.

## 5. Pre-Push Public GitHub Hygiene

Before pushing any public repo:
- Zero passwords, SSH private keys (`*.pem`, `*.key`, `id_ed25519*`), API keys
  (`sk-*`, `ghp_*`), `auth.json`, or raw server IPs.
- Zero personal local paths (`C:\Users\<name>\...`), internal hostnames, or
  personal account aliases.
- Zero raw private datasets or oversized binary weights (`*.pt`, `*.safetensors`,
  `*.sqlite`).
- Confirm static demos/docs use relative paths and clean `git status`.
