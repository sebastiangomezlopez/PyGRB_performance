import platform
import subprocess
import numpy as np
import matplotlib.pyplot as plt


def get_cpu_name() -> str:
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


#data = np.atleast_1d(
#    np.genfromtxt("sky_error_timings_summary.txt", names=True)
#)
data = np.atleast_1d(
    np.genfromtxt("mi_sky_error_timings_summary.txt", names=True)
)

elapsed_mean = data["elapsed_mean"]
elapsed_std = data["elapsed_std"]
user_mean = data["user_mean"]
user_std = data["user_std"]
sky_points = data["sky_points"]

valid = ~np.isnan(sky_points)
order = np.argsort(sky_points[valid])
sp = sky_points[valid][order]

cpu_name = get_cpu_name()

fig, ax = plt.subplots(figsize=(8.5, 5.8))

ax.errorbar(
    sp, elapsed_mean[valid][order], yerr=elapsed_std[valid][order],
    marker="o", linewidth=2, capsize=4, label="Elapsed (wall)"
)
ax.errorbar(
    sp, user_mean[valid][order], yerr=user_std[valid][order],
    marker="s", linewidth=2, capsize=4, label="User CPU"
)

#title = (
#    f"lalapps_cohptf_inspiral Search Execution Time vs. Sky Grid Size\n"
#    f"CPU: {cpu_name}\n"
#    f"1 template | (block duration, segment duration) = (512, 256) s"
#)
title = (
    f"pycbc_multi_inspiral execution Time vs. Sky Grid Size\n"
    f"CPU: {cpu_name}\n"
    f"1 template | (block duration, segment duration) = (512, 256) s"
)
ax.set_title(title, fontsize=11.5, pad=12, loc="center", multialignment="center")
ax.set_xlabel("Number of Sky Grid Points")
ax.set_ylabel("Time (s)")
ax.set_xscale("log")
# ax.set_yscale("log")
ax.grid(True, which="both", alpha=0.5)
ax.legend()

plt.tight_layout()
#plt.savefig("sky_error_timings.png", dpi=150)
plt.savefig("mi_sky_error_timings.png", dpi=150)
