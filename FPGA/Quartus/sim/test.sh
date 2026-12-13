#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
iverilog -g2012 -s tb_init -o "$tmp/init" rtl/bridge_init.sv sim/bridge_target.sv sim/tb_init.sv
vvp "$tmp/init"
iverilog -g2012 -s tb_sdram_stream -o "$tmp/ram" sim/tb_sdram_stream.sv rtl/sdram_stream.sv
vvp "$tmp/ram"
verilator --binary --timing -Wno-fatal --top-module tb_camera --Mdir "$tmp/obj" \
    sim/{clock_108_model,mt48_model,bridge_target,tb_camera}.sv \
    rtl/{cameralink,bridge_init,aga_capture,frame_store,sdram_stream,video_576p}.sv
for lace in 0 1; do "$tmp/obj/Vtb_camera" +lace=$lace; done
