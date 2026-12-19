import platform
import subprocess
import numpy as np
import matplotlib.pyplot as plt


def get_cpu_name() -> str:
    # Read /proc/cpuinfo first (avoids platform.processor() returning just "x86_64" on Linux)
    try:
        with open("/proc/cpuinfo", "r", encoding="utf-8") as f:
            for line in f:
                if line.startswith("model name"):
                    return " ".join(line.split(":", 1)[1].split())
    except OSError:
        pass

    try:
        out = subprocess.check_output(["lscpu"], text=True)
        for line in out.splitlines():
            if line.startswith("Model name:"):
                return " ".join(line.split(":", 1)[1].split())
    except Exception:
        pass

    return platform.processor() or "Unknown CPU"


data = np.atleast_1d(
    np.genfromtxt("seg_dur_timings_summary.txt", names=True)
)
#data = np.atleast_1d(
#    np.genfromtxt("mi_seg_dur_timings_summary.txt", names=True)
#)

seg_dur = data["seg_dur"]
elapsed_mean = data["elapsed_mean"]
elapsed_std = data["elapsed_std"]
user_mean = data["user_mean"]
user_std = data["user_std"]

cpu_name = get_cpu_name()

fig, ax = plt.subplots(figsize=(8.5, 5.8))

ax.errorbar(
    seg_dur, elapsed_mean, yerr=elapsed_std,
    marker="o", linewidth=2, capsize=4, label="Elapsed (wall)"
)
ax.errorbar(
    seg_dur, user_mean, yerr=user_std,
    marker="s", linewidth=2, capsize=4, label="User CPU"
)

#title = (
#    f"Execution Time vs. Segment Duration\n"
#    f"{cpu_name}\n 1 template, 1 skygrid point | block duration = 1024 s"
title = (
    f"lalapps_cohptf_inspiral execution Time vs. Segment Duration\n"
    f"{cpu_name}\n 1 template, 1 skygrid point | block duration = 1024 s"
)
ax.set_title(title, fontsize=11.5, pad=12, loc="center", multialignment="center")
ax.set_xlabel("Segment Duration (s)")
ax.set_ylabel("Time (s)")
ax.set_xticks(seg_dur)
ax.grid(True)
ax.legend()

plt.tight_layout()
plt.savefig("seg_dur_timings.png", dpi=150)
#plt.savefig("mi_seg_dur_timings.png", dpi=150)
