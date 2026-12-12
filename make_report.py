#!/usr/bin/env python3
"""Builds results/validation-results.csv (from validation-template layout) and
results/practice_waveform.png from the simulation outputs. Standard library +
optional matplotlib. Run from anywhere (called by run_all.sh)."""
import csv, os, re
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
def p(*a): return os.path.join(root, *a)

rows = list(csv.DictReader(open(p("results", "observed_outputs.csv"))))
prac = [r for r in rows if r["source"] == "practice"]
inv  = [r for r in rows if r["source"] == "invalid"]
dire = [r for r in rows if r["source"] == "directed"]
npass = lambda rs: sum(r["status"] == "PASS" for r in rs)

def mutant(name):
    log = open(p("logs", f"sim_{name}.log")).read()
    fails = re.findall(r"CASE\|[^\n]*\|FAIL", log)
    ids = sorted({f.split("|")[2] for f in fails})
    res = re.search(r"TB RESULT: (\w+)", log).group(1)
    return res, ids

out = []
out.append(["T01", "Normal input (practice-data.csv, 16 vectors)",
    "16/16 observed outputs equal expected_output; output_y=1 only for T08",
    f"{npass(prac)}/{len(prac)} match; output_y=1 only for "
    + ",".join(r["case_id"] for r in prac if r["observed"] == "1"),
    "PASS" if npass(prac) == len(prac) == 16 else "FAIL",
    "results/observed_outputs.csv (source=practice); logs/sim_main.log"])
out.append(["T02", "Missing or empty input (synthetic-invalid.csv S01 empty field, S03 short row; plus directed D01-D02 undriven input_b=z)",
    "S01,S03 rejected as missing_field and never driven; D01 -> x (not silently 0/1); D02 -> 0 (masked by a=0)",
    "; ".join(f'{r["case_id"]}:{r["observed"]}' for r in inv if r["case_id"] in ("S01","S03"))
    + "; " + "; ".join(f'{r["case_id"]}:{r["observed"]}' for r in dire if r["case_id"] in ("D01","D02")),
    "PASS" if all(r["status"]=="PASS" for r in inv if r["case_id"] in ("S01","S03"))
              and all(r["status"]=="PASS" for r in dire if r["case_id"] in ("D01","D02")) else "FAIL",
    "results/observed_outputs.csv (source=invalid, directed); logs/sim_main.log"])
out.append(["T03", "Constraint violation (documented constraint: every field present and 0/1) - S02 value 2, S04 value -1",
    "Both rows rejected as out_of_range and never driven into the DUT",
    "; ".join(f'{r["case_id"]}:{r["observed"]}' for r in inv if r["case_id"] in ("S02","S04")),
    "PASS" if all(r["status"]=="PASS" for r in inv if r["case_id"] in ("S02","S04")) else "FAIL",
    "results/observed_outputs.csv (source=invalid); logs/sim_main.log"])
out.append(["T04", "Unknown/floating inputs, reset priority (directed D03-D06)",
    "D03->0, D04->0, D05->x, D06->0",
    "; ".join(f'{r["case_id"]}:{r["observed"]}' for r in dire if r["case_id"] in ("D03","D04","D05","D06")),
    "PASS" if all(r["status"]=="PASS" for r in dire if r["case_id"] in ("D03","D04","D05","D06")) else "FAIL",
    "results/observed_outputs.csv (source=directed)"])
for i, (m, what) in enumerate([("mut1_ignore_reset","reset ignored"),
                               ("mut2_or_inputs","OR instead of AND"),
                               ("mut3_ignore_enable","enable ignored")], start=5):
    res, ids = mutant(m)
    out.append([f"T0{i}", f"Mutation check: {m} ({what})",
        "Testbench reports TB RESULT: FAIL (fault detected)",
        f"TB RESULT: {res}; failing cases: {','.join(ids)}",
        "PASS" if res == "FAIL" else "FAIL",
        f"logs/sim_{m}.log"])

with open(p("results", "validation-results.csv"), "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["test_id","test_case","expected","observed","pass_fail","evidence"])
    w.writerows(out)
print("wrote results/validation-results.csv")
for r in out: print(r[0], r[4], "-", r[1][:60])

try:
    import matplotlib; matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    sig = ["reset","enable","input_a","input_b","observed"]
    fig, axs = plt.subplots(len(sig), 1, figsize=(10, 5), sharex=True)
    x = list(range(len(prac)+1))
    for ax, s in zip(axs, sig):
        y = [int(r[s]) for r in prac]; y.append(y[-1])
        ax.step(x, y, where="post", lw=1.8)
        ax.set_ylim(-0.2, 1.2); ax.set_yticks([0,1])
        ax.set_ylabel("output_y" if s=="observed" else s, rotation=0, ha="right", va="center")
    axs[-1].set_xticks([i+0.5 for i in range(len(prac))])
    axs[-1].set_xticklabels([r["case_id"] for r in prac], fontsize=8)
    axs[0].set_title("Practice vectors T01-T16 (re-plotted from results/observed_outputs.csv; synthetic data)")
    fig.tight_layout(); fig.savefig(p("results", "practice_waveform.png"), dpi=130)
    print("wrote results/practice_waveform.png")
except ImportError:
    print("matplotlib missing - skipped figure")
