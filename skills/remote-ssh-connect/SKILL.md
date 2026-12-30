---
name: remote-ssh-connect
description: >-
  Connect from Windows to remote Linux servers over SSH (direct or jump host)
  using non-interactive public-key authentication, transfer files, and run
  remote shell/Python scripts reliably without Windows PowerShell 5.1 quoting
  bugs. Use whenever the user asks to connect to a remote server, run remote
  commands, check remote status, or sync files.
---

# Remote SSH Connection Runbook (Windows -> Linux)

Use this skill to run commands and scripts on remote Linux servers cleanly from
Windows without interactive password prompts or shell-escaping failures.

## 1. Non-Interactive Key Auth Pattern

Keep host aliases, jump-host (`ProxyJump`) rules, and `known_hosts` inside your
local SSH config (standard `~/.ssh/config` or a custom config path via
`$env:REMOTE_SSH_CONFIG`). Never hardcode passwords, IPs, or private keys in
code or git.

```powershell
# Standard non-interactive public-key invocation
ssh.exe -o BatchMode=yes -o PubkeyAuthentication=yes -o PreferredAuthentications=publickey <host-alias> "hostname; whoami"

# If using a custom SSH config file (run from its directory so relative known_hosts paths work)
ssh.exe -F "<path-to-ssh-config>" -o BatchMode=yes -o PubkeyAuthentication=yes -o PreferredAuthentications=publickey -i "$env:USERPROFILE\.ssh\id_ed25519" <host-alias> "hostname; whoami"
```

## 2. Avoid Windows PowerShell 5.1 Quoting Bugs

Windows PowerShell 5.1 strips inner double quotes when passing command strings
to native `ssh.exe`. **Never pass complex Python or quoted bash directly in a
command-line argument.** Always pipe scripts via stdin (`bash -s` / `python3 -`)
with LF (`\n`) line endings, or use [`scripts/ssh_run.ps1`](./scripts/ssh_run.ps1):

```powershell
# One-liner using default ~/.ssh/config (or $env:REMOTE_SSH_CONFIG)
.\scripts\ssh_run.ps1 -HostAlias <host-alias> -Command 'hostname; df -h /'

# Execute a local bash or Python script cleanly over stdin (zero quoting issues)
.\scripts\ssh_run.ps1 -HostAlias <host-alias> -ScriptFile .\task.sh
.\scripts\ssh_run.ps1 -HostAlias <host-alias> -PythonFile .\check.py

# Explicitly specify a custom SSH config file and identity key
.\scripts\ssh_run.ps1 -HostAlias <host-alias> -SshConfig 'C:\path\to\custom.ssh' -IdentityFile "$env:USERPROFILE\.ssh\id_ed25519" -Command 'nvidia-smi'
```

## 3. File Transfer (`scp.exe`)

```powershell
# Upload
scp.exe -o BatchMode=yes .\local_file.py <host-alias>:~/tmp/

# Download
scp.exe -o BatchMode=yes <host-alias>:~/project/summary.csv .\
```
(Add `-F "<custom.ssh>"` and `-i "<key>"` when using a non-default SSH config.)

## 4. Common Pitfalls

1. **Non-interactive `$PATH`**: Remote `~/.bashrc` is not sourced by non-interactive SSH. Call explicit binary paths (e.g., `~/venvs/ml/bin/python`, `~/.local/bin/codex`) rather than assuming `$PATH`.
2. **Relative `known_hosts` in custom config**: Always `Push-Location` into the SSH config's parent directory before running `ssh.exe -F` (`ssh_run.ps1` handles this automatically).
3. **Unprotected key warning on Windows**: Store SSH private keys inside `%USERPROFILE%\.ssh\` with ACL restricted to your own Windows user, not in `Downloads`.
4. **Reverse-tunnel jump hosts**: If a server is reached via a relay host's local reverse-tunnel port, always connect through `ProxyJump` defined in the SSH config rather than hitting the public IP's forwarded port directly.
