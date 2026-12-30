"""Exercise serial peripherals in RTL and check the startup of the synthesized image."""
import argparse
import os
from pathlib import Path
import re
import shutil
import sys

sys.dont_write_bytecode = True

from run import OUT, ROOT, RTL, core_sources, run

SOC = ROOT / "SoC/MiniMIPS32_Lite_FullSyS.srcs/sources_1/new"


def main():
    parser = argparse.ArgumentParser()
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--course", type=Path, nargs=2, metavar=("ROM_COE", "RAM_COE"))
    mode.add_argument("--netlist", type=Path, metavar="SYNTH_FUNCSIM")
    parser.add_argument("--board-rate", action="store_true")
    parser.add_argument("--bram", action="store_true",
                        help="Exercise memory files emitted by the cloud block RAM build")
    parser.add_argument("--waves", action="store_true")
    config = parser.parse_args()
    if config.netlist and (config.board_rate or config.bram):
        parser.error("Netlist simulation already fixes clock and storage")
    bin_dir = Path(os.environ["VIVADO_BIN"]) if "VIVADO_BIN" in os.environ else None
    if config.netlist:
        build = OUT / "soc/netlist-startup" / config.netlist.resolve().parent.name
    else:
        label = ("course" if config.course else "sort") + ("-board-rate" if config.board_rate else "")
        build = OUT / "soc" / (label + ("-bram" if config.bram else ""))
    build.mkdir(parents=True, exist_ok=True)
    for index, segment in enumerate(("inst", "data")):
        image = build / f"{segment}.coe"
        if config.course:
            shutil.copyfile(config.course[index], image)
        elif not config.netlist:
            shutil.copyfile(OUT / "asm" / f"uart_sort_{segment}.coe", image)
    bench = ROOT / "tests/rtl/tb_soc.sv"
    top = ("tb_course_board_rate" if config.course and config.board_rate else
           "tb_course" if config.course else
           "tb_soc_board_rate" if config.board_rate else "tb_soc")
    elaborate = [top, "-timescale", "1ns/1ps", "-debug", "typical", "-s", "soc_sim"]
    if config.netlist:
        executable = shutil.which("xvlog.bat")
        if bin_dir is None and executable is None:
            raise SystemExit("Set VIVADO_BIN to the directory containing xvlog")
        tool_dir = bin_dir or Path(executable).parent
        glbl = tool_dir.parent / "data/verilog/src/glbl.v"
        compile_args = ["-sv", "-d", "SOC_NETLIST", config.netlist.resolve(), glbl, bench]
        elaborate += ["glbl", "-L", "unisims_ver", "-L", "secureip"]
    else:
        sources = [*core_sources(), *sorted(SOC.glob("*.sv"))]
        opts = []
        if config.bram:
            cloud = OUT / "cloud" / ("course-bram" if config.course else "sort-bram")
            for segment, name in (("inst", "rom_init.mem"), ("data", "ram_init.mem")):
                words = (build / f"{segment}.coe").read_text().splitlines()[2:]
                expected = [int(word, 16) for word in words if word.strip()]
                actual = [int(word, 2) for word in (cloud / name).read_text().splitlines()]
                if actual != expected + [0] * (16384 - len(expected)):
                    raise SystemExit(f"Stale or invalid memory initialization: {cloud / name}")
                shutil.copyfile(cloud / name, build / name)
            opts = ["-d", "BLOCK_STORAGE"]
        compile_args = ["-sv", *opts, "-i", RTL, *sources, bench]
    run("xvlog", compile_args, build, build / "compile.log", bin_dir)
    run("xelab", elaborate, build, build / "elaborate.log", bin_dir)
    args = ["soc_sim"]
    args += ["-tclbatch", ROOT / "tests/rtl/waves.tcl"] if config.waves else ["-runall"]
    console = run("xsim", args, build, build / "console.log", bin_dir)
    serial = bytes(int(value, 16) for value in re.findall(r"^TX ([0-9a-f]{2})$", console, re.M))
    (build / "uart.bin").write_bytes(serial)
    (build / "uart.txt").write_text(repr(serial) + "\n", encoding="ascii")
    status = next((ln for ln in console.splitlines() if ln.startswith("PASS ")), None)
    if not status:
        raise SystemExit(f"SoC simulation failed, see {build}")
    print(status)
    print(repr(serial))


if __name__ == "__main__":
    main()