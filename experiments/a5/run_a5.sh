#!/usr/bin/env bash
# A5 (experiments/a5/A5_PREREG.md): confirmation on seal 2 (Silverbox Schroeder80mV,
# experiments/sealed/HOLDOUT_SEAL.md). Refuses to run unless the pre-registration, this
# script, the analysis and the code are committed and unchanged. Resumable.
# Up to 6 processes at once, BelowNormal.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; cd "$ROOT"
for f in experiments/a5/A5_PREREG.md experiments/a5/run_a5.sh tool/experiments/a5_analysis.dart \
         tool/experiments/a5_prepare.dart cpp/tools/ss2_ident.cpp cpp/tools/ss_core.hpp cpp/tools/ss_sym.hpp; do
  git ls-files --error-unmatch "$f" > /dev/null 2>&1 && git diff --quiet HEAD -- "$f" \
    || { echo "refusing: $f not committed or modified" >&2; exit 3; }
done
S5="$ROOT/cpp/build_ss/aegis_a5.exe"; S4="$ROOT/cpp/build_ss/aegis_a4.exe"; EV="$ROOT/cpp/build_a1/aegis_evaluate_models.exe"
R="$ROOT/experiments/results_a5/confirm"; mkdir -p "$R"
P="$ROOT/experiments/data/processed"; H="$P/silverbox/holdout_a5.csv"

# 1. Extraction of seal 2 (once), checks inside.
if [ ! -s "$H" ]; then
  dart run tool/experiments/a5_prepare.dart extract 2>&1 | sed 's/Running build hooks\.\.\.//g' || exit 4
fi
h256() { sha256sum "$1" | cut -c1-64; }
printf '{"time":"%s","commit":"%s","prereg":"%s","run":"%s","analysis":"%s","prepare":"%s","aegis_a5":"%s","aegis_a4":"%s","evaluate_models_a1":"%s","ss_sym":"%s","ss_core":"%s","ss2_ident":"%s","holdout_a5":"%s","cfg_sb":"%s","cfg_sb_late":"%s"}\n' \
  "$(date -Iseconds)" "$(git rev-parse HEAD)" "$(h256 experiments/a5/A5_PREREG.md)" "$(h256 experiments/a5/run_a5.sh)" \
  "$(h256 tool/experiments/a5_analysis.dart)" "$(h256 tool/experiments/a5_prepare.dart)" "$(h256 "$S5")" "$(h256 "$S4")" \
  "$(h256 "$EV")" "$(h256 cpp/tools/ss_sym.hpp)" "$(h256 cpp/tools/ss_core.hpp)" "$(h256 cpp/tools/ss2_ident.cpp)" "$(h256 "$H")" \
  "$(h256 experiments/a4/a1_config_silverbox.json)" "$(h256 experiments/a4/a1_config_silverbox_late.json)" >> "$R/MANIFEST.jsonl"

# 2. S5 (A5 method) and S4 (A4 method, frozen aegis_a4), Silverbox, seeds 1-30, A4 configuration.
one() {
  local arm="$1" s="$2" O="$R/$1"; mkdir -p "$O"
  [ -s "$O/seed_$s.json" ] && return 0
  local bin="$S4" extra=()
  [ "$arm" = s5 ] && { bin="$S5"; extra=(--rho-select 0.999 --u-clip 1); }
  "$ROOT/experiments/phase0/lowprio.sh" "$bin" --data "$P/silverbox/est.csv" --train-end 16000 --val-end 20000 --nx 4 --nz 2 \
    --deg 7 --n-arx 10 --hank 20 --n-sub 4000 --clip-margin 0.1 --seed "$s" --iters-lin 300 --iters-nl 1000 --iters-ref 300 \
    --top 3 --ga-pop 16 --ga-gens 12 --short-iters 15 --fallback-dense 1 "${extra[@]}" \
    --holdout "$H" --warmup 50 --late 1000 --out "$O/seed_$s.json" > "$O/log_$s.txt" 2>&1
}
export -f one; export R P S4 S5 H ROOT
for arm in s5 s4; do
  seq 1 30 | xargs -P 6 -I{} bash -c 'one "$@"' _ "$arm" {}
  echo "A5 $arm $(ls "$R/$arm"/seed_*.json 2>/dev/null | wc -l)/30 $(date -Iseconds)"
done

# 3. A1 Silverbox models (seeds 1-30, no refit) on seal 2; primary (transient 50) and late (1000).
if [ ! -s "$R/a1_holdout_silverbox_late.jsonl" ]; then
rm -f "$R/a1_holdout_silverbox.jsonl"
runs=("$ROOT"/experiments/results_a1/silverbox/run_*.json "$ROOT"/experiments/results_a4/a1/silverbox/run_*.json)
"$EV" --data "$P/silverbox/est.csv" --data-test "$H" --config experiments/a4/a1_config_silverbox.json \
  --output "$R/a1_holdout_silverbox.jsonl" "${runs[@]}"
"$EV" --data "$P/silverbox/est.csv" --data-test "$H" --config experiments/a4/a1_config_silverbox_late.json \
  --output "$R/a1_holdout_silverbox_late.jsonl" "${runs[@]}"
fi
echo "A5 finished $(date -Iseconds)"
