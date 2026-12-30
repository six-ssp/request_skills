# request_skills

一套简洁、通用、无个人隐私信息的 **Agent Skills** 集合，面向远程 GPU 服务器使用、科研/ML 实验工作流以及多 Agent（含 Codex）协同，支持无痛迁移到 **Antigravity、Codex、Claude Code、Cursor、Gemini CLI** 等支持 `skills/<name>/SKILL.md` 规范的工具。

## 包含的 Skills

| Skill | 路径 | 适用场景 |
|---|---|---|
| **remote-ssh-connect** | [`skills/remote-ssh-connect/SKILL.md`](skills/remote-ssh-connect/SKILL.md) | Windows 通过本地 SSH 配置与公钥免密连接远程 Linux 服务器、规避 PowerShell 5.1 引号坑并安全执行脚本 |
| **gpu-server-rules** | [`skills/gpu-server-rules/SKILL.md`](skills/gpu-server-rules/SKILL.md) | 共享 GPU 服务器使用规范：CPU 不限、单任务最多占 1 卡、0% 算力选卡与僵尸显存核查礼仪、磁盘空间与多用户隔离 |
| **codex-delegation** | [`skills/codex-delegation/SKILL.md`](skills/codex-delegation/SKILL.md) | 大任务委派给本地或远程 Codex（如 `gpt-6.3-astra` / `ultra`）非交互执行、断点续跑（`resume`）与任务单编写规范 |
| **ml-remote-workflow** | [`skills/ml-remote-workflow/SKILL.md`](skills/ml-remote-workflow/SKILL.md) | 通用远程科研与 ML 工程方法：后台实验留痕、防数据泄漏与不均衡指标评估、跨平台脚本避坑、GitHub 公开库脱敏 |

## 快速安装

克隆本仓库后，在 Windows PowerShell 中运行 `install.ps1`：

```powershell
# 预览目标目录（不写入）
.\install.ps1 -Target all -DryRun

# 一键安装到 Antigravity (~/.gemini/config/skills)、Codex (~/.codex/skills)、Claude Code (~/.claude/skills)
.\install.ps1 -Target all

# 或仅安装到单个平台：antigravity | codex | claude | cursor | project
.\install.ps1 -Target antigravity
.\install.ps1 -Target project -ProjectPath "C:\path\to\repo"
```

## 本机环境变量（可选）

所有主机名、SSH 配置文件与密钥路径均由调用者在本机自行提供，**不写入仓库**：

- `REMOTE_SSH_CONFIG`：自定义 SSH 配置文件路径（未设置时默认使用 `~/.ssh/config`）
- `REMOTE_SSH_KEY`：公钥免密私钥路径（未设置时默认使用 SSH 配置或 `~/.ssh/id_ed25519`）

## 隐私与安全约定

- 严禁向仓库提交任何密码、私钥（`*.pem`/`*.key`）、SSH 配置文件、API Token、`auth.json`、真实 IP、个人路径或原始数据。
