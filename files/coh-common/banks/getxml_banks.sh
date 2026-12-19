#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INPUT_DIR="${SCRIPT_DIR}/../../multi_insp-common/banks"

for input_file in "${INPUT_DIR}"/T_*.hdf; do
    base_name="$(basename "${input_file}" .hdf)"
    output_file="${SCRIPT_DIR}/${base_name}.xml"
    echo "Converting ${input_file} -> ${output_file}"
    python "${SCRIPT_DIR}/bank_translation.py" --input-file "${input_file}" --output-file "${output_file}"
done
