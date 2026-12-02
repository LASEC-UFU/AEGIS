#!/usr/bin/env bash
# A4 deviation (2026-12-01): the machine rebooted during step 3 of run_a4.sh (A1 seeds
# 11-30). Seeds 11-19 finished in both systems (complete files kept). This script runs
# ONLY the missing seeds 20-30 with exactly the same arguments as run_a4.sh step 3
# (aegis_batch writes one file per seed, named by seed). After it, run_a4.sh is run again
# unchanged: extraction, SS and A1 are skipped (outputs exist) and step 4 (A1 evaluation on
# the sealed segment) runs. No sealed-segment metric has been read.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; cd "$ROOT"
A1B="$ROOT/cpp/build_a1/aegis_batch.exe"; R="$ROOT/experiments/results_a4"; P="$ROOT/experiments/data/processed"
A1=(--set maxRegressors=39 --set complexityPenalty=0 --set exponentPenalty=0 --set denominatorPenalty=0 --set alpha=0
    --set gammaAnnealStart=0 --set gammaAnnealEnd=0 --set errorMode=simulation --set freeRunHorizon=0
    --set fitMethod=normal --set admissibilityVeto=true --set vetoTopK=5 --set finalRefine=simulation)
a1r() {
  local b="$1" T; case "$b" in silverbox) T="$P/$b/test_multisine.csv" ;; *) T="$P/$b/test.csv" ;; esac
  local O="$R/a1/$b"
  for s in $(seq 11 19); do [ -s "$O/run_$s.json" ] || { echo "missing seed $s in $b" >&2; return 1; }; done
  "$ROOT/experiments/phase0/lowprio.sh" "$A1B" --data "$P/$b/est.csv" --data-test "$T" \
    --config "$ROOT/experiments/configs/conditions/aegis_full.json" "${A1[@]}" --set maxEvaluations=150000 \
    --runs 11 --seed-start 20 --jobs 3 --label a1 --output "$O" > "$O/batch_resume.log" 2>&1
  echo "A4 A1 resume $b $(tail -1 "$O/batch_resume.log") $(date -Iseconds)"
}
a1r wiener_hammerstein & a1r silverbox & wait
