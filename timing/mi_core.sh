#!/bin/bash

# This script executes pycbc_multi_inspiral, leaving the following parameters free:
# Template bank size
# segment duration
# block duration

# usage:
# ./mi_core.sh -input_path /home/sebastian-gomezlopez/repositories/PyGRB_performance/files/multi_insp-common -ifos H1,L1,V1 -block_dur 512 -seg_dur 256 -t_bank T_1.hdf

while [[ $# -gt 0 ]]; do
    case "$1" in
        -input_path)
            # path where the template bank and frames are
            input_path=$(echo "$2" | sed 's:/*$::')
            shift 2
            ;;
        -ifos)
            # Tuple of IFOS, e.g. H1,L1,V1
            IFS=',' read -ra ifos <<< "$2"
            shift 2
            ;;
        -block_dur)
            # Block duration in seconds
            block_dur="$2"
            shift 2
            ;;
        -seg_dur)
            # segment duration
            seg_dur="$2"
            shift 2
            ;;
        -t_bank)
            # template bank basename (NOT the path!)
            BANK_FILE=${input_path}/banks/"$2"
            shift 2
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

echo
echo "Flag -ifos set with values: ${ifos[@]}"
echo "Flag -block_dur set with value: $block_dur"
echo "Flag -seg_dur set with value: $seg_dur"
echo "Flag -t_bank set with value: $BANK_FILE"
echo

# 4 kHz channels and frames around GW170817
channel_h=GWOSC-4KHZ_R1_STRAIN
channel_l=DCH-CLEAN_STRAIN_C02_T1700406_v3
channel_v=GWOSC-4KHZ_R1_STRAIN

h_frame=${input_path}/H-H1_GWOSC_4KHZ_R1-1187006835-4096.gwf
l_frame=${input_path}/L-L1_CLEANED_HOFT_C02_T1700406_v3-1187008667-4096.gwf
v_frame=${input_path}/V-V1_GWOSC_4KHZ_R1-1187006835-4096.gwf

[ -s "$h_frame" ] || wget -P "$input_path" "https://gwosc.org/eventapi/html/GWTC-1-confident/GW170817/v3/H-H1_GWOSC_4KHZ_R1-1187006835-4096.gwf"
[ -s "$l_frame" ] || wget -P "$input_path" "https://dcc.ligo.org/public/0144/T1700406/003/L-L1_CLEANED_HOFT_C02_T1700406_v3-1187008667-4096.gwf"
[ -s "$v_frame" ] || wget -P "$input_path" "https://gwosc.org/eventapi/html/GWTC-1-confident/GW170817/v3/V-V1_GWOSC_4KHZ_R1-1187006835-4096.gwf"

echo "here ${PWD}"
echo "$h_frame"
echo "$l_frame"
echo "$v_frame"

EVENT=1187008882
GPS_START=1187008690
GPS_END=$((GPS_START + block_dur))
TRIG_START=$((EVENT - 89))
TRIG_END=$((EVENT + 183))

START_PAD=0
END_PAD=0

OUTPUT=out.hdf

echo
echo "BLOCK_DUR $((GPS_END - GPS_START))"
echo

echo "running pycbc_multi_inspiral"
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
    --ra '3.44527994344 rad' \
    --dec '-0.408407044967 rad' \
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
    --segment-length "${seg_dur}" \
    --segment-start-pad ${START_PAD} \
    --segment-end-pad ${END_PAD} \
    --psd-estimation median \
    --psd-segment-length 32 \
    --psd-segment-stride 8 \
    --psd-num-segments 29 \
    --do-shortslides \
    --slide-shift 1 \
    --output "${OUTPUT}"
