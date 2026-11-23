#!/usr/bin/env python3
"""Measure the dock script cost: 100 powered docks, with full cars parked ("parked") or empty ("idle").

Usage: tests/bench.py [--ref <git revision>] [--ticks N] [--runs N]
--ref also benchmarks that revision from a temporary worktree, for a before/after comparison.
"""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
BINARY = Path(os.environ.get('FACTORIO_BIN', Path.home() / '.steam/steam/steamapps/common/Factorio/bin/x64/factorio'))
SCENARIOS = ('idle', 'parked')


def measure(source: Path, scenario: str, ticks: int, runs: int) -> list[float]:
    engine = (ROOT/'tests/bench_engine.lua').read_text()
    with tempfile.TemporaryDirectory(prefix='vld-bench-') as directory:
        work = Path(directory)
        mods, write = work/'mods', work/'write'
        mods.mkdir()
        write.mkdir()
        subprocess.run([str(source/'build.sh'), 'package'], check=True, stdout=subprocess.PIPE, cwd=source)
        info = json.loads((source/'info.json').read_text())
        with zipfile.ZipFile(source/'dist'/f"{info['name']}_{info['version']}.zip") as package:
            package.extractall(mods)
        with (mods/f"{info['name']}_{info['version']}"/'control.lua').open('a') as control:
            control.write(f'\nVLD_BENCH_SCENARIO = {scenario!r}\n' + engine)
        (mods/'mod-list.json').write_text(json.dumps({'mods': [{'name': n, 'enabled': True}
            for n in ['base', info['name']]]}))
        config = work/'config.ini'
        config.write_text(f'[path]\nread-data={BINARY.parents[2] / "data"}\nwrite-data={write}\n[other]\ncheck-updates=false\n')
        base = [str(BINARY), '--config', str(config), '--mod-directory', str(mods)]
        save = work/'bench.zip'
        output = ''
        for args in [['--create', str(save)],
                     ['--benchmark', str(save), '--benchmark-ticks', str(ticks), '--benchmark-runs', str(runs)]]:
            run = subprocess.run(base + args, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            output += run.stdout
            if run.returncode:
                print(run.stdout[-5000:])
                raise SystemExit(run.returncode)
        if f'VLD BENCH READY {scenario}' not in output:
            print(output[-5000:])
            raise SystemExit('Benchmark setup did not complete')
        return [float(value) for value in re.findall(r'avg: ([\d.]+) ms', output)]


def report(label: str, source: Path, ticks: int, runs: int) -> None:
    for scenario in SCENARIOS:
        averages = measure(source, scenario, ticks, runs)
        print(f'{label:>12} {scenario:>6} : {min(averages):8.3f} ms/tick (meilleur de {len(averages)})', flush=True)


parser = argparse.ArgumentParser()
parser.add_argument('--ref', help='git revision to compare against')
parser.add_argument('--ticks', type=int, default=1200)
parser.add_argument('--runs', type=int, default=3)
arguments = parser.parse_args()
report('actuel', ROOT, arguments.ticks, arguments.runs)
if arguments.ref:
    with tempfile.TemporaryDirectory(prefix='vld-bench-ref-') as directory:
        worktree = Path(directory)/'ref'
        subprocess.run(['git', '-C', str(ROOT), 'worktree', 'add', '--detach', str(worktree), arguments.ref],
                       check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        try:
            report(arguments.ref, worktree, arguments.ticks, arguments.runs)
        finally:
            subprocess.run(['git', '-C', str(ROOT), 'worktree', 'remove', '--force', str(worktree)], check=True)
