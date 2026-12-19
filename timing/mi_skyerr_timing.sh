#!/bin/bash

export LC_NUMERIC=C

INPUT_PATH="/home/sebastian-gomezlopez/repositories/PyGRB_performance/files/multi_insp-common"
COH_SKY_SUMMARY="sky_error_timings_summary.txt"
SKY_ERRORS=(0.0 5.0 10.0 20.0 30.0 40.0 50.0 60.0 70.0 80.0 89.0)
BANK_FILE="${INPUT_PATH}/banks/T_1.hdf"
N_RUNS=3

channel_h=GWOSC-4KHZ_R1_STRAIN
channel_l=DCH-CLEAN_STRAIN_C02_T1700406_v3
channel_v=GWOSC-4KHZ_R1_STRAIN

h_frame=${INPUT_PATH}/H-H1_GWOSC_4KHZ_R1-1187006835-4096.gwf
l_frame=${INPUT_PATH}/L-L1_CLEANED_HOFT_C02_T1700406_v3-1187008667-4096.gwf
v_frame=${INPUT_PATH}/V-V1_GWOSC_4KHZ_R1-1187006835-4096.gwf

[ -s "$h_frame" ] || wget -P "$INPUT_PATH" "https://gwosc.org/eventapi/html/GWTC-1-confident/GW170817/v3/H-H1_GWOSC_4KHZ_R1-1187006835-4096.gwf"
[ -s "$l_frame" ] || wget -P "$INPUT_PATH" "https://dcc.ligo.org/public/0144/T1700406/003/L-L1_CLEANED_HOFT_C02_T1700406_v3-1187008667-4096.gwf"
[ -s "$v_frame" ] || wget -P "$INPUT_PATH" "https://gwosc.org/eventapi/html/GWTC-1-confident/GW170817/v3/V-V1_GWOSC_4KHZ_R1-1187006835-4096.gwf"

EVENT=1187008882
GPS_START=1187008690
GPS_END=$((GPS_START + 512))
TRIG_START=$((EVENT - 89))
TRIG_END=$((EVENT + 183))

START_PAD=0
END_PAD=0

RAW_FILE="mi_sky_error_timings_raw.txt"
SUMMARY_FILE="mi_sky_error_timings_summary.txt"

TIME_TMP=$(mktemp)
ERR_TMP=$(mktemp)
GRID_TMP=$(mktemp --suffix=.hdf)
trap 'rm -f "$TIME_TMP" "$ERR_TMP" "$GRID_TMP"' EXIT

echo "sky_err run elapsed_s user_s sys_s max_rss_kb sky_points" > "$RAW_FILE"
echo "sky_err elapsed_mean elapsed_std user_mean user_std sys_mean sys_std max_rss_mean max_rss_std sky_points" > "$SUMMARY_FILE"

for err in "${SKY_ERRORS[@]}"; do
    : > "$ERR_TMP"

    sky_points=$(awk -v e="$err" 'NR > 1 && ($1 + 0) == (e + 0) { print $NF; exit }' "$COH_SKY_SUMMARY" 2>/dev/null)
    [[ "$sky_points" =~ ^[0-9]+$ ]] || sky_points=1

    python3 - "$err" "$sky_points" "$GRID_TMP" <<'EOF'
import math, sys
import numpy as np
from pycbc.tmpltbank.sky_grid import SkyGrid

err_deg = float(sys.argv[1])
n = int(sys.argv[2])
out_path = sys.argv[3]

ra0, dec0 = 3.44527994344, -0.408407044967

if n <= 1 or err_deg == 0.0:
    ras = np.array([ra0])
    decs = np.array([dec0])
else:
    r_max = math.radians(err_deg)
    cos_rmax = math.cos(r_max)
    golden_angle = math.pi * (3.0 - math.sqrt(5.0))
    sin_dec0, cos_dec0 = math.sin(dec0), math.cos(dec0)
    sin_ra0, cos_ra0 = math.sin(ra0), math.cos(ra0)

    ras, decs = [], []
    for i in range(n):
        u = (i + 0.5) / n
        cos_theta = 1.0 - u * (1.0 - cos_rmax)
        sin_theta = math.sqrt(max(0.0, 1.0 - cos_theta * cos_theta))
        phi = i * golden_angle

        lx, ly, lz = sin_theta * math.cos(phi), sin_theta * math.sin(phi), cos_theta
        x1 = lx * sin_dec0 + lz * cos_dec0
        y1 = ly
        z1 = -lx * cos_dec0 + lz * sin_dec0

        x = x1 * cos_ra0 - y1 * sin_ra0
        y = x1 * sin_ra0 + y1 * cos_ra0
        z = z1

        ras.append(math.atan2(y, x) % (2.0 * math.pi))
        decs.append(math.asin(max(-1.0, min(1.0, z))))
    ras, decs = np.array(ras), np.array(decs)

SkyGrid(ras, decs, ["H1", "L1", "V1"], 1187008882).write_to_file(out_path)
EOF

    for ((run=1; run<=N_RUNS; run++)); do
        echo "=== Running sky_err=${err}, sky_points=${sky_points} (run ${run}/${N_RUNS}) ==="
        rm -f out.hdf

        /usr/bin/time -o "$TIME_TMP" -f "%e %U %S %M" \
            pycbc_multi_inspiral \
                --verbose \
                --projection left+right \
                --instruments H1 L1 V1 \
                --channel-name \
                    H1:${channel_h} \
                    L1:${channel_l} \
                    V1:${channel_v} \
                --frame-files \
                    H1:"$h_frame" \
                    L1:"$l_frame" \
                    V1:"$v_frame" \
                --trigger-time ${EVENT} \
                --gps-start-time ${GPS_START} \
                --gps-end-time ${GPS_END} \
                --trig-start-time ${TRIG_START} \
                --trig-end-time ${TRIG_END} \
                --sky-grid "$GRID_TMP" \
                --bank-file "${BANK_FILE}" \
                --approximant IMRPhenomD \
                --order -1 \
                --low-frequency-cutoff 30 \
                --sngl-snr-threshold 3.0 \
                --chisq-bins "0.9*get_freq('fSEOBNRv4Peak',params.mass1,params.mass2,params.spin1z,params.spin2z)**(2./3.)" \
                --pad-data 8 \
                --strain-high-pass 25 \
                --sample-rate 4096 \
                --autogating-threshold 100 \
                --autogating-cluster 0.5 \
                --autogating-width 0.25 \
                --autogating-taper 0.25 \
                --autogating-pad 0 \
                --cluster-method window \
                --cluster-window 0.1 \
                --segment-length 256 \
                --segment-start-pad ${START_PAD} \
                --segment-end-pad ${END_PAD} \
                --psd-estimation median \
                --psd-segment-length 32 \
                --psd-segment-stride 8 \
                --psd-num-segments 29 \
                --do-shortslides \
                --slide-shift 1 \
                --output out.hdf \
            > "mi_log_sky_err_${err}_run${run}.out" 2>&1

        time_line=$(tail -n 1 "$TIME_TMP")
        echo "${err} ${run} ${time_line} ${sky_points}" >> "$RAW_FILE"
        echo "${time_line} ${sky_points}" >> "$ERR_TMP"

        [ -f out.hdf ] && mv out.hdf "out_mi_sky_err_${err}_run${run}.hdf"
    done

    awk -v err="$err" '
    {
        n++
        for (i = 1; i <= 4; i++) {
            v = $i + 0
            sum[i] += v
            val[n, i] = v
        }
        sky = $5
    }
    END {
        if (n == 0) exit
        printf "%s", err
        for (i = 1; i <= 4; i++) {
            mean = sum[i] / n
            sq = 0
            for (j = 1; j <= n; j++) {
                d = val[j, i] - mean
                sq += d * d
            }
            sd = (n > 1) ? sqrt(sq / (n - 1)) : 0
            if (i == 4) {
                printf " %.1f %.1f", mean, sd
            } else {
                printf " %.4f %.4f", mean, sd
            }
        }
        printf " %s\n", sky
    }' "$ERR_TMP" >> "$SUMMARY_FILE"
done
