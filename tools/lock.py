"""Run only after an intentional asset update."""
from build import ASSETS, digest, json
manifest = {p.name:digest(p.read_bytes()) for p in sorted(ASSETS.glob('*.zip'))}
(ASSETS/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
