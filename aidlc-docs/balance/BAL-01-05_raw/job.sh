#!/bin/bash
# usage: job.sh <persona> <mode> <seed>
S=/tmp/claude-0/s/008298017593/scratchpad/r05
P=$1; M=$2; SD=$3; J=${P}_${M}_${SD}
D=$S/iso/$J; mkdir -p $D/home $D/xdg $D/cfg
cd /home/user/TheBetweenkeeper
HOME=$D/home XDG_DATA_HOME=$D/xdg XDG_CONFIG_HOME=$D/cfg PERSONA=$P MODE=$M CAMPAIGNS=1 SEED=$SD OUT=$S/out/$J.md \
  timeout 1800 godot --headless --path . -s res://tools/balance/run_balance.gd > $S/log/$J.log 2>&1
echo "$J exit=$?" >> $S/done.txt
