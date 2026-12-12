# Task 03 – Simulate Testbench (Simulated Digital Controller)

Swynex VLSI Design Internship, Curriculum V2. All data is **synthetic / fictional practice data**; no credentials, personal data or real systems are involved.

## What this delivers
| Required output | File |
|---|---|
| **Testbench** (self-checking, Verilog) | `tb/tb_digital_controller.v` |
| DUT under test | `rtl/digital_controller.v` |
| Validation evidence (expected / observed / evidence) | `results/validation-results.csv`, `results/observed_outputs.csv`, `logs/*.log`, `results/waves.vcd`, `results/practice_waveform.png` |
| Original-to-output workflow | below + `scripts/run_all.sh` |

## Result summary
| Check | Result |
|---|---|
| 16 practice vectors vs `expected_output` | **16 / 16 match** (output is 1 only for T08) |
| Synthetic invalid rows (missing field, out-of-range) | **4 / 4 rejected, none driven into the DUT** |
| Directed X/Z tests D01–D06 | **6 / 6 as expected** |
| Mutation check (3 deliberately broken DUTs) | **3 / 3 detected** (testbench reports FAIL) |

## Workflow (original → output)
```
data/original/*.csv  (untouched supplied files)
        │ copy
data/practice-data.csv ──► tb_digital_controller.v ──drives──► digital_controller.v
data/synthetic-invalid.csv ─┘      (Icarus Verilog / vvp)            │
                                   │ compares output_y === expected_output
                                   ▼
          results/observed_outputs.csv + logs/sim_main.log + results/waves.vcd
                                   │ scripts/make_report.py
                                   ▼
          results/validation-results.csv + results/practice_waveform.png
```

## How to reproduce
Requirements: Icarus Verilog 11+ (tested 12.0), Python 3 (matplotlib optional, for the PNG).
```bash
bash scripts/run_all.sh
```
Expected tail: `TB RESULT: PASS` for the main run, `TB RESULT: FAIL` for each of the three mutants, then the validation table. Open `results/waves.vcd` in GTKWave to see the waveforms.

## Testbench structure
* **Part A** – reads `practice-data.csv` row by row (`$fgets`/`$sscanf`), drives `reset, enable, input_a, input_b`, waits 10 ns, compares `output_y` with `expected_output` using `===` (so X/Z can never pass as 0/1). Also checks that exactly 16 records were simulated.
* **Part B** – reads `synthetic-invalid.csv`. Documented constraint: **every field must be present and equal to 0 or 1**. A violating row must be *rejected* and must *not* be driven. (S01 empty field, S02 value 2, S03 short row, S04 value −1.) Missing values are reported, never silently replaced.
* **Part C** – directed four-state tests, a signal-level "missing input" (`z` = undriven, `x` = unknown): D01 `b=z` with others enabling → `x`; D02 `a=0` masks `b=z` → `0`; D03 reset masks `b=x` → `0`; D04 enable=0 masks `b=x` → `0`; D05 `reset=x` → `x`; D06 reset=1 masks `enable=z` → `0`.
* **Mutation check** – `rtl/mutants/mutants.v` contains three broken copies (reset ignored, OR instead of AND, enable ignored). The testbench must FAIL on all of them; this shows that a PASS on the real DUT is meaningful.

## Validation table (see `results/validation-results.csv` for the full text)
| ID | Case | Expected | Observed | Result |
|---|---|---|---|---|
| T01 | Normal – 16 practice vectors | all match; only T08 = 1 | 16/16 match | PASS |
| T02 | Missing/empty input (S01, S03, D01, D02) | rejected / `x` / masked `0` | as expected | PASS |
| T03 | Constraint violation (S02, S04) | rejected, not driven | rejected (out_of_range) | PASS |
| T04 | Unknown/floating inputs (D03–D06) | 0, 0, x, 0 | 0, 0, x, 0 | PASS |
| T05–T07 | Mutants 1–3 | testbench FAILs | FAIL (fault detected) | PASS |

## Assumptions and decisions
1. `practice-data.csv` has no clock column, so the DUT is modelled as **purely combinational**: `output_y = ~reset & enable & input_a & input_b` (reset has priority). This matches all 16 rows.
2. The preceding task's (Task 02) Verilog was not re-supplied, so a small baseline DUT was **reconstructed from the supplied input**, as the learning guide allows. To test your own Task 02 module instead, keep the port names `reset, enable, input_a, input_b, output_y` (or edit the instance in the testbench) and compile it in place of `rtl/digital_controller.v`.
3. "Expected output" for four-state tests is the standard Verilog result of the AND expression (e.g. `1 & x = x`, `0 & x = 0`).
4. `case_id` is treated as text; the testbench reads it as a letter + number (`T01`, `S01`, …).
5. The 10 ns settle time is arbitrary; it is only there to make waveforms readable.

## Limitations
* RTL simulation only – no gate-level, timing or synthesis checks.
* Because the DUT is combinational there are no clock, reset-timing or sequential tests.
* The CSV parser is intentionally simple: it checks field count and the 0/1 range, not every possible malformed-file case (e.g. non-numeric text).
* Four-state X/Z results describe simulator semantics, not the physical behaviour of a floating pin.
* The 16 practice vectors are the complete truth table of 4 inputs, so Part A is exhaustive for this DUT.

## Folder layout
```
rtl/            DUT + mutants        tb/        testbench
data/original/  supplied CSVs        data/      working inputs (+ synthetic-invalid.csv)
results/        outputs, VCD, PNG    logs/      simulator logs
scripts/        run_all.sh, make_report.py
```
