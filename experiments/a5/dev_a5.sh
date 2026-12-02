#!/usr/bin/env bash
# A5 development (before the pre-registration) on the A4 segments, already open
# (experiments/a4/A4_REPORT.md); A4 configuration plus --rho-select 0.999 --u-clip 1. Variant 3:
# stability (certified rho(A) < 0.999) is an admissibility condition of the final models only;
# the symbolic search starts from the A4 dense base. Variant 1 (--rho-max, LM step rejection)
# stalled the WH fit: results_a5/dev_v1_rhomax. Variant 2 (--rho-base 1, stability also for the
# search base) left WH seeds 4 and 21 without a model: results_a5/dev_v2_rhobase. Variant 4
# (current): variant 3 plus a rescue (no stable final model -> symbolic search repeated once from
# the last dense iterate); only WH seed 18 rescued; variant 3 alone: results_a5/dev_v3_norescue. Resumable.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; cd "$ROOT"
SS="$ROOT/cpp/build_ss/aegis_a5.exe"; R="$ROOT/experiments/results_a5/dev"; P="$ROOT/experiments/data/processed"
one() {
  local b="$1" s="$2" O="$R/$1"; mkdir -p "$O"
  [ -s "$O/seed_$s.json" ] && return 0
  case "$b" in
    wiener_hammerstein) a=(--train-end 16000 --val-end 20000 --nx 8 --nz 2 --deg 5 --n-arx 30 --hank 40 --n-sub 4000 --clip-margin 0) ;;
    silverbox) a=(--train-end 16000 --val-end 20000 --nx 4 --nz 2 --deg 7 --n-arx 10 --hank 20 --n-sub 4000 --clip-margin 0.1) ;;
  esac
  "$ROOT/experiments/phase0/lowprio.sh" "$SS" --data "$P/$b/est.csv" "${a[@]}" --seed "$s" --iters-lin 300 --iters-nl 1000 \
    --iters-ref 300 --top 3 --ga-pop 16 --ga-gens 12 --short-iters 15 --fallback-dense 1 --rho-select 0.999 --u-clip 1 \
    --holdout "$P/$b/holdout_a4.csv" --warmup 50 --late 1000 --out "$O/seed_$s.json" > "$O/log_$s.txt" 2>&1
}
export -f one; export R P SS ROOT
for b in wiener_hammerstein silverbox; do
  seq 1 30 | xargs -P 6 -I{} bash -c 'one "$@"' _ "$b" {}
  echo "A5 dev $b $(ls "$R/$b"/seed_*.json 2>/dev/null | wc -l)/30 $(date -Iseconds)"
done
