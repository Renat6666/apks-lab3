#!/usr/bin/env bash
# Синтез spi_top для Lattice iCE40 HX8K (cb132): GHDL -> Yosys -> nextpnr-ice40.
set -euo pipefail
cd "$(dirname "$0")"
ghdl --synth --std=08 --out=verilog ../rtl/spi_master.vhd ../rtl/spi_slave.vhd ../rtl/spi_top.vhd -e spi_top > spi_top.v
yosys -q -l yosys.log -p "read_verilog spi_top.v; synth_ice40 -top spi_top -json spi_top.json; stat"
