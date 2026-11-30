#!/usr/bin/env bash
# E-SS gates 0 and 1 (experiments/ess/ESS_PREREG.md). Estimation CSV only (no test,
# no sealed segment). Resumable; PAR (default 6) at once, BelowNormal.
#   experiments/ess/run_ess.sh <cascaded_tanks|wiener_hammerstein|silverbox>
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; B="$1"; PAR="${PAR:-6}"
BIN="$ROOT/cpp/build_ss/aegis_ss.exe"; D="$ROOT/experiments/data/processed/$B/est.csv"
O="$ROOT/experiments/results_ess/$B"; mkdir -p "$O"
case "$B" in
  cascaded_tanks) TE=819; VE=1024; NARX=6; HANK=10; NXS="2 3 4" ;;
  wiener_hammerstein) TE=16000; VE=20000; NARX=30; HANK=40; NXS="4 6 8" ;;
  silverbox) TE=16000; VE=20000; NARX=10; HANK=20; NXS="2 3 4" ;;
  *) echo "unknown benchmark $B" >&2; exit 2 ;;
esac
printf '{"time":"%s","bench":"%s","commit":"%s","prereg_sha256":"%s","run_sha256":"%s","analysis_sha256":"%s","binary_sha256":"%s","core_sha256":"%s","data_sha256":"%s"}\n' \
  "$(date -Iseconds)" "$B" "$(git -C "$ROOT" rev-parse HEAD)" "$(sha256sum "$ROOT/experiments/ess/ESS_PREREG.md" | cut -c1-64)" \
  "$(sha256sum "$ROOT/experiments/ess/run_ess.sh" | cut -c1-64)" "$(sha256sum "$ROOT/tool/experiments/ess_analysis.dart" | cut -c1-64)" \
  "$(sha256sum "$BIN" | cut -c1-64)" "$(sha256sum "$ROOT/cpp/tools/ss_core.hpp" | cut -c1-64)" "$(sha256sum "$D" | cut -c1-64)" \
  >> "$ROOT/experiments/results_ess/MANIFEST.jsonl"
jobs_list() { for nx in $NXS; do for nz in 1 2; do for dg in 3 5 7; do for s in 1 2 3 4 5 6 7 8 9 10; do
  echo "$nx|$nz|$dg|$s"; done; done; done; done; }
one() {
  IFS='|' read -r nx nz dg s <<< "$1"
  local dir="$O/nx${nx}_nz${nz}_d${dg}"; mkdir -p "$dir"
  [ -s "$dir/seed_$s.json" ] && return 0
  "$ROOT/experiments/phase0/lowprio.sh" "$BIN" --data "$D" --train-end "$TE" --val-end "$VE" --nx "$nx" --nz "$nz" \
    --deg "$dg" --seed "$s" --n-arx "$NARX" --hank "$HANK" --iters-lin 300 --iters-nl 1000 \
    --out "$dir/seed_$s.json" > "$dir/log_$s.txt" 2>&1
}
export -f one; export O ROOT BIN D TE VE NARX HANK
jobs_list | xargs -P "$PAR" -I{} bash -c 'one "$@"' _ {}
echo "E-SS $B finished $(date -Iseconds) $(find "$O" -name 'seed_*.json' | wc -l)/180"
