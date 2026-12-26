"""Trace only the city payloads owned by the selected worker, including collision and paint."""
import gzip
import json
from pathlib import Path
import re
import sys
import tempfile
import zipfile
from build import ASSETS, ROOT


def dependencies(data):
    worker = (ROOT/'web/window.mjs').read_text()
    bridge = (ROOT/'web/bridge.js').read_text()
    keys = set(re.findall(r'(?<!paint41-)\b[a-f0-9]{24}\b', worker + bridge))
    required = {key+'.bin' for key in keys}
    index, boulevard = re.findall(r"this\.get\('([0-9a-f]{24}\.bin)'", worker)
    sectors = set(json.loads((data/index).read_bytes()).values())

    def rows(name):
        return json.loads(gzip.decompress((data/name).read_bytes()))

    for key in sectors:
        name = key+'.idx'
        required.add(name)
        required.update(row[5]+'.bin' for row in rows(name))
    required.update(row[5]+'.bin' for row in rows(boulevard).values())
    if not sectors or not all(re.fullmatch(r'[0-9a-f]{24}\.(bin|idx)', p) for p in required):
        raise ValueError('Invalid Citywide catalog')
    return required, len(sectors)


def bundle(data):
    required, count = dependencies(data)
    print(f'{len(required)} dependencies across {count} region indexes')
    with tempfile.TemporaryDirectory(dir=ASSETS) as tmp:
        out = None
        number = 0
        try:
            for name in sorted(required):
                source = data/name
                size = source.stat().st_size
                if not size or size > 127_000_000:
                    raise ValueError(source)
                if out is None or out.fp.tell()+size > 128_000_000:
                    if out:
                        out.close()
                    number += 1
                    out = zipfile.ZipFile(Path(tmp)/f'city-{number:02d}.zip', 'w')
                out.writestr(zipfile.ZipInfo('data/'+name),source.read_bytes())
        finally:
            if out:
                out.close()
        old = set(ASSETS.glob('city-*.zip'))
        for source in Path(tmp).glob('city-*.zip'):
            dest = ASSETS/source.name
            source.replace(dest)
            old.discard(dest)
        for file in old:
            file.unlink()
    print('Review changed archives, then run python3 tools/lock.py')


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit('Usage: python3 tools/city.py path/to/data')
    bundle(Path(sys.argv[1]))
