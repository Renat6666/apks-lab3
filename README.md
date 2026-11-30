# apks-lab3 — SPI Master/Slave на VHDL

Лабораторна робота №3 «Розробка та верифікація послідовних комунікаційних протоколів на ПЛІС».
Виконав: Оліферчук Ренат Миколайович, КІ-408. **Варіант 15: SPI, VHDL.**

## Структура

| Файл | Призначення |
|------|-------------|
| `rtl/spi_master.vhd` | Master: генерація SCK і SS_n, передавач MOSI (Tx), приймач MISO (Rx), режими 0–3 |
| `rtl/spi_slave.vhd`  | Slave: синхронізація ліній, прийом MOSI (Rx), відповідь у MISO |
| `rtl/spi_top.vhd`    | Верхній рівень для синтезу (master + slave) |
| `tb/spi_tb.vhd`      | Тестбенч: режим 0 (master↔slave), режим 3 (master↔поведінкова модель), перевірка стану спокою |
| `sim/run_sim.sh`     | Симуляція в GHDL, файл `spi_tb.vcd` |
| `syn/synth.sh`       | Синтез GHDL → Yosys (iCE40) |
| `syn/nextpnr.log`, `syn/yosys.log` | Звіти ресурсів і часового аналізу |

## Запуск (OSS CAD Suite або Docker-образи hdlc/*)

```bash
./sim/run_sim.sh                       # ALL TESTS PASSED, sim/spi_tb.vcd
gtkwave sim/spi_tb.vcd                 # осцилограми
./syn/synth.sh                         # syn/spi_top.json
nextpnr-ice40 --hx8k --package cb132 --json syn/spi_top.json --asc syn/spi_top.asc --freq 50 --seed 1
```

Параметри: f_clk = 50 МГц, CLK_DIV = 4 → f_SCK = 6,25 МГц, слово 8 біт, MSB first.
Результат для iCE40 HX8K: 104 логічні комірки (1 %), Fmax = 190,59 МГц.
