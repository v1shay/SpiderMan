"""Fail a build on missing stream dependencies, truncated packs or stale loader references."""
import gzip
import json
import re
from city import dependencies
from build import ROOT, OUT, STEP, pack, digest


def require(test, message):
    if not test:
        raise ValueError(message)


def contents(name):
    return (OUT/name).read_bytes()


def check():
    html = (OUT/'index.html').read_text()
    launched = re.findall(r'boot33-[a-f0-9]{20}\.[a-z]+',html)
    for name in launched:
        require(digest(contents(name))[:20] == name[7:27], name)
    parts = json.loads(re.search(r'const parts33=(.+);',html)[1])
    for phone in (False, True):
        expected = pack(phone)
        size = int(re.search(r'const mobileBytes = (\d+)' if phone else r'"index.pck":(\d+)',html)[1])
        require(len(expected)==size, 'PCK length')
        for i,pos in enumerate(range(0,size,STEP)):
            name = f'index.phone.pck.{i}.bin' if phone else parts[i]
            require(gzip.decompress(contents(name))==expected[pos:pos+STEP],name)
            if not phone:
                require(contents(f'index.pck.{i}.part')==expected[pos:pos+STEP],name)
        manifest = ROOT/'engine'/('mobile' if phone else 'resources')/'web-packs.json'
        for path in json.loads(manifest.read_bytes()).values():
            if isinstance(path,str):
                require((OUT/path).is_file(),path)
    specs=json.loads(re.search(r'const packs39=(.+);',html)[1])
    for name,(length,sha) in specs.items():
        data=contents(name)
        require(len(data)==length and digest(data)==sha,name)
    for name in ['index.wasm','index.mobile.wasm']:
        require(contents(name)[:4]==b'\0asm',name)
    for film in ('snow','storm','rail','fall'):
        for variant in ('light','full'):
            name=f'intro-a026391/{film}-{variant}.mp4'
            require((OUT/name).stat().st_size>0,name)
    for script in OUT.glob('boot33-*js'):
        for name in re.findall(r'boot33-[a-f0-9]{20}\.m?js',script.read_text()):
            require(digest(contents(name))[:20]==name[7:27], name)
    bridge=(ROOT/'web/bridge.js').read_text()
    data_dir=OUT/'data'
    actual={p.name for p in data_dir.iterdir()}
    required,sectors=dependencies(data_dir)
    for key in re.findall(r'paint41-[a-f0-9]{24}',bridge):
        require((OUT/(key+'.bin')).is_file(),key)
    require(actual==required, f'Map references differ. Sample {sorted(actual ^ required)[:5]}')
    print(f'Checked both boot packs, {sectors} region indexes and {len(actual)} map files in total.')


if __name__ == '__main__':
    check()
