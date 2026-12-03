#!/usr/bin/env bash
# A7 development (items 1 and 2 of experiments/a6/A6_REPORT.md §4), only on data already open:
#   item 1: linear extension of g beyond the training range (--extrap lin) instead of the clamp;
#   item 2: symbolic search on a fraction of the training rows (--n-sub-frac 0.2) with the full data.
# aegis_a7 = ss2_ident.cpp built in cpp/build_a7 (WinLibs GCC 16.1.0, the MSYS2 toolchain is gone);
# with the A7 options off it reproduces aegis_a5 exactly (checked: SB seed 1 arrow, CT seed 5).
# Resumable. BelowNormal. 6 processes (4 for the full WH arm: memory).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd -W)"; cd "$ROOT"  # Windows path: --holdouts is a comma list
A7="$ROOT/cpp/build_a7/aegis_a7.exe"; R="$ROOT/experiments/results_a7/dev2"; P="$ROOT/experiments/data/processed"  # dev/: aborted overlapping launches, unused
mkdir -p "$R"
one() {
  local arm="$1" s="$2" O="$R/$1"; mkdir -p "$O"
  [ -s "$O/seed_$s.json" ] && return 0
  local a d h hs extra=()
  case "$arm" in
    wh_*) a=(--nx 8 --nz 2 --deg 5 --n-arx 30 --hank 40 --n-sub 4000 --clip-margin 0)
          h="$P/wiener_hammerstein/test.csv"; hs="$P/wiener_hammerstein/holdout_a4.csv" ;;
    sb_*) a=(--nx 4 --nz 2 --deg 7 --n-arx 10 --hank 20 --n-sub 4000 --clip-margin 0.1)
          h="$P/silverbox/test_arrow.csv"; hs="$P/silverbox/holdout_a5.csv,$P/silverbox/test_multisine.csv,$P/silverbox/holdout_a4.csv" ;;
  esac
  case "$arm" in
    wh_std) d="$P/wiener_hammerstein/est.csv"; a+=(--train-end 16000 --val-end 20000) ;;
    wh_full) d="$P/wiener_hammerstein/est_full.csv"; a+=(--train-end 80000 --val-end 100000); extra=(--n-sub-frac 0.2) ;;
    sb_std) d="$P/silverbox/est.csv"; a+=(--train-end 16000 --val-end 20000) ;;
    sb_full) d="$P/silverbox/est_full.csv"; a+=(--train-end 52050 --val-end 65062); extra=(--n-sub-frac 0.2)
             hs="$P/silverbox/holdout_a5.csv,$P/silverbox/test_multisine.csv" ;;  # holdout_a4 is inside the full training set
  esac
  "$ROOT/experiments/phase0/lowprio.sh" "$A7" --data "$d" "${a[@]}" --seed "$s" --iters-lin 300 --iters-nl 1000 \
    --iters-ref 300 --top 3 --ga-pop 16 --ga-gens 12 --short-iters 15 --fallback-dense 1 --rho-select 0.999 --u-clip 1 \
    --extrap lin "${extra[@]}" --holdout "$h" --holdouts "$hs" --warmup 50 --late 1000 --out "$O/seed_$s.json" > "$O/log_$s.txt" 2>&1
}
export -f one; export R P A7 ROOT
seq 1 30 | xargs -P 6 -I{} bash -c 'one "$@"' _ sb_std {};  echo "A7 dev sb_std $(date -Iseconds)"
seq 1 30 | xargs -P 6 -I{} bash -c 'one "$@"' _ wh_std {};  echo "A7 dev wh_std $(date -Iseconds)"
seq 1 30 | xargs -P 6 -I{} bash -c 'one "$@"' _ sb_full {}; echo "A7 dev sb_full $(date -Iseconds)"
seq 1 12 | xargs -P 4 -I{} bash -c 'one "$@"' _ wh_full {}; echo "A7 dev wh_full $(date -Iseconds)"
for arm in sb_std wh_std sb_full wh_full; do echo "$arm $(ls "$R/$arm"/seed_*.json 2>/dev/null | wc -l)"; done
