"""Restore the versioned SpiderMan assets using ordinary public GitHub files."""
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import re
import time
import urllib.request

BASE = 'https://raw.githubusercontent.com/v1shay/spiderCDN/25c96c7b6552fe2f5b11133bf8a29fd285c6af56/'


def fetch(name, out):
    if not re.fullmatch(r'[a-f0-9]{64}\.bin', name):
        raise ValueError(name)
    start = out.tell()
    for attempt in range(4):
        try:
            h = hashlib.sha256()
            with urllib.request.urlopen(BASE + name, timeout=90) as response:
                while block := response.read(1024*1024):
                    h.update(block)
                    out.write(block)
            if h.hexdigest() != name[:-4]:
                raise ValueError('Incomplete download ' + name)
            return
        except (OSError, ValueError):
            out.seek(start)
            out.truncate()
            if attempt == 3:
                raise
            time.sleep(2**attempt)


def restore(folder, manifest):
    catalog = json.loads((folder / 'parts.json').read_text())
    def ensure(name):
        if not re.fullmatch(r'[a-z]+-\d+\.zip', name):
            raise ValueError(name)
        target = folder / name
        if target.exists():
            return
        temp = target.with_suffix('.partial')
        try:
            with temp.open('wb') as f:
                for piece in catalog[name]:
                    fetch(piece, f)
            if hashlib.sha256(temp.read_bytes()).hexdigest() != manifest[name]:
                raise ValueError('Archive digest mismatch ' + name)
            temp.replace(target)
            print('Restored', name, flush=True)
        finally:
            temp.unlink(missing_ok=True)
    with ThreadPoolExecutor(max_workers=5) as pool:
        list(pool.map(ensure,manifest))
