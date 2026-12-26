#!/bin/bash
# usage (repo root = cwd): OUT=<shot dir> run.sh <probe>
P=/tmp/claude-0/s/399245956781/scratchpad/pf15
mkdir -p $OUT
timeout ${PT:-600} tools/isolated_run.sh xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 --fixed-fps 60 -s $P/$1.gd -- --out=$OUT > $OUT/$1.log 2>&1
echo "exit $?"
grep "^CHECK\|SCRIPT ERROR\|PROBE DONE" $OUT/$1.log | cut -c1-300
