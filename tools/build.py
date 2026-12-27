"""Build the Citywide web export using only Python's standard library."""
import gzip
import hashlib
import json
from pathlib import Path
import re
import shutil
import struct
import subprocess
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
    # Street._ready returns before constructing the legacy CityStream on
    # web. Citywide streams its own collisions, skyline and ledges. Keep
    # the old source assets available for native scenes outside this export.
    for path in list(files):
        if (path.startswith('web-collision/') or
                path in {'grind_city.res', 'grind_district.res', 'semantic/ledges.json',
                         'assets/city_stream/textures/distance_facades.res'} or
                (path.startswith('assets/city_stream/meshes/') and path.endswith('_distance.res'))):
            del files[path]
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
    # Replace individual suit packs without republishing the city archives.
    wardrobe = ROOT / 'engine' / 'wardrobe'
    replacements = {Path('packs-a026391') / p.name: p for p in wardrobe.glob('*character-*.pck')}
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
                override = replacements.pop(relative, None)
                with (override.open('rb') if override else z.open(member)) as src, path.open('xb') as dst:
                    shutil.copyfileobj(src, dst)
        print(name, flush=True)
    if replacements:
        raise ValueError(f'Unknown wardrobe slots {list(replacements)}')


def recycle_gl_slots(source):
    """Bound Emscripten's sparse name tables to live objects plus a retirement ring."""
    # Keep the original global counter for new names and for program validation.
    # Only these resource types have synchronous, explicit teardown in this build.
    # Never reuse a program, shader, context, reserved zero or cross-type name.
    new_id = b'getNewId:table=>{'
    helpers = b"""
    retireSlot:(table,id)=>{
        if(!id || !table[id])return;
        table[id]=null;
        // Leave the most recent 256 deletions out of circulation. This also
        // avoids recycling a name during the same small delete/generate batch.
        if(!table.retired){
            table.retired=new Uint32Array(256);
            table.cursor=0;
            table.available=[];
        }
        const old=table.retired[table.cursor];
        table.retired[table.cursor]=id;
        table.cursor=(table.cursor+1)&255;
        if(old)table.available.push(old);
    },
    getNewId:table=>{
        if(table.available && table.available.length)return table.available.pop();
    """
    if source.count(new_id) != 1:
        raise ValueError('Review GL name allocation')
    source = source.replace(new_id, helpers)
    for table in (b'buffers', b'textures', b'vaos', b'syncs', b'framebuffers', b'renderbuffers', b'queries'):
        marker = b'GL.' + table + b'[id]=null'
        if source.count(marker) != 1:
            raise ValueError('Review GL retirement for ' + table.decode())
        source = source.replace(marker, b'GL.retireSlot(GL.' + table + b',id)')
    return source


def desktop_loader(html):
    """Let Chrome present the opaque main-thread canvas on the frame boundary."""
    name = 'boot33-52128bcd2c2debb354e8.js'
    source = (OUT / name).read_bytes()
    # The pinned Emscripten glue emulates explicit swap with an extra full-size
    # framebuffer and blit. Keep emulation for workers, AA and preserved surfaces.
    marker = b'if(contextAttributes.explicitSwapControl&&!contextAttributes.renderViaOffscreenBackBuffer)'
    if source.count(marker) != 1 or digest(source)[:20] != name[7:27]:
        raise ValueError('Review desktop context creation for this engine revision')
    direct = (b'(typeof document!=="undefined"&&canvas===document.getElementById("canvas")'
              b'&&!contextAttributes.alpha&&!contextAttributes.antialias&&!contextAttributes.preserveDrawingBuffer'
              b'&&!contextAttributes.renderViaOffscreenBackBuffer'
              b'&&new URLSearchParams(location.search).get("swap")!=="copy")')
    condition = marker[:-1] + b'&&!' + direct + b')'
    source = recycle_gl_slots(source.replace(marker, condition))
    return html.replace(name, publish(source, '.js'))


def split_print_pack(html):
    """Split the sole style-specific texture out of the pinned contacts archive."""
    name = 'boot33-3cb1d8020663f12fa2fe.pck'
    original = (OUT/name).read_bytes()
    if not digest(original).startswith(name[7:27]):
        raise ValueError('Contacts archive changed')
    base, pos = struct.unpack_from('<QQ', original, 24)
    count, = struct.unpack_from('<I', original, pos)
    pos += 4
    packs = [bytearray(original[:base]), bytearray(original[:base])]
    entries = [[], []]
    for _ in range(count):
        length, = struct.unpack_from('<I', original, pos)
        offset = pos+4+length
        path = original[pos+4:offset].rstrip(b'\0')
        relative, size, checksum, flags = struct.unpack_from('<QQ16sI', original, offset)
        payload = original[base+relative:base+relative+size]
        if flags or hashlib.md5(payload, usedforsecurity=False).digest() != checksum:
            raise ValueError(path)
        target = int(path == b'midtown/news.bin')
        pack_bytes = packs[target]
        pack_bytes.extend(bytes(-len(pack_bytes) % 16))
        entries[target].append(original[pos:offset]+struct.pack('<Q',len(pack_bytes)-base)+original[offset+8:offset+36])
        pack_bytes.extend(payload)
        pos = offset+36
    if len(entries[1]) != 1:
        raise ValueError('Missing print texture')
    specs = json.loads(re.search(r'const packs39=(.+);', html)[1])
    specs.pop(name)
    names = []
    for content, directory in zip(packs, entries):
        struct.pack_into('<Q', content, 32, len(content))
        content.extend(struct.pack('<I', len(directory))+b''.join(directory))
        part = publish(content, '.pck')
        specs[part] = [len(content), digest(content)]
        names.append(part)
    html = re.sub(r'const packs39=.+;', 'const packs39='+json.dumps(specs)+';', html)
    return html.replace(name, names[0]).replace('/*PAPER_PACK*/null', json.dumps(names[1]))


def build():
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir()
    unpack()
    # Optional preview-server transport. Static hosts retain the hashed
    # gzip stream. Verify decoded bytes before advertising the smaller file.
    brotli = shutil.which('brotli')
    if brotli:
        wasm = OUT / 'index.wasm'
        encoded = OUT / 'index.wasm.br'
        subprocess.run([brotli, '-q', '9', '-f', '-o', encoded, wasm], check=True)
        if subprocess.check_output([brotli, '-dc', encoded]) != wasm.read_bytes():
            raise ValueError('Brotli engine mismatch')
    html = (ROOT / 'web/index.html').read_text().replace('src="bridge.js"', 'src="'+workers()['bridge.js']+'"')
    html = split_print_pack(desktop_loader(html))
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
    # The live locker sees the same street scene as the first swing. Give
    # every early city archive the same immutable, lossless transport as WASM.
    specs = json.loads(re.search(r'const packs39=(.+);', html)[1])
    compressed = {key: publish(gzip.compress((OUT / key).read_bytes(), compresslevel=5, mtime=0), '.bin')
                  for key in specs if key.startswith('boot33-')}
    html = html.replace('/*COMPRESSED_PACKS*/{}', json.dumps(compressed))
    shutil.copyfile(OUT / 'street34-index.pck', OUT / 'street34-index.phone.pck')
    (OUT / 'index.html').write_text(html)


if __name__ == '__main__':
    build()
