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
#    np.genfromtxt("t_bank_timings_summary.txt", names=True)
#)
data = np.atleast_1d(
    np.genfromtxt("mi_t_bank_timings_summary.txt", names=True)
)

t_bank = data["t_bank"]
elapsed_mean = data["elapsed_mean"]
elapsed_std = data["elapsed_std"]
user_mean = data["user_mean"]
user_std = data["user_std"]

order = np.argsort(t_bank)
tb = t_bank[order]

cpu_name = get_cpu_name()

fig, ax = plt.subplots(figsize=(8.5, 5.8))

ax.errorbar(
    tb, elapsed_mean[order], yerr=elapsed_std[order],
    marker="o", linewidth=2, capsize=4, label="Elapsed (wall)"
)
ax.errorbar(
    tb, user_mean[order], yerr=user_std[order],
    marker="s", linewidth=2, capsize=4, label="User CPU"
)

title = (
    f"pycbc_multi_inspiral execution Time vs. Template Bank Size\n"
    f"CPU: {cpu_name}\n"
    f"1 sky grid point (sky_err = 0.0°) | (block duration, segment duration) = (512, 256) s"
)
ax.set_title(title, fontsize=11.5, pad=12, loc="center", multialignment="center")
ax.set_xlabel("Number of Templates")
ax.set_ylabel("Time (s)")
ax.grid(True, alpha=0.5)
ax.legend()

plt.tight_layout()
#plt.savefig("t_bank_timings.png", dpi=150)
plt.savefig("mi_t_bank_timings.png", dpi=150)
