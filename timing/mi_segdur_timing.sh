#!/bin/bash

export LC_NUMERIC=C

INPUT_PATH="/home/sebastian-gomezlopez/repositories/PyGRB_performance/files/multi_insp-common"
SEG_DURS=(64 128 256 512 1024)
T_BANK="T_1.hdf"
N_RUNS=3

RAW_FILE="mi_seg_dur_timings_raw.txt"
SUMMARY_FILE="mi_seg_dur_timings_summary.txt"

TIME_TMP=$(mktemp)
SEG_TMP=$(mktemp)
trap 'rm -f "$TIME_TMP" "$SEG_TMP"' EXIT

echo "seg_dur run elapsed_s user_s sys_s max_rss_kb" > "$RAW_FILE"
echo "seg_dur elapsed_mean elapsed_std user_mean user_std sys_mean sys_std max_rss_mean max_rss_std" > "$SUMMARY_FILE"

for seg_dur in "${SEG_DURS[@]}"; do
    : > "$SEG_TMP"

    for ((run=1; run<=N_RUNS; run++)); do
        echo "=== Running seg_dur=${seg_dur} (run ${run}/${N_RUNS}) ==="
        rm -f out.hdf

        /usr/bin/time -o "$TIME_TMP" -f "%e %U %S %M" \
            ./mi_core.sh \
            -input_path "$INPUT_PATH" \
            -ifos H1,L1,V1 \
            -block_dur 1024 \
            -seg_dur "$seg_dur" \
            -t_bank "$T_BANK" \
            > "mi_log_seg_dur_${seg_dur}_run${run}.out" 2>&1

        time_line=$(tail -n 1 "$TIME_TMP")
        echo "${seg_dur} ${run} ${time_line}" >> "$RAW_FILE"
        echo "${time_line}" >> "$SEG_TMP"

        [ -f out.hdf ] && mv out.hdf "out_mi_seg_dur_${seg_dur}_run${run}.hdf"
    done

    awk -v seg="$seg_dur" '
    {
        n++
        for (i = 1; i <= 4; i++) {
            v = $i + 0
            sum[i] += v
            val[n, i] = v
        }
    }
    END {
        if (n == 0) exit
        printf "%s", seg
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
        printf "\n"
    }' "$SEG_TMP" >> "$SUMMARY_FILE"
done
