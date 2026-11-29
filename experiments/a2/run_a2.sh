#!/usr/bin/env bash
# A2 runs (experiments/a2/A2_PREREG.md): A1 configuration + populationSize=25 +
# maxRegressors=79, binary cpp/build_sig (build_a1 clamps maxRegressors at 40;
# build_sig is bit-identical to build_a1 on the A1 configuration), 3 benchmarks x seeds 1-10,
# test file appended exactly as run_a1.sh. Test metrics are written but NOT read
# until all runs finish and the manifest is committed (blinding). Up to 6 runs at
# once, BelowNormal.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BIN="$ROOT/cpp/build_sig/aegis_batch.exe"; CFG="$ROOT/experiments/configs/conditions/aegis_full.json"
OUTR="$ROOT/experiments/results_a2"; mkdir -p "$OUTR"
A2=(--set maxRegressors=79 --set populationSize=25
    --set complexityPenalty=0 --set exponentPenalty=0 --set denominatorPenalty=0 --set alpha=0
    --set gammaAnnealStart=0 --set gammaAnnealEnd=0 --set errorMode=simulation --set freeRunHorizon=0
    --set fitMethod=normal --set admissibilityVeto=true --set vetoTopK=5 --set finalRefine=simulation)
printf '{"time":"%s","commit":"%s","prereg_sha256":"%s","analysis_sha256":"%s","run_sha256":"%s","binary_sha256":"%s","config_sha256":"%s"}\n' \
  "$(date -Iseconds)" "$(git -C "$ROOT" rev-parse HEAD)" "$(sha256sum "$ROOT/experiments/a2/A2_PREREG.md" | cut -c1-64)" \
  "$(sha256sum "$ROOT/tool/experiments/a2_analysis.dart" | cut -c1-64)" "$(sha256sum "$ROOT/experiments/a2/run_a2.sh" | cut -c1-64)" \
  "$(sha256sum "$BIN" | cut -c1-64)" "$(sha256sum "$CFG" | cut -c1-64)" >> "$OUTR/MANIFEST.jsonl"
bench() { # name budget jobs
  local B="$1" BUDGET="$2" J="$3" D="$ROOT/experiments/data/processed/$1" TEST
  case "$B" in silverbox) TEST="$D/test_multisine.csv" ;; *) TEST="$D/test.csv" ;; esac
  local OUT="$OUTR/$B"; mkdir -p "$OUT"
  "$ROOT/experiments/phase0/lowprio.sh" "$BIN" --data "$D/est.csv" --data-test "$TEST" --config "$CFG" "${A2[@]}" \
    --set "maxEvaluations=$BUDGET" --runs 10 --seed-start 1 --jobs "$J" --label a2 --output "$OUT" > "$OUT/batch.log" 2>&1
  echo "$B $(tail -1 "$OUT/batch.log") $(date -Iseconds)"
}
bench cascaded_tanks 300000 6
bench wiener_hammerstein 150000 3 &
bench silverbox 150000 3 &
wait
