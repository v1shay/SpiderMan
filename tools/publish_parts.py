"""Prepare content-addressed files locally. This command never pushes changes."""
import hashlib
import json
from pathlib import Path
import sys

if len(sys.argv) != 2:
    raise SystemExit('Usage: python3 tools/publish_parts.py /path/to/spiderCDN')
folder = Path(sys.argv[1]).resolve()
if not (folder/'.git').exists():
    raise SystemExit('Expected a Git checkout for the asset branch')
assets = Path(__file__).resolve().parents[1]/'assets'
catalog = {}
for name, digest in json.loads((assets/'manifest.json').read_bytes()).items():
    parts = []
    archive = hashlib.sha256()
    with (assets/name).open('rb') as f:
        while data := f.read(46_000_000):
            archive.update(data)
            key = hashlib.sha256(data).hexdigest()+'.bin'
            target = folder/key
            if not target.exists():
                target.write_bytes(data)
            elif target.read_bytes() != data:
                raise ValueError(key)
            parts.append(key)
    if archive.hexdigest() != digest:
        raise ValueError(name)
    catalog[name] = parts
(folder/'parts.json').write_text(json.dumps(catalog,indent=2))
