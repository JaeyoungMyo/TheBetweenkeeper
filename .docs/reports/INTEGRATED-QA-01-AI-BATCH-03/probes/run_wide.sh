#!/bin/bash
# usage: run.sh <probe> ; repo root must be cwd
S=/tmp/claude-0/s/399245956781/scratchpad/b3
timeout ${PT:-500} tools/isolated_run.sh xvfb-run -a -s "-screen 0 2560x1440x24" godot --path . --resolution ${RES:-1920x1080} --fixed-fps 60 -s $S/$1.gd -- --out=$S/shots $EXTRA > $S/$1.log 2>&1
echo "exit $?"
grep "^CHECK\|^INFO\|SCRIPT ERROR\|PROBE DONE\|Parse Error" $S/$1.log | cut -c1-300
grep -A3 "SCRIPT ERROR\|Parse Error" $S/$1.log | head -12
