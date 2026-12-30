#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import os
import shutil
import socket
import subprocess

host = socket.gethostname()
user = os.environ.get("USER", "unknown")
print(f"=== GPU & Disk Check: {user}@{host} ===")

checked_devs = set()
for mount in ("/", "/home"):
    if not os.path.exists(mount):
        continue
    dev = os.stat(mount).st_dev
    if dev in checked_devs:
        continue
    checked_devs.add(dev)
    usage = shutil.disk_usage(mount)
    free_gb = usage.free / (1024 ** 3)
    total_gb = usage.total / (1024 ** 3)
    warn = " [WARN: LOW FREE SPACE - AVOID LARGE WRITES]" if free_gb < 80 else ""
    print(f"Disk {mount:5s}: {free_gb:7.1f} GiB free / {total_gb:7.1f} GiB total{warn}")

gpu_cmd = [
    "nvidia-smi",
    "--query-gpu=index,uuid,name,utilization.gpu,memory.used,memory.total,temperature.gpu",
    "--format=csv,noheader,nounits",
]
gpu_out = subprocess.check_output(gpu_cmd, text=True).strip()
gpus = []
uuid_to_idx = {}
for line in gpu_out.splitlines():
    parts = [p.strip() for p in line.split(",")]
    if len(parts) < 7:
        continue
    idx = int(parts[0])
    uuid = parts[1]
    uuid_to_idx[uuid] = idx
    gpus.append({
        "index": idx,
        "name": parts[2],
        "util": int(parts[3]),
        "mem_used": int(parts[4]),
        "mem_total": int(parts[5]),
        "temp": int(parts[6]),
        "procs": [],
    })

proc_cmd = [
    "nvidia-smi",
    "--query-compute-apps=gpu_uuid,pid,used_gpu_memory",
    "--format=csv,noheader,nounits",
]
proc_out = subprocess.check_output(proc_cmd, text=True).strip()
for line in proc_out.splitlines():
    if not line.strip():
        continue
    parts = [p.strip() for p in line.split(",")]
    if len(parts) < 3:
        continue
    uuid, pid, mem = parts[0], parts[1], parts[2]
    owner, etime = "?", "?"
    try:
        ps_out = subprocess.check_output(
            ["ps", "-o", "user=,etime=", "-p", pid],
            text=True,
            stderr=subprocess.DEVNULL,
        ).strip()
        if ps_out:
            toks = ps_out.split()
            owner = toks[0]
            etime = toks[1] if len(toks) > 1 else "?"
    except Exception:
        pass
    idx = uuid_to_idx.get(uuid)
    if idx is not None:
        gpus[idx]["procs"].append(f"{owner}:{pid}({mem}MiB,{etime})")

print("\nIdx | GPU Name                   | Util | VRAM Used / Total (MiB) | Temp | Status               | Processes")
print("-" * 116)
for g in gpus:
    if g["util"] == 0 and g["mem_used"] < 1024:
        g["status"] = "CLEAN_IDLE"
        g["rank"] = (0, g["mem_used"], g["index"])
    elif g["util"] == 0:
        g["status"] = "IDLE_WITH_STALE_VRAM"
        g["rank"] = (1, g["mem_used"], g["index"])
    else:
        g["status"] = "BUSY"
        g["rank"] = (2, g["util"], g["mem_used"], g["index"])
    proc_str = ", ".join(g["procs"]) if g["procs"] else "none"
    print(
        f"{g['index']:>3d} | {g['name'][:26]:<26s} | {g['util']:>3d}% | "
        f"{g['mem_used']:>6d} / {g['mem_total']:<6d} MiB     | {g['temp']:>3d}C | "
        f"{g['status']:<20s} | {proc_str}"
    )

eligible = [g for g in gpus if g["util"] == 0]
if eligible:
    best = sorted(eligible, key=lambda x: x["rank"])[0]
    print(f"\nRECOMMENDED_GPU={best['index']}")
    print(f"EXPORT_HINT=CUDA_VISIBLE_DEVICES={best['index']}")
    if best["status"] == "IDLE_WITH_STALE_VRAM":
        print("NOTE: Compute util is 0% with leftover VRAM. Verify process owner before killing any stale process.")
else:
    print("\nRECOMMENDED_GPU=NONE")
    print("NOTE: All GPUs are actively computing (>0% util). Wait or confirm with the user.")
PY
