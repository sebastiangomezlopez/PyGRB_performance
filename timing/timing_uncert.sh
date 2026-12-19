# 1. Check whether timing uncertainty is exposed as a CLI flag/default in your installed binary
lalapps_coh_PTF_inspiral --help | grep -iE "sky|time|grid|uncert"

# 2. Fetch and search the lalapps-v9.2.2 source directly from GitLab
for f in coh_PTF_inspiral.c coh_PTF_option.c coh_PTF_utils.c coh_PTF.h; do
    echo "=== $f ==="
    echo "holaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    curl -fsSL "https://git.ligo.org/lscsoft/lalsuite/-/raw/lalapps-v9.2.2/lalapps/src/ring/${f}" \
        | grep -niE "sky|grid|timing|uncert|delta.?t|sigma" | head -n 40
done
