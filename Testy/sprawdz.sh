#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
base=KiCad/AGA_CameraLink_A4000D_E01
kicad-cli sch erc --exit-code-violations --format json -o "$tmp/erc.json" "$base.kicad_sch"
kicad-cli pcb drc --refill-zones --schematic-parity --exit-code-violations --format json -o "$tmp/drc.json" "$base.kicad_pcb"
bash FPGA/Quartus/sim/test.sh
