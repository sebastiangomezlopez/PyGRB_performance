import os
import subprocess

files = {
    "G1": "G-G1_GWOSC_4KHZ_R1-1187006835-4096.gwf",
    "H1": "H-H1_GWOSC_4KHZ_R1-1187006835-4096.gwf",
    "L1": "L-L1_CLEANED_HOFT_C02_T1700406_v3-1187008667-4096.gwf",
    "V1": "V-V1_GWOSC_4KHZ_R1-1187006835-4096.gwf",
}

for ifo, gwf in files.items():
    abs_path = os.path.abspath(gwf)
    with open(f"{ifo}.lcf", "w") as f:
        subprocess.run(
            ["lal_path2cache"],
            input=f"{abs_path}\n",
            text=True,
            stdout=f,
            check=True,
        )
