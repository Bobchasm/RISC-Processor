#!/usr/bin/env python3

import os
import queue
import re
import subprocess
import sys
import threading
import tkinter as tk
from tkinter import messagebox, ttk


ANSI_ESCAPE = re.compile(r"\x1b\[[0-9;]*m")


class TemuGUI:
    def __init__(self, root, executable):
        self.root = root
        self.executable = executable
        self.output = queue.Queue()
        self.process = None

        self.root.title("TEMU Graphical Debugger")
        self.root.geometry("1100x700")
        self.root.minsize(900, 560)
        self.root.columnconfigure(0, weight=1)
        self.root.rowconfigure(2, weight=1)

        self._build_controls()
        self._build_output()
        self._build_command_bar()
        self._start_temu()
        self.root.after(50, self._drain_output)
        self.root.protocol("WM_DELETE_WINDOW", self._close)

    def _build_controls(self):
        controls = ttk.Frame(self.root, padding=8)
        controls.grid(row=0, column=0, sticky="ew")

        ttk.Label(controls, text="Steps").pack(side="left")
        self.step_count = tk.StringVar(value="1")
        ttk.Spinbox(
            controls, from_=1, to=100000, width=8, textvariable=self.step_count
        ).pack(side="left", padx=(4, 6))
        ttk.Button(controls, text="Step", command=self._step).pack(side="left")
        ttk.Button(
            controls, text="Continue", command=lambda: self._send("c")
        ).pack(side="left", padx=4)
        ttk.Button(
            controls, text="Registers", command=lambda: self._send("info r")
        ).pack(side="left", padx=4)
        ttk.Button(
            controls, text="Watchpoints", command=lambda: self._send("info w")
        ).pack(side="left", padx=4)
        ttk.Button(
            controls, text="Help", command=lambda: self._send("help")
        ).pack(side="left", padx=4)
        ttk.Button(controls, text="Exit", command=self._close).pack(side="right")

        tools = ttk.Frame(self.root, padding=(8, 0, 8, 8))
        tools.grid(row=1, column=0, sticky="ew")

        ttk.Label(tools, text="Memory address").pack(side="left")
        self.memory_address = tk.StringVar(value="0x80000000")
        ttk.Entry(tools, width=14, textvariable=self.memory_address).pack(
            side="left", padx=(4, 8)
        )
        ttk.Label(tools, text="Count").pack(side="left")
        self.memory_count = tk.StringVar(value="8")
        ttk.Entry(tools, width=6, textvariable=self.memory_count).pack(
            side="left", padx=(4, 6)
        )
        ttk.Button(tools, text="Examine", command=self._examine).pack(side="left")

        ttk.Separator(tools, orient="vertical").pack(
            side="left", fill="y", padx=10
        )
        ttk.Label(tools, text="Expression").pack(side="left")
        self.expression = tk.StringVar(value="$t0")
        ttk.Entry(tools, width=24, textvariable=self.expression).pack(
            side="left", padx=(4, 6)
        )
        ttk.Button(tools, text="Evaluate", command=self._evaluate).pack(side="left")
        ttk.Button(tools, text="Watch", command=self._watch).pack(side="left", padx=4)
        ttk.Label(tools, text="ID").pack(side="left", padx=(6, 0))
        self.watchpoint_no = tk.StringVar(value="0")
        ttk.Spinbox(
            tools, from_=0, to=31, width=5, textvariable=self.watchpoint_no
        ).pack(side="left", padx=(4, 4))
        ttk.Button(tools, text="Delete", command=self._remove_watchpoint).pack(
            side="left"
        )

    def _build_output(self):
        frame = ttk.Frame(self.root, padding=(8, 0, 8, 8))
        frame.grid(row=2, column=0, sticky="nsew")
        frame.columnconfigure(0, weight=1)
        frame.rowconfigure(0, weight=1)

        self.output_text = tk.Text(
            frame, wrap="word", state="disabled", font=("Consolas", 10)
        )
        self.output_text.grid(row=0, column=0, sticky="nsew")
        scrollbar = ttk.Scrollbar(
            frame, orient="vertical", command=self.output_text.yview
        )
        scrollbar.grid(row=0, column=1, sticky="ns")
        self.output_text.configure(yscrollcommand=scrollbar.set)

    def _build_command_bar(self):
        frame = ttk.Frame(self.root, padding=(8, 0, 8, 8))
        frame.grid(row=3, column=0, sticky="ew")
        frame.columnconfigure(1, weight=1)

        ttk.Label(frame, text="Command").grid(row=0, column=0, padx=(0, 6))
        self.command = tk.StringVar()
        entry = ttk.Entry(frame, textvariable=self.command)
        entry.grid(row=0, column=1, sticky="ew")
        entry.bind("<Return>", lambda _event: self._send_command())
        ttk.Button(frame, text="Send", command=self._send_command).grid(
            row=0, column=2, padx=(6, 0)
        )

    def _start_temu(self):
        temu_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        binary = os.path.join(temu_dir, "build", "temu")
        if not os.path.exists(binary):
            messagebox.showerror("TEMU", "Cannot find build/temu. Run make first.")
            self.root.destroy()
            return

        self.process = subprocess.Popen(
            [binary, self.executable],
            cwd=temu_dir,
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            bufsize=0,
        )
        threading.Thread(target=self._read_temu_output, daemon=True).start()

    def _read_temu_output(self):
        while self.process is not None:
            chunk = os.read(self.process.stdout.fileno(), 4096)
            if not chunk:
                self.output.put("\n[TEMU exited]\n")
                break
            text = chunk.decode("utf-8", errors="replace")
            self.output.put(ANSI_ESCAPE.sub("", text))

    def _drain_output(self):
        while True:
            try:
                text = self.output.get_nowait()
            except queue.Empty:
                break
            self.output_text.configure(state="normal")
            self.output_text.insert("end", text)
            self.output_text.see("end")
            self.output_text.configure(state="disabled")
        self.root.after(50, self._drain_output)

    def _send(self, command):
        if self.process is None or self.process.poll() is not None:
            self.output.put("\n[TEMU is not running]\n")
            return
        try:
            self.process.stdin.write((command + "\n").encode())
            self.process.stdin.flush()
        except (OSError, ValueError):
            self.output.put("\n[TEMU connection closed]\n")

    def _step(self):
        self._send(f"si {self.step_count.get().strip()}")

    def _examine(self):
        count = self.memory_count.get().strip()
        address = self.memory_address.get().strip()
        self._send(f"x {count} {address}")

    def _evaluate(self):
        self._send(f"p {self.expression.get().strip()}")

    def _watch(self):
        self._send(f"w {self.expression.get().strip()}")

    def _remove_watchpoint(self):
        self._send(f"d{self.watchpoint_no.get().strip()}")

    def _send_command(self):
        command = self.command.get().strip()
        if command:
            self._send(command)
            self.command.set("")

    def _close(self):
        if self.process is not None and self.process.poll() is None:
            try:
                self.process.stdin.write(b"q\n")
                self.process.stdin.flush()
                self.process.wait(timeout=0.5)
            except (OSError, ValueError, subprocess.TimeoutExpired):
                self.process.terminate()
        self.root.destroy()


def main():
    executable = sys.argv[1] if len(sys.argv) > 1 else "logic"
    root = tk.Tk()
    TemuGUI(root, executable)
    root.mainloop()


if __name__ == "__main__":
    main()
