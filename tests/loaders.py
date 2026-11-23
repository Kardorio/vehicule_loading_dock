#!/usr/bin/env python3
"""Check that AAI Loaders feed and drain the dock stock in all four orientations."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
BINARY = Path(os.environ.get('FACTORIO_BIN', Path.home() / '.steam/steam/steamapps/common/Factorio/bin/x64/factorio'))
SOURCE = Path(os.environ.get('LOADER_MODS_DIR', Path.home() / '.factorio/mods'))
archives = sorted(SOURCE.glob('aai-loaders_*.zip'))
assert archives, 'Install AAI Loaders before running this scenario'
with tempfile.TemporaryDirectory(prefix='vld-loaders-') as directory:
    work = Path(directory)
    mods, write = work/'mods', work/'write'
    mods.mkdir()
    write.mkdir()
    shutil.copy(archives[-1], mods)
    subprocess.run([str(ROOT/'build.sh'), 'package'], check=True, stdout=subprocess.PIPE)
    info = json.loads((ROOT/'info.json').read_text())
    with zipfile.ZipFile(ROOT/'dist'/f"{info['name']}_{info['version']}.zip") as package:
        package.extractall(mods)
    with (mods/f"{info['name']}_{info['version']}"/'control.lua').open('a') as control:
        control.write('\n' + (ROOT/'tests/loaders_engine.lua').read_text())
    (mods/'mod-list.json').write_text(json.dumps({'mods': [{'name': n, 'enabled': True}
        for n in ['base', 'aai-loaders', info['name']]]}))
    config = work/'config.ini'
    config.write_text(f'[path]\nread-data={BINARY.parents[2] / "data"}\nwrite-data={write}\n[other]\ncheck-updates=false\n')
    base = [str(BINARY), '--config', str(config), '--mod-directory', str(mods)]
    save = work/'test.zip'
    output = ''
    for args in [['--create', str(save)], ['--benchmark', str(save), '--benchmark-ticks', '720', '--benchmark-runs', '1']]:
        run = subprocess.run(base + args, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=300)
        output += run.stdout
        if run.returncode:
            print(run.stdout[-7000:])
            raise SystemExit(run.returncode)
    print('\n'.join(line for line in output.splitlines() if 'VLD LOADERS' in line))
    marker = write/'script-output/vld-loaders-result.txt'
    assert marker.exists() and marker.read_text() == 'VLD LOADERS OK\n', 'Loader scenario did not finish'
    print('Factorio : AAI Loaders en entrée et en sortie sur les quatre orientations OK')
