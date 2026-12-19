#!/bin/bash

export LC_NUMERIC=C

INPUT_PATH="/home/sebastian-gomezlopez/repositories/PyGRB_performance/files/coh-common"
SKY_ERRORS=(0.0 5.0 10.0 20.0 30.0 40.0 50.0 60.0 70.0 80.0 89.0)
N_RUNS=3

RAW_FILE="sky_error_timings_raw.txt"
SUMMARY_FILE="sky_error_timings_summary.txt"
SKY_TMP="sky_points.txt"

TIME_TMP=$(mktemp)
ERR_TMP=$(mktemp)
trap 'rm -f "$TIME_TMP" "$ERR_TMP"' EXIT

echo "sky_err run elapsed_s user_s sys_s max_rss_kb sky_points" > "$RAW_FILE"
echo "sky_err elapsed_mean elapsed_std user_mean user_std sys_mean sys_std max_rss_mean max_rss_std sky_points" > "$SUMMARY_FILE"

for err in "${SKY_ERRORS[@]}"; do
    : > "$ERR_TMP"

    for ((run=1; run<=N_RUNS; run++)); do
        echo "=== Running sky_err=${err} (run ${run}/${N_RUNS}) ==="
        rm -f "$SKY_TMP"

        /usr/bin/time -o "$TIME_TMP" -f "%e %U %S %M" \
            ./coh_core.sh \
            -input_path "$INPUT_PATH" \
            -ifos H1,L1,V1 \
            -block_dur 512 \
            -seg_dur 256 \
            -t_shift 0 \
            -t_bank T_1.xml \
            -sky_err "$err" \
            > "log_sky_err_${err}_run${run}.out" 2>&1

        sky_points=$(tr -d '[:space:]' < "$SKY_TMP" 2>/dev/null)
        sky_points=${sky_points:-NA}

        time_line=$(tail -n 1 "$TIME_TMP")
        echo "${err} ${run} ${time_line} ${sky_points}" >> "$RAW_FILE"
        echo "${time_line} ${sky_points}" >> "$ERR_TMP"

        [ -f out.xml.gz ] && mv out.xml.gz "out_sky_err_${err}_run${run}.xml.gz"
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
