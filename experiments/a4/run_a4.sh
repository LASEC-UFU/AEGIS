#!/usr/bin/env bash
# A4 (experiments/a4/A4_PREREG.md): confirmation on the sealed segments
# (experiments/sealed/HOLDOUT_SEAL.md). Refuses to run unless the pre-registration,
# this script and the analysis are committed and unchanged. Resumable.
# Up to 6 processes at once, BelowNormal.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; cd "$ROOT"
for f in experiments/a4/A4_PREREG.md experiments/a4/run_a4.sh tool/experiments/a4_analysis.dart \
         tool/experiments/a4_prepare.dart cpp/tools/ss2_ident.cpp; do
  git ls-files --error-unmatch "$f" > /dev/null 2>&1 && git diff --quiet HEAD -- "$f" \
    || { echo "refusing: $f not committed or modified" >&2; exit 3; }
done
SS="$ROOT/cpp/build_ss/aegis_a4.exe"; A1B="$ROOT/cpp/build_a1/aegis_batch.exe"; EV="$ROOT/cpp/build_a1/aegis_evaluate_models.exe"
R="$ROOT/experiments/results_a4"; mkdir -p "$R"
P="$ROOT/experiments/data/processed"

# 1. Extraction of the sealed segments (once), alignment checks inside.
if [ ! -s "$P/wiener_hammerstein/holdout_a4.csv" ] || [ ! -s "$P/silverbox/holdout_a4.csv" ]; then
  dart run tool/experiments/a4_prepare.dart extract 2>&1 | sed 's/Running build hooks\.\.\.//g' || exit 4
fi
h256() { sha256sum "$1" | cut -c1-64; }
printf '{"time":"%s","commit":"%s","prereg":"%s","run":"%s","analysis":"%s","prepare":"%s","aegis_a4":"%s","aegis_batch_a1":"%s","evaluate_models_a1":"%s","ss_sym":"%s","ss_core":"%s","holdout_wh":"%s","holdout_sb":"%s","cfg_wh":"%s","cfg_sb":"%s","cfg_wh_late":"%s","cfg_sb_late":"%s"}\n' \
  "$(date -Iseconds)" "$(git rev-parse HEAD)" "$(h256 experiments/a4/A4_PREREG.md)" "$(h256 experiments/a4/run_a4.sh)" \
  "$(h256 tool/experiments/a4_analysis.dart)" "$(h256 tool/experiments/a4_prepare.dart)" "$(h256 "$SS")" "$(h256 "$A1B")" "$(h256 "$EV")" \
  "$(h256 cpp/tools/ss_sym.hpp)" "$(h256 cpp/tools/ss_core.hpp)" "$(h256 "$P/wiener_hammerstein/holdout_a4.csv")" \
  "$(h256 "$P/silverbox/holdout_a4.csv")" "$(h256 experiments/a4/a1_config_wiener_hammerstein.json)" \
  "$(h256 experiments/a4/a1_config_silverbox.json)" "$(h256 experiments/a4/a1_config_wiener_hammerstein_late.json)" \
  "$(h256 experiments/a4/a1_config_silverbox_late.json)" >> "$R/MANIFEST.jsonl"

# 2. AEGIS-SS arms (DENSE and SYMB with fallback), gate-2 configuration, seeds 1-30.
one() {
  local b="$1" s="$2" O="$R/ss/$1"; mkdir -p "$O"
  [ -s "$O/seed_$s.json" ] && return 0
  case "$b" in
    wiener_hammerstein) a=(--train-end 16000 --val-end 20000 --nx 8 --nz 2 --deg 5 --n-arx 30 --hank 40 --n-sub 4000 --clip-margin 0) ;;
    silverbox) a=(--train-end 16000 --val-end 20000 --nx 4 --nz 2 --deg 7 --n-arx 10 --hank 20 --n-sub 4000 --clip-margin 0.1) ;;
  esac
  "$ROOT/experiments/phase0/lowprio.sh" "$SS" --data "$P/$b/est.csv" "${a[@]}" --seed "$s" --iters-lin 300 --iters-nl 1000 \
    --iters-ref 300 --top 3 --ga-pop 16 --ga-gens 12 --short-iters 15 --fallback-dense 1 \
    --holdout "$P/$b/holdout_a4.csv" --warmup 50 --late 1000 --out "$O/seed_$s.json" > "$O/log_$s.txt" 2>&1
}
export -f one; export R P SS ROOT
for b in silverbox wiener_hammerstein; do
  seq 1 30 | xargs -P 6 -I{} bash -c 'one "$@"' _ "$b" {}
  echo "A4 SS $b $(ls "$R/ss/$b"/seed_*.json 2>/dev/null | wc -l)/30 $(date -Iseconds)"
done

# 3. A1 seeds 11-30 (exactly the A1 protocol of experiments/a1/run_a1.sh; seeds 1-10 already exist).
A1=(--set maxRegressors=39 --set complexityPenalty=0 --set exponentPenalty=0 --set denominatorPenalty=0 --set alpha=0
    --set gammaAnnealStart=0 --set gammaAnnealEnd=0 --set errorMode=simulation --set freeRunHorizon=0
    --set fitMethod=normal --set admissibilityVeto=true --set vetoTopK=5 --set finalRefine=simulation)
a1() {
  local b="$1" T; case "$b" in silverbox) T="$P/$b/test_multisine.csv" ;; *) T="$P/$b/test.csv" ;; esac
  local O="$R/a1/$b"; mkdir -p "$O"
  [ "$(ls "$O"/run_*.json 2>/dev/null | wc -l)" -ge 20 ] && return 0
  "$ROOT/experiments/phase0/lowprio.sh" "$A1B" --data "$P/$b/est.csv" --data-test "$T" \
    --config "$ROOT/experiments/configs/conditions/aegis_full.json" "${A1[@]}" --set maxEvaluations=150000 \
    --runs 20 --seed-start 11 --jobs 3 --label a1 --output "$O" > "$O/batch.log" 2>&1
  echo "A4 A1 $b $(tail -1 "$O/batch.log") $(date -Iseconds)"
}
a1 wiener_hammerstein & a1 silverbox & wait

# 4. A1 models (seeds 1-30) on the sealed segment, no refit; primary (transient 50) and late (1000).
for b in wiener_hammerstein silverbox; do
  runs=("$ROOT"/experiments/results_a1/$b/run_*.json "$R"/a1/$b/run_*.json)
  "$EV" --data "$P/$b/est.csv" --data-test "$P/$b/holdout_a4.csv" --config "experiments/a4/a1_config_$b.json" \
    --output "$R/a1_holdout_$b.jsonl" "${runs[@]}"
  "$EV" --data "$P/$b/est.csv" --data-test "$P/$b/holdout_a4.csv" --config "experiments/a4/a1_config_${b}_late.json" \
    --output "$R/a1_holdout_${b}_late.jsonl" "${runs[@]}"
done
echo "A4 finished $(date -Iseconds)"
