---
name: gpu-server-rules
description: >-
  Enforce shared GPU server usage etiquette: unlimited CPU, max 1 GPU per task
  via CUDA_VISIBLE_DEVICES, 0% compute-utilization GPU selection, safe stale
  VRAM inspection, disk quota checks, and strict multi-user file isolation.
  Use before launching any training, inference, download, or heavy job on a
  shared Linux GPU server.
---

# Shared GPU Server Usage Rules

Follow these operational rules before launching any job on a shared Linux GPU
server.

## 1. Core Resource & Isolation Rules

| Resource | Rule | Practice |
|---|---|---|
| **CPU** | **Unlimited** | Free to use available cores; still set reasonable dataloader `num_workers` on shared NFS storage. |
| **GPU count** | **Max 1 GPU at a time** | Always set `CUDA_VISIBLE_DEVICES=<single_idx>` explicitly. Do not occupy 2+ GPUs unless explicitly approved. |
| **Idle GPU criterion** | **Compute util (`0%`) decides** | Prefer a completely empty GPU (`util == 0%` and lowest VRAM used). If all GPUs hold some VRAM, a card with `utilization.gpu == 0%` is eligible after checking its processes. |
| **Stale VRAM cleanup** | **Check process owner first** | Inspect PIDs with `nvidia-smi --query-compute-apps` and `ps -o user,pid,etime,args -fp <pid>`. Only terminate confirmed stale/zombie processes owned by **your own user**. Never blindly kill another user's job—pick another free card or ask the user first. |
| **Disk headroom** | **Check `df -h` before writing** | Never write datasets, checkpoints, or model caches (`HF_HOME`) into small `/home` or nearly-full partitions. Keep ample free space (e.g., ≥100 GB on main scratch disks). |
| **Multi-user isolation** | **Never touch others' files** | Operate strictly inside your own user directory or explicitly designated project workspace. |

## 2. Automated Single-GPU & Disk Check

Run [`scripts/pick_gpu.sh`](./scripts/pick_gpu.sh) on the target server (either
directly or via `remote-ssh-connect/scripts/ssh_run.ps1`):

```powershell
..\remote-ssh-connect\scripts\ssh_run.ps1 -HostAlias <host-alias> -ScriptFile .\scripts\pick_gpu.sh
```

It displays free space on `/` and `/home` (warning automatically if `< 80 GiB`
free), per-GPU utilization/VRAM/process owners, and outputs
`RECOMMENDED_GPU=<idx>` and `EXPORT_HINT=CUDA_VISIBLE_DEVICES=<idx>`.

## 3. Safe Single-GPU Detached Launch Template

```bash
RUN_DIR=./runs/exp_$(date +%Y%m%d_%H%M%S)
mkdir -p "$RUN_DIR"
export CUDA_VISIBLE_DEVICES=0          # single GPU only
export HF_HOME=/path/to/spacious/cache # keep large caches off small partitions

nohup python3 -u train.py --output_dir "$RUN_DIR" > "$RUN_DIR/stdout.log" 2>&1 &
echo $! > "$RUN_DIR/pid.txt"
```

Monitor non-destructively:

```bash
ps -o user,pid,etime,pcpu,pmem,args -fp "$(cat "$RUN_DIR/pid.txt")"
nvidia-smi -i 0 --query-gpu=index,utilization.gpu,memory.used,memory.total,temperature.gpu --format=csv,noheader
tail -n 30 "$RUN_DIR/stdout.log"
```
