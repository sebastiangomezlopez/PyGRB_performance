#!/bin/bash

export LC_NUMERIC=C

INPUT_PATH="/home/sebastian-gomezlopez/repositories/PyGRB_performance/files/multi_insp-common"
BANK_SIZES=(1 5 10 20 30 40 50 60 70 80 90 100)
N_RUNS=3

RAW_FILE="mi_t_bank_timings_raw.txt"
SUMMARY_FILE="mi_t_bank_timings_summary.txt"

TIME_TMP=$(mktemp)
BANK_TMP=$(mktemp)
trap 'rm -f "$TIME_TMP" "$BANK_TMP"' EXIT

echo "t_bank run elapsed_s user_s sys_s max_rss_kb" > "$RAW_FILE"
echo "t_bank elapsed_mean elapsed_std user_mean user_std sys_mean sys_std max_rss_mean max_rss_std" > "$SUMMARY_FILE"

for i in "${BANK_SIZES[@]}"; do
    t_bank="T_${i}.hdf"
    : > "$BANK_TMP"

    for ((run=1; run<=N_RUNS; run++)); do
        echo "=== Running t_bank=${t_bank} (run ${run}/${N_RUNS}) ==="
        rm -f out.hdf

        /usr/bin/time -o "$TIME_TMP" -f "%e %U %S %M" \
            ./mi_core.sh \
            -input_path "$INPUT_PATH" \
            -ifos H1,L1,V1 \
            -block_dur 512 \
            -seg_dur 256 \
            -t_bank "$t_bank" \
            > "mi_log_T_${i}_run${run}.out" 2>&1

        time_line=$(tail -n 1 "$TIME_TMP")
        echo "${i} ${run} ${time_line}" >> "$RAW_FILE"
        echo "${time_line}" >> "$BANK_TMP"

        [ -f out.hdf ] && mv out.hdf "out_mi_T_${i}_run${run}.hdf"
    done

    awk -v bank="$i" '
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
        printf "%s", bank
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
    }' "$BANK_TMP" >> "$SUMMARY_FILE"
done
