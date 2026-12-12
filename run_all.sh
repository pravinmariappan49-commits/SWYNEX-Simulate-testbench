#!/usr/bin/env bash
# Reproduce everything. Run from anywhere:  bash scripts/run_all.sh
# Needs: Icarus Verilog >= 11 (iverilog, vvp), Python 3 (+ matplotlib optional)
set -u
cd "$(dirname "$0")/.."
mkdir -p results logs build

echo "== 1. Main run: DUT = digital_controller"
iverilog -g2012 -o build/sim_main tb/tb_digital_controller.v rtl/digital_controller.v || exit 1
vvp build/sim_main | tee logs/sim_main.log
cp results/observed_outputs.csv results/observed_outputs_main.csv
cp results/waves.vcd results/waves_main.vcd

echo; echo "== 2. Mutation check (testbench MUST report FAIL for each mutant)"
for m in mut1_ignore_reset mut2_or_inputs mut3_ignore_enable; do
  iverilog -g2012 -DDUT=$m -o build/sim_$m tb/tb_digital_controller.v rtl/mutants/mutants.v || exit 1
  vvp build/sim_$m > logs/sim_$m.log
  echo "$m -> $(grep 'TB RESULT' logs/sim_$m.log)   ($(grep -c '|FAIL' logs/sim_$m.log) failing checks)"
done
# restore main-run artefacts (mutant runs overwrite results/*.csv / waves.vcd)
cp results/observed_outputs_main.csv results/observed_outputs.csv
cp results/waves_main.vcd results/waves.vcd
rm results/observed_outputs_main.csv results/waves_main.vcd

echo; echo "== 3. Build validation table + waveform figure"
python3 scripts/make_report.py
