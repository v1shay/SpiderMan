"""Build the Citywide web export using only Python's standard library."""
import gzip
import hashlib
import json
from pathlib import Path
import re
import shutil
import struct
import zipfile
from download import restore

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'dist'
ASSETS = ROOT / 'assets'
STEP = 3 * 1024 * 1024


def digest(payload):
    return hashlib.sha256(payload).hexdigest()


def sources(folder):
    return {p.relative_to(folder).as_posix(): p for p in folder.rglob('*')
            if p.is_file() and p.name != '.DS_Store'}


def pack(phone):
    """Write relative-offset, unencrypted Godot v4 PCK. Mobile overrides shared resources."""
    engine = ROOT / 'engine'
    files = sources(engine / 'resources')
    if phone:
        files.update(sources(engine / 'mobile'))
    scripts = sources(ROOT / 'game')
    if files.keys() & scripts.keys():
        raise ValueError('Resource and source path collision')
    files.update(scripts)
    result = bytearray((engine / 'header').read_bytes())
    base = len(result)
    if result[:8] != b'GDPC\x04\0\0\0' or struct.unpack_from('<Q', result, 24)[0] != base:
        raise ValueError('Invalid PCK header')
    directory = bytearray(struct.pack('<I', len(files)))
    for name, path in sorted(files.items()):
        content = path.read_bytes()
        result.extend(bytes(-len(result) % 16))
        key = name.encode()
        key += bytes(-len(key) % 4)
        directory.extend(struct.pack('<I', len(key)) + key)
        directory.extend(struct.pack('<QQ16sI', len(result)-base, len(content),
                                     hashlib.md5(content, usedforsecurity=False).digest(), 0))
        result.extend(content)
    struct.pack_into('<Q', result, 32, len(result))
    return result + directory


def publish(payload, ext):
    name = 'boot33-' + digest(payload)[:20] + ext
    (OUT / name).write_bytes(payload)
    return name


def workers():
    aliases = {}
    for source in ['heights.mjs', 'window.mjs', 'paving.mjs', 'decode.js', 'bridge.js']:
        text = (ROOT / 'web' / source).read_text()
        for name, immutable in aliases.items():
            text = text.replace(name, immutable)
        aliases[source] = publish(text.encode(), Path(source).suffix)
    return aliases


def unpack():
    manifest = json.loads((ASSETS / 'manifest.json').read_text())
    restore(ASSETS, manifest)
    if set(manifest) != {p.name for p in ASSETS.glob('*.zip')}:
        raise ValueError('Archive set differs from manifest')
    for name, expected in manifest.items():
        part = ASSETS / name
        with part.open('rb') as f:
            if not zipfile.is_zipfile(part):
                raise ValueError(f'{name} is missing binary content. Remove the damaged local ZIP and rebuild')
            f.seek(0)
            h = hashlib.sha256()
            for chunk in iter(lambda: f.read(1024*1024), b''):
                h.update(chunk)
        if h.hexdigest() != expected:
            raise ValueError('Archive checksum mismatch ' + name)
        with zipfile.ZipFile(part) as z:
            for member in z.infolist():
                relative = Path(member.filename)
                if relative.is_absolute() or '..' in relative.parts or member.is_dir():
                    raise ValueError(member.filename)
                path = OUT / relative
                path.parent.mkdir(exist_ok=True, parents=True)
                with z.open(member) as src, path.open('xb') as dst:
                    shutil.copyfileobj(src, dst)
        print(name, flush=True)


def build():
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir()
    unpack()
    html = (ROOT / 'web/index.html').read_text().replace('src="bridge.js"', 'src="'+workers()['bridge.js']+'"')
    for phone in (False, True):
        raw = pack(phone)
        key = 'const mobileBytes = ' if phone else '"index.pck":'
        html, count = re.subn(re.escape(key) + r'\d+', key + str(len(raw)), html)
        if count != 1:
            raise ValueError('Missing size marker ' + key)
        parts = []
        for i, pos in enumerate(range(0, len(raw), STEP)):
            block = raw[pos:pos+STEP]
            compressed = gzip.compress(block, compresslevel=5, mtime=0)
            if phone:
                (OUT / f'index.phone.pck.{i}.bin').write_bytes(compressed)
            else:
                parts.append(publish(compressed, '.bin'))
                (OUT / f'index.pck.{i}.part').write_bytes(block)
        if not phone:
            html = html.replace('/*BOOT_PARTS*/[]', json.dumps(parts))
    for key, base in [('engine-compressed.bin', 'index.wasm'), ('street-compressed.bin','street34-index.pck')]:
        html = html.replace(key, publish(gzip.compress((OUT / base).read_bytes(), compresslevel=5, mtime=0), '.bin'))
    shutil.copyfile(OUT / 'street34-index.pck', OUT / 'street34-index.phone.pck')
    (OUT / 'index.html').write_text(html)


if __name__ == '__main__':
    build()
