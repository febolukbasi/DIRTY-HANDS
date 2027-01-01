#!/bin/bash
# Camera shots with software Vulkan. tools/shot.sh scene out.png "x,y,z,lx,ly,lz,fov;..." preset frames extra...
cd "$(dirname "$0")/.."
timeout -k 2 ${LIMIT:-110} xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution ${RES:-640x360} --audio-driver Dummy res://tests/shot.tscn -- --shots scene=$1 out=$2 "cam=$3" preset=${4:-0} frames=${5:-6} "${@:6}" 2>&1 | grep -E "SCRIPT|ERROR|shot|Missing" | grep -v tangents | head -${LINES_MAX:-12}
