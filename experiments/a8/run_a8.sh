#!/usr/bin/env bash
# A8 (experiments/a8/A8_PREREG.md): frozen AEGIS-SS (aegis_a7, A5 options + --rho-max 0.999 + --extrap lin --extrap-cap 0.1
# + --n-sub-frac 0.2) on the Wiener–Hammerstein benchmark with process noise (seal 3).
# Refuses to run unless the pre-registration, this script, the preparation and the analysis are committed
# and unchanged, and the binary hash matches. The sealed test is extracted here, after the pre-registration
# commit. Resumable. 4 processes (memory), BelowNormal.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd -W)"; cd "$ROOT"  # Windows path: --holdouts
for f in experiments/a8/A8_PREREG.md experiments/a8/run_a8.sh tool/experiments/a8_prepare.dart tool/experiments/a8_analysis.dart \
         cpp/tools/ss2_ident.cpp cpp/tools/ss_core.hpp cpp/tools/ss_sym.hpp; do
  git ls-files --error-unmatch "$f" > /dev/null 2>&1 && git diff --quiet HEAD -- "$f" \
    || { echo "refusing: $f not committed or modified" >&2; exit 3; }
done
grep -q '^\*\*RASCUNHO' experiments/a8/A8_PREREG.md && { echo "refusing: pre-registration is still a draft" >&2; exit 3; }
A7="$ROOT/cpp/build_a7/aegis_a7.exe"; R="$ROOT/experiments/results_a8"; P="$ROOT/experiments/data/processed/wh_process_noise"
mkdir -p "$R"
h256() { sha256sum "$1" | cut -c1-64; }
[ "$(h256 "$A7")" = 668dfcfa289d072a8b73040f6a96054476c3b3f3c9b085581f45a84436833756 ] || { echo "refusing: aegis_a7.exe changed" >&2; exit 3; }
[ "$(h256 "$P/est.csv")" = 62f868d74e206facabc72db248956abfa607038a7417fa99923cd148c3816745 ] || { echo "refusing: est.csv changed" >&2; exit 3; }

# 1. extract the sealed test (hash checked inside; columns by header only)
if [ ! -s "$P/test_multisine.csv" ] || [ ! -s "$P/test_sweep.csv" ]; then
  dart run tool/experiments/a8_prepare.dart extract 2>&1 | sed 's/Running build hooks\.\.\.//g' | tee "$R/extract.log"
  [ -s "$P/test_multisine.csv" ] && [ -s "$P/test_sweep.csv" ] || { echo "extract failed" >&2; exit 4; }
fi
manifest() {
  printf '{"time":"%s","step":"%s","commit":"%s","prereg":"%s","run":"%s","prepare":"%s","analysis":"%s","aegis_a7":"%s","ss_sym":"%s","ss_core":"%s","ss2_ident":"%s","est":"%s","test_multisine":"%s","test_sweep":"%s"}\n' \
    "$(date -Iseconds)" "$1" "$(git rev-parse HEAD)" "$(h256 experiments/a8/A8_PREREG.md)" "$(h256 experiments/a8/run_a8.sh)" \
    "$(h256 tool/experiments/a8_prepare.dart)" "$(h256 tool/experiments/a8_analysis.dart)" "$(h256 "$A7")" \
    "$(h256 cpp/tools/ss_sym.hpp)" "$(h256 cpp/tools/ss_core.hpp)" "$(h256 cpp/tools/ss2_ident.cpp)" \
    "$(h256 "$P/est.csv")" "$(h256 "$P/test_multisine.csv")" "$(h256 "$P/test_sweep.csv")" >> "$R/MANIFEST.jsonl"
}
manifest start

# 2. one model per seed, evaluated on both tests (main holdout = multisine, extra = sweep)
one() {
  local s="$1" O="$R/symb"; mkdir -p "$O"
  [ -s "$O/seed_$s.json" ] && return 0
  "$ROOT/experiments/phase0/lowprio.sh" "$A7" --data "$P/est.csv" --train-end 65536 --val-end 81920 \
    --nx 8 --nz 2 --deg 5 --n-arx 30 --hank 40 --n-sub 4000 --n-sub-frac 0.2 --clip-margin 0 --seed "$s" \
    --iters-lin 300 --iters-nl 1000 --iters-ref 300 --top 3 --ga-pop 16 --ga-gens 12 --short-iters 15 --fallback-dense 1 \
    --rho-max 0.999 --rho-select 0.999 --u-clip 1 --extrap lin --extrap-cap 0.1 \
    --holdout "$P/test_multisine.csv" --holdouts "$P/test_sweep.csv" --warmup 50 --late 1000 \
    --out "$O/seed_$s.json" > "$O/log_$s.txt" 2>&1
}
export -f one; export R P A7 ROOT
seq 1 30 | xargs -P 4 -I{} bash -c 'one "$@"' _ {}
echo "A8 symb $(ls "$R/symb"/seed_*.json 2>/dev/null | wc -l)/30 $(date -Iseconds)"
manifest finished
echo "A8 finished $(date -Iseconds)"
