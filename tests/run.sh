#!/bin/bash
# Every automatic test, side by side. Under a minute on four cores. Nonzero exit if anything fails.
cd "$(dirname "$0")/.."; T=$(mktemp -d); ps=()
run() { mkdir -p $T/$1; XDG_DATA_HOME=$T/$1 timeout 170 godot --headless --fixed-fps 60 --path . "${@:2}" >$T/$1.log 2>&1; echo $? >$T/$1.code; }
run logic res://tests/logic.tscn &
run campaign res://tests/campaign.tscn &
EXTRA=$(ls cases/*.txt 2>/dev/null | xargs -n1 basename | sed "s/.txt//;/^home$/d")
python3 tools/build_cases.py >$T/build.log || { cat $T/build.log; exit 1; }; grep "^  " $T/build.log
run dressing res://tests/dressing.tscn &
run fit res://tests/fit.tscn &
for p in opening laundry morgue court reach hub replay motion road uses endings story $EXTRA; do run $p res://tests/drive.tscn -- part=$p &
  while [ $(jobs -rp | wc -l) -ge 6 ]; do sleep .2; done; done
wait; bad=0
for l in logic campaign dressing fit opening laundry morgue court reach hub replay motion road uses endings story $EXTRA; do
  grep -hE "outcomes over|whole story|LOGIC|DRIVE|DRESSING|FIT" $T/$l.log; grep -hE "^FAIL|SCRIPT ERROR|WARNING: No " -A1 $T/$l.log | sort | uniq -c | sort -rn | head -14
  grep -qE "(LOGIC|DRIVE|DRESSING|FIT).*PASSED" $T/$l.log && ! grep -qE "SCRIPT ERROR|WARNING: No " $T/$l.log || { echo "^^ $l (exit $(cat $T/$l.code))"; tail -n 6 $T/$l.log | cut -c1-200; bad=1; }
done; exit $bad
