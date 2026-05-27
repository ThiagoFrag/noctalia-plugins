#!/bin/bash
# AirPlay receiver launcher for Noctalia / niri / Wayland on AMD RDNA4.
#
# Decode is forced to software (-avdec) because mesa 26 + RX 9070 has a
# GstIntRange caps bug in vah264dec that breaks the pipeline.
#
# Sync is disabled at every layer (-vsync no, sink sync/async/qos=false)
# because the iPhone clock jitter over Wi-Fi causes waylandsink to stall
# its buffer queue instead of dropping frames.

export GST_PLUGIN_FEATURE_RANK="vah264dec:NONE,vah264enc:NONE,vaapidecodebin:NONE"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-1}"

NAME="${1:-Noctalia AirPlay}"

pkill -x uxplay 2>/dev/null
sleep 0.3

exec uxplay \
  -n "$NAME" \
  -p 7000 \
  -nh \
  -avdec \
  -vsync no \
  -nc \
  -bt709 \
  -vs "waylandsink name=uxplay-mirror sync=false async=false qos=false"
