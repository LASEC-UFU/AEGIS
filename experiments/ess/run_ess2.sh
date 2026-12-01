#!/usr/bin/env bash
# E-SS gate 2 (experiments/ess/ESS2_PREREG.md). Estimation CSV only (no test, no sealed
# segment). Resumable; PAR (default 6) at once, BelowNormal.
#   experiments/ess/run_ess2.sh <cascaded_tanks|wiener_hammerstein|silverbox>
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; B="$1"; PAR="${PAR:-6}"
BIN="$ROOT/cpp/build_ss/aegis_ss2.exe"; D="$ROOT/experiments/data/processed/$B/est.csv"
O="$ROOT/experiments/results_ess2/$B"; mkdir -p "$O"
case "$B" in
  cascaded_tanks) TE=819; VE=1024; NARX=6; HANK=10; NX=3; NZ=2; DG=3; NSUB=819 ;;
  wiener_hammerstein) TE=16000; VE=20000; NARX=30; HANK=40; NX=8; NZ=2; DG=5; NSUB=4000 ;;
  silverbox) TE=16000; VE=20000; NARX=10; HANK=20; NX=4; NZ=2; DG=7; NSUB=4000 ;;
  *) echo "unknown benchmark $B" >&2; exit 2 ;;
esac
printf '{"time":"%s","bench":"%s","commit":"%s","prereg_sha256":"%s","run_sha256":"%s","analysis_sha256":"%s","binary_sha256":"%s","sym_sha256":"%s","core_sha256":"%s","data_sha256":"%s"}\n' \
  "$(date -Iseconds)" "$B" "$(git -C "$ROOT" rev-parse HEAD)" "$(sha256sum "$ROOT/experiments/ess/ESS2_PREREG.md" | cut -c1-64)" \
  "$(sha256sum "$ROOT/experiments/ess/run_ess2.sh" | cut -c1-64)" "$(sha256sum "$ROOT/tool/experiments/ess2_analysis.dart" | cut -c1-64)" \
  "$(sha256sum "$BIN" | cut -c1-64)" "$(sha256sum "$ROOT/cpp/tools/ss_sym.hpp" | cut -c1-64)" \
  "$(sha256sum "$ROOT/cpp/tools/ss_core.hpp" | cut -c1-64)" "$(sha256sum "$D" | cut -c1-64)" \
  >> "$ROOT/experiments/results_ess2/MANIFEST.jsonl"
one() {
  local s="$1"
  [ -s "$O/seed_$s.json" ] && return 0
  "$ROOT/experiments/phase0/lowprio.sh" "$BIN" --data "$D" --train-end "$TE" --val-end "$VE" --nx "$NX" --nz "$NZ" \
    --deg "$DG" --seed "$s" --n-arx "$NARX" --hank "$HANK" --iters-lin 300 --iters-nl 1000 --iters-ref 300 --top 3 \
    --ga-pop 16 --ga-gens 12 --short-iters 15 --n-sub "$NSUB" --out "$O/seed_$s.json" > "$O/log_$s.txt" 2>&1
}
export -f one; export O ROOT BIN D TE VE NARX HANK NX NZ DG NSUB
seq 1 30 | xargs -P "$PAR" -I{} bash -c 'one "$@"' _ {}
echo "E-SS2 $B finished $(date -Iseconds) $(ls "$O"/seed_*.json 2>/dev/null | wc -l)/30"
