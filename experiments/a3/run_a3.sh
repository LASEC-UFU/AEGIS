#!/usr/bin/env bash
# A3 runs (experiments/a3/A3_PREREG.md): CAC v5 (agent cac5) against no agent, both on
# the A1 configuration + postProcessGuard (the T8/T9 setting, CTX=0), Dart runner with
# cpp/build_sig/aegis_core.dll, seeds 1-30, test file appended (same split as A1).
# Test metrics are written but NOT read until all runs finish and the manifest is
# committed (blinding). Resumable; PAR (default 5) at once, BelowNormal.
#   experiments/a3/run_a3.sh <cascaded_tanks|wiener_hammerstein|silverbox>
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; B="$1"; PAR="${PAR:-5}"
O="$ROOT/experiments/results_a3/$B"; mkdir -p "$O"
case "$B" in
  cascaded_tanks) BUDGET=300000; TEST=test.csv ;;
  wiener_hammerstein) BUDGET=150000; TEST=test.csv ;;
  silverbox) BUDGET=150000; TEST=test_multisine.csv ;;
  *) echo "unknown benchmark $B" >&2; exit 2 ;;
esac
SEEDS="$(seq -s ' ' 1 30)"; ARMS="none cac5"
DD="$ROOT/experiments/data/processed/$B"; CFG="$ROOT/experiments/configs/conditions/aegis_full.json"
DLL="$ROOT/cpp/build_sig/aegis_core.dll"
SETS="--set maxEvaluations=$BUDGET --set maxRegressors=39 \
--set errorMode=simulation --set freeRunHorizon=0 --set complexityPenalty=0 --set exponentPenalty=0 --set denominatorPenalty=0 \
--set alpha=0 --set gammaAnnealStart=0 --set gammaAnnealEnd=0 --set fitMethod=normal --set admissibilityVeto=true --set vetoTopK=5 \
--set finalRefine=simulation --set postProcessGuard=true"
printf '{"time":"%s","bench":"%s","commit":"%s","prereg_sha256":"%s","analysis_sha256":"%s","run_sha256":"%s","dll_sha256":"%s","config_sha256":"%s"}\n' \
  "$(date -Iseconds)" "$B" "$(git -C "$ROOT" rev-parse HEAD)" "$(sha256sum "$ROOT/experiments/a3/A3_PREREG.md" | cut -c1-64)" \
  "$(sha256sum "$ROOT/tool/experiments/a3_analysis.dart" | cut -c1-64)" "$(sha256sum "$ROOT/experiments/a3/run_a3.sh" | cut -c1-64)" \
  "$(sha256sum "$DLL" | cut -c1-64)" "$(sha256sum "$CFG" | cut -c1-64)" >> "$ROOT/experiments/results_a3/MANIFEST.jsonl"
jobs_list() { for s in $SEEDS; do for a in $ARMS; do echo "$a|$s"; done; done; }
one() {
  local arm="${1%%|*}" seed="${1##*|}"
  local out="$O/$arm"; [ -s "$out/run_$seed.json" ] && return 0
  mkdir -p "$out"
  "$ROOT/experiments/phase0/lowprio.sh" dart run "$ROOT/tool/experiments/run_agent_experiment.dart" \
    --dll "$DLL" --data "$DD/est.csv" --data-test "$DD/$TEST" --config "$CFG" $SETS \
    --agent "$arm" --seed "$seed" --output "$out" --label "a3_$arm" > "$out/log_$seed.txt" 2>&1
}
export -f one; export O ROOT DD TEST CFG DLL SETS
jobs_list | xargs -P "$PAR" -I{} bash -c 'one "$@"' _ {}
echo "A3 $B finished $(date -Iseconds) $(ls "$O"/none/run_*.json 2>/dev/null | wc -l)/30 none, $(ls "$O"/cac5/run_*.json 2>/dev/null | wc -l)/30 cac5"
