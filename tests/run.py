"""Run golden-trace and self-checking assembly regressions with XSim."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
RTL = ROOT / "CPU/Mcpu/MiniMIPS_Lite.srcs/sources_1/new"
OUT = ROOT / "out"
GOLDEN = ROOT / "TEMU/mips_sc/test_output"
DIRECTED = {"alu": 0, "shift": 0, "lanes": 2, "hazards": 2, "delay": 0, "rom_access": 8}
MODES = {"base": "tb_core", "wait": "tb_core_wait", "predict": "tb_core_predict",
         "predict-wait": "tb_core_predict_wait"}


def run(tool, args, cwd, log, bin_dir):
    executable = bin_dir / (tool + ".bat") if bin_dir else shutil.which(tool + ".bat")
    if not executable:
        raise SystemExit(f"Set VIVADO_BIN to the directory containing {tool}")
    with log.open("w", encoding="utf-8") as output:
        result = subprocess.run([str(executable), *(a.as_posix() if isinstance(a, Path) else str(a) for a in args)], cwd=cwd,
                                stdout=output, stderr=subprocess.STDOUT)
    if result.returncode:
        raise SystemExit(f"{tool} failed, see {log}")
    return log.read_text(encoding="utf-8", errors="replace")


def core_sources():
    types = RTL / "pipeline_types.sv"
    return [types, *(p for p in sorted(RTL.rglob("*.sv"))
                     if p.name not in (types.name, "MiniMIPS32_Lite_FullSyS.sv")),
            ROOT / "tests/rtl/memory_models.sv"]


def check_trace(actual, expected, case_dir):
    if actual == expected:
        return
    index = next((i for i, (a, b) in enumerate(zip(actual, expected)) if a != b),
                 min(len(actual), len(expected)))
    raise SystemExit(f"{case_dir.name}: mismatch at record {index + 1}, "
                     f"RTL={actual[index:index+1]} TEMU={expected[index:index+1]}, see {case_dir}")


def simulate(mode, names, images, directed, waves, bin_dir, reference, selected):
    build = OUT / "core" / mode
    build.mkdir(parents=True, exist_ok=True)
    sources = [*core_sources(),
               ROOT / "tests/rtl/tb_core.sv"]
    run("xvlog", ["-sv", "-i", RTL, *sources], build, build / "compile.log", bin_dir)
    run("xelab", [MODES[mode], "-timescale", "1ns/1ps", "-debug", "typical", "-s", "core_sim"],
        build, build / "elaborate.log", bin_dir)
    summary = []
    for name in names:
        case_dir = build / name
        case_dir.mkdir(exist_ok=True)
        for segment in ("inst", "data"):
            shutil.copyfile(images / f"{name}_{segment}.coe", case_dir / f"{segment}.coe")
            shutil.copyfile(case_dir / f"{segment}.coe", build / f"{segment}.coe")
        trace = build / "actual.trace"
        trace.unlink(missing_ok=True)
        args = ["core_sim", "-log", case_dir / "xsim.log"]
        if waves:
            args += ["-tclbatch", ROOT / "tests/rtl/waves.tcl", "-wdb", case_dir / "core.wdb"]
        else:
            args += ["-runall"]
        console = run("xsim", args, build, case_dir / "console.log", bin_dir)
        status = next((ln for ln in console.splitlines() if ln.startswith("PASS ")), None)
        if not status:
            raise SystemExit(f"{mode}/{name}: simulation failed, see {case_dir}")
        actual = trace.read_text().splitlines()
        shutil.copyfile(trace, case_dir / "actual.trace")
        events = [ln for ln in console.splitlines() if ln.startswith(("RETIRE ", "STORE "))]
        # Store ordering relative to the same-cycle retirement print is a bench detail.
        by_event = [[ln for ln in events if ln.startswith(tag)] for tag in ("RETIRE ", "STORE ")]
        if directed:
            if len(by_event[1]) != DIRECTED[name]:
                raise SystemExit(f"{mode}/{name}: store count differs, see {case_dir}")
            if name in reference and reference[name] != by_event:
                raise SystemExit(f"{mode}/{name}: architectural event stream differs, see {case_dir}")
            reference.setdefault(name, by_event)
        else:
            expected = (images / f"{name}_golden_trace.txt").read_text().splitlines()
            check_trace(actual, expected, case_dir)
        summary.append(f"{name} {status} writes={len(actual)}")
        print(f"{mode:12s} {summary[-1]}", flush=True)
    label = "directed" if directed else "golden"
    if selected:
        label += "-selected"
    (build / f"{label}-summary.txt").write_text("\n".join(summary) + "\n", encoding="ascii")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("cases", nargs="*")
    parser.add_argument("--directed", action="store_true")
    parser.add_argument("--mode", choices=[*MODES, "all"], default="base")
    parser.add_argument("--waves", action="store_true")
    config = parser.parse_args()
    bin_dir = Path(os.environ["VIVADO_BIN"]) if "VIVADO_BIN" in os.environ else None
    images = OUT / "asm" if config.directed else GOLDEN
    available = (list(DIRECTED) if config.directed else
                 [p.name.removesuffix("_golden_trace.txt") for p in sorted(GOLDEN.glob("*_golden_trace.txt"))])
    names = config.cases or available
    if not names or set(names) - set(available):
        raise SystemExit(f"Expected cases from {images}: {available}")
    reference = {}
    for mode in MODES if config.mode == "all" else (config.mode,):
        simulate(mode, names, images, config.directed, config.waves, bin_dir, reference,
                 bool(config.cases))


if __name__ == "__main__":
    main()