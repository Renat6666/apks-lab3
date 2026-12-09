#!/usr/bin/env bash
# Симуляція тестбенча spi_tb у GHDL (VHDL-2008); результат - spi_tb.vcd для GTKWave.
set -euo pipefail
cd "$(dirname "$0")"
ghdl -a --std=08 ../rtl/spi_master.vhd ../rtl/spi_slave.vhd ../rtl/spi_top.vhd ../tb/spi_tb.vhd
ghdl -e --std=08 spi_tb
ghdl -r --std=08 spi_tb --vcd=spi_tb.vcd
