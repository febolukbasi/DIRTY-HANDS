#!/bin/bash
# Every automatic test, side by side. Under a minute on four cores. Nonzero exit if anything fails.
cd "$(dirname "$0")/.."; T=$(mktemp -d); ps=()
run() { mkdir -p $T/$1; XDG_DATA_HOME=$T/$1 timeout 115 godot --headless --fixed-fps 60 --path . "${@:2}" >$T/$1.log 2>&1; }
run logic res://tests/logic.tscn &
for p in opening laundry morgue court reach; do run $p res://tests/drive.tscn -- part=$p & done
wait; bad=0
for l in logic opening laundry morgue court reach; do
  grep -hE "outcomes over|LOGIC|DRIVE" $T/$l.log; grep -hE "^FAIL|SCRIPT ERROR|WARNING: No " -A1 $T/$l.log
  grep -qE "(LOGIC|DRIVE).*PASSED" $T/$l.log && ! grep -qE "SCRIPT ERROR" $T/$l.log || { echo "^^ $l"; bad=1; }
done; exit $bad
