#!/usr/bin/env bash
# A6 (experiments/a6/A6_PREREG.md): frozen AEGIS-SS S5 (aegis_a5, A5 options) on the official
# test sets, with a full-estimation-data arm. Refuses to run unless the pre-registration, this
# script and the analysis are committed and unchanged. Resumable. Up to 6 processes, BelowNormal.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; cd "$ROOT"
for f in experiments/a6/A6_PREREG.md experiments/a6/run_a6.sh tool/experiments/a6_analysis.dart \
         cpp/tools/ss2_ident.cpp cpp/tools/ss_core.hpp cpp/tools/ss_sym.hpp; do
  git ls-files --error-unmatch "$f" > /dev/null 2>&1 && git diff --quiet HEAD -- "$f" \
    || { echo "refusing: $f not committed or modified" >&2; exit 3; }
done
S5="$ROOT/cpp/build_ss/aegis_a5.exe"; EV="$ROOT/cpp/build_a1/aegis_evaluate_models.exe"
R="$ROOT/experiments/results_a6"; mkdir -p "$R"
P="$ROOT/experiments/data/processed"
h256() { sha256sum "$1" | cut -c1-64; }
[ "$(h256 "$S5")" = e5559095b67fad7dd69aa5d12f5a65f1d9a6527ff389fc68238647d5aa2e10e6 ] || { echo "refusing: aegis_a5.exe changed" >&2; exit 3; }
[ "$(h256 "$EV")" = 6d7490bd8f0822451db91b7a90b1879284ae56ef7c8c7a5e0af292894327e7cf ] || { echo "refusing: evaluator changed" >&2; exit 3; }

# 1. Silverbox full estimation set = est.csv [40650,60650) + holdout_a4.csv [60650,105712) (contiguous).
SBF="$P/silverbox/est_full.csv"
if [ ! -s "$SBF" ]; then
  { cat "$P/silverbox/est.csv"; tail -n +2 "$P/silverbox/holdout_a4.csv"; } > "$SBF.tmp"
  n=$(($(wc -l < "$SBF.tmp") - 1))
  [ "$n" -eq 65062 ] || { echo "SB est_full: $n rows, expected 65062" >&2; rm -f "$SBF.tmp"; exit 4; }
  [ "$(sed -n 20001p "$SBF.tmp")" = "$(tail -1 "$P/silverbox/est.csv")" ] && \
  [ "$(sed -n 20002p "$SBF.tmp")" = "$(sed -n 2p "$P/silverbox/holdout_a4.csv")" ] || { echo "SB est_full: join check failed" >&2; rm -f "$SBF.tmp"; exit 4; }
  mv "$SBF.tmp" "$SBF"
fi
manifest() {
  printf '{"time":"%s","step":"%s","commit":"%s","prereg":"%s","run":"%s","analysis":"%s","aegis_a5":"%s","evaluate_models_a1":"%s","ss_sym":"%s","ss_core":"%s","ss2_ident":"%s","wh_est":"%s","wh_est_full":"%s","sb_est":"%s","sb_est_full":"%s","ct_est":"%s","wh_test":"%s","sb_arrow":"%s","sb_multisine":"%s","ct_test":"%s"}\n' \
    "$(date -Iseconds)" "$1" "$(git rev-parse HEAD)" "$(h256 experiments/a6/A6_PREREG.md)" "$(h256 experiments/a6/run_a6.sh)" \
    "$(h256 tool/experiments/a6_analysis.dart)" "$(h256 "$S5")" "$(h256 "$EV")" "$(h256 cpp/tools/ss_sym.hpp)" \
    "$(h256 cpp/tools/ss_core.hpp)" "$(h256 cpp/tools/ss2_ident.cpp)" "$(h256 "$P/wiener_hammerstein/est.csv")" \
    "$(h256 "$P/wiener_hammerstein/est_full.csv")" "$(h256 "$P/silverbox/est.csv")" "$(h256 "$SBF")" \
    "$(h256 "$P/cascaded_tanks/est.csv")" "$(h256 "$P/wiener_hammerstein/test.csv")" "$(h256 "$P/silverbox/test_arrow.csv")" \
    "$(h256 "$P/silverbox/test_multisine.csv")" "$(h256 "$P/cascaded_tanks/test.csv")" >> "$R/MANIFEST.jsonl"
}
manifest start

# 2. S5 arms. arm = <system>_<std|full>_<test>.
one() {
  local arm="$1" s="$2" O="$R/$1"; mkdir -p "$O"
  [ -s "$O/seed_$s.json" ] && return 0
  local a d t
  case "$arm" in
    wh_*) a=(--nx 8 --nz 2 --deg 5 --n-arx 30 --hank 40 --n-sub 4000 --clip-margin 0); t="$P/wiener_hammerstein/test.csv" ;;
    sb_*) a=(--nx 4 --nz 2 --deg 7 --n-arx 10 --hank 20 --n-sub 4000 --clip-margin 0.1) ;;
    ct_*) a=(--nx 3 --nz 2 --deg 3 --n-arx 6 --hank 10 --n-sub 819 --clip-margin 0); t="$P/cascaded_tanks/test.csv" ;;
  esac
  case "$arm" in
    wh_std_*) d="$P/wiener_hammerstein/est.csv"; a+=(--train-end 16000 --val-end 20000) ;;
    wh_full_*) d="$P/wiener_hammerstein/est_full.csv"; a+=(--train-end 80000 --val-end 100000) ;;
    sb_std_*) d="$P/silverbox/est.csv"; a+=(--train-end 16000 --val-end 20000) ;;
    sb_full_*) d="$SBF"; a+=(--train-end 52050 --val-end 65062) ;;
    ct_std_*) d="$P/cascaded_tanks/est.csv"; a+=(--train-end 819 --val-end 1024) ;;
  esac
  case "$arm" in
    *_arrow) t="$P/silverbox/test_arrow.csv" ;;
    *_ms) t="$P/silverbox/test_multisine.csv" ;;
  esac
  "$ROOT/experiments/phase0/lowprio.sh" "$S5" --data "$d" "${a[@]}" --seed "$s" --iters-lin 300 --iters-nl 1000 \
    --iters-ref 300 --top 3 --ga-pop 16 --ga-gens 12 --short-iters 15 --fallback-dense 1 --rho-select 0.999 --u-clip 1 \
    --holdout "$t" --warmup 50 --late 1000 --out "$O/seed_$s.json" > "$O/log_$s.txt" 2>&1
}
export -f one; export R P S5 SBF ROOT
for arm in wh_std_test sb_std_arrow wh_full_test sb_full_arrow sb_std_ms sb_full_ms ct_std_test; do
  seq 1 30 | xargs -P 6 -I{} bash -c 'one "$@"' _ "$arm" {}
  echo "A6 $arm $(ls "$R/$arm"/seed_*.json 2>/dev/null | wc -l)/30 $(date -Iseconds)"
done

# 3. A1 models (seeds 1-30, no refit) on the official tests; primary (transient 50) and late (1000).
ev() {
  local b="$1" t="$2" name="$3"
  [ -s "$R/a1_${name}_late.jsonl" ] && return 0
  rm -f "$R/a1_${name}.jsonl"
  local runs=("$ROOT"/experiments/results_a1/$b/run_*.json "$ROOT"/experiments/results_a4/a1/$b/run_*.json)
  "$EV" --data "$P/$b/est.csv" --data-test "$P/$b/$t" --config "experiments/a4/a1_config_$b.json" \
    --output "$R/a1_${name}.jsonl" "${runs[@]}"
  "$EV" --data "$P/$b/est.csv" --data-test "$P/$b/$t" --config "experiments/a4/a1_config_${b}_late.json" \
    --output "$R/a1_${name}_late.jsonl" "${runs[@]}"
}
ev wiener_hammerstein test.csv wh_test
ev silverbox test_arrow.csv sb_arrow
ev silverbox test_multisine.csv sb_ms
manifest finished
echo "A6 finished $(date -Iseconds)"
