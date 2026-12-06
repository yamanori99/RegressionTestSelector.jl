#!/bin/bash
# Stage 3 replay for one Julia channel (see notes/stage3-plan.md).
#   replay.sh <channel> <clone dir> <run id> <ctl|full>
# ctl : state 19 is recorded; state 20 is planned twice (determinism control, and step 20).
# full: states 0..20; each state k>0 is planned with the recording of k-1, then recorded.
# Every log and report is a NEW file (noclobber); nothing is overwritten.
set -u -C
CH=$1; DIR=$2; RUN=$3; MODE=$4
NOTES=/Users/dlab/GitHub/RegressionTestSelector.jl/notes
LOGS=$NOTES/logs
RESULTS=$LOGS/replay-$RUN-$CH.tsv
STATES=(dc4551c a635d8a 363d169 43f9885 58d3a7f 6715730 0a16b76 5a595da 284028b a7e7c1d a46b451 211d655 3c28018 33f901d 706103f fff6857 4554165 0c5e2c3 c4ed240 52975e1 87f3895)
LIMIT=3600   # seconds per Pkg.test

mkdir -p "$LOGS"
cd "$DIR" || exit 2

checkout_state() {  # k
  local sha=${STATES[$1]}
  git checkout -q --force "$sha" || return 1
  sed -i '' 's/^julia = "1.15"$/julia = "1.14, 1.15"/' Project.toml RegressionTestSelectorCLI/Project.toml
  grep -q '^julia = "1.14, 1.15"$' Project.toml && grep -q '^julia = "1.14, 1.15"$' RegressionTestSelectorCLI/Project.toml
}

# kind(plan|record|planA|planB) k
run_pkg_test() {
  local kind=$1 k=$2 sha=${STATES[$2]} ts log rep t0 rc summary base
  ts=$(date +%Y%m%d-%H%M%S)
  log=$LOGS/$CH-$ts-replay-$RUN-$(printf %02d "$k")-$sha-$kind.log
  rep=-
  mkdir -p .rts
  case $kind in
    plan*) rm -f .rts/report.tsv
           t0=$SECONDS
           RTS_MODE=plan RTS_EXPLAIN=on gtimeout $LIMIT julia +$CH --project -e 'using Pkg; Pkg.test()' > "$log" 2>&1; rc=$? ;;
    record) rm -f .rts/trace.tsv .rts/flows.tsv .rts/report.tsv
           t0=$SECONDS
           RTS_MODE=record gtimeout $LIMIT julia +$CH --project -e 'using Pkg; Pkg.test()' > "$log" 2>&1; rc=$? ;;
  esac
  if [ "${kind#plan}" != "$kind" ] && [ -f .rts/report.tsv ]; then
    rep=$LOGS/replay-$RUN-$CH-$(printf %02d "$k")-$sha-$kind.report.tsv
    cp -n .rts/report.tsv "$rep"
  fi
  local have_trace=no; [ -f .rts/trace.tsv ] && have_trace=yes
  summary=$(grep -E '^RegressionTestSelector +\|' "$log" | tail -1 | tr -s ' ' | tr '\t' ' ')
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$k" "$sha" "$kind" "$rc" "$((SECONDS - t0))" "$have_trace" "${summary:--}" "$(basename "$log")|$(basename "$rep")" >> "$RESULTS"
  return 0
}

if [ ! -e "$RESULTS" ]; then printf 'k\tsha\tkind\texit\tseconds\ttrace\tsummary\tfiles\n' > "$RESULTS"; fi
{ julia +$CH -e 'using InteractiveUtils; versioninfo(verbose=false)'; echo "mode=$MODE dir=$DIR run=$RUN"; } > "$LOGS/$CH-$(date +%Y%m%d-%H%M%S)-replay-$RUN-versioninfo.txt" 2>&1

if [ "$MODE" = ctl ]; then
  checkout_state 19 && run_pkg_test record 19
  checkout_state 20 && { run_pkg_test planA 20; run_pkg_test planB 20; }
else
  for k in $(seq 0 20); do
    if ! checkout_state "$k"; then printf '%s\t%s\tcheckout\t1\t0\t-\t-\t-\n' "$k" "${STATES[$k]}" >> "$RESULTS"; continue; fi
    [ "$k" -gt 0 ] && run_pkg_test plan "$k"
    run_pkg_test record "$k"
  done
fi
echo "done" >> "$RESULTS.done"
