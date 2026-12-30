# Wield source and timing audit

The five animations in `game/combat/wield.res` come from the project's local
[animations-v2 archive](https://github.com/v1shay/spiderCDN/releases/tag/animations-v2).
[The manifest](wield.json) records the [Motion Studio](https://smv2-motion-studio.v1shay.chatgpt.site/?suit=homecoming#N6170)
IDs, families, archive paths, SHA-256 digests and source markers. The source
library is `Libraries/Authoring/venom_moves.res`. Its supplied neutral
`Skeleton:` tracks already use the convention expected by
`VenomMotion.retarget_span`. No raw character bind is required for these
tracks. The archive alone does not establish public redistribution rights.

Each pair plays the complete source on the right and then its left-hand
reflection. The first eight indices are grounded. The last two are airborne.
Only N6170 is catalogued as a Toss. The other four use measured forward
wrist travel for the handoff. Their original clips have no projectile event.
Catch and release times in the manifest are source seconds. The table gives
seconds after F at the chosen playback rate.

| Indices | Studio | Source | Catch | Release | End |
| --- | --- | --- | ---: | ---: | ---: |
| 0–1 | N6170 | WieldThrow | 0.086 | 0.429 | 0.869 |
| 2–3 | N6167 | WieldSwing | 0.158 | 0.213 | 1.111 |
| 4–5 | N6168 | WieldSwing2 | 0.200 | 0.263 | 1.167 |
| 6–7 | N6166 | WieldStomp | 0.156 | 0.248 | 1.147 |
| 8–9 | N6157 | WieldFlySwing | 0.125 | 0.211 | 0.875 |

The 19 WieldThrow records include multiple exports of shared movement.
The normalized spine rotations and forward travel of the raw F0069 and
F0350 exports closely match across rigs. N2833 and N6170 share the
1.216 s throw, including the forward snap near 0.60 s. The original
N2833 right hand marker separates at that point. N6170 supplies the fitted
version with horizontal travel removed. F0717 and F1459 have distinct
motion but no matching bind skeleton in the supplied archive. The GLB
names in its character paths are directories containing Godot clips.
N6159 was excluded because its landing passed below the floor.

N6170 uses the same floor correction approach as the extra strike bank.
Both grips were sampled at 240 Hz on the Striker fixture and Peter. The
maximum toe or foot penetration near each fitted sample was divided by
0.94 m and rounded up to the next millimetre in normalized units. The
baker interpolates these offsets onto existing hip height keys. Joint
rotations, horizontal motion and the entire recovery remain intact.
The checks cover wrist clearance from the torso and head, forward travel
at release, foot height after the entry blend, and playback through the
last frame. Contact with the full prop mesh and planted foot drift need
an in-game check.

## Reproduce

Use Godot 4.7 from the repository root. Set `ANIMATIONS` to the extracted
`Animations` folder. Only the five source paths in the manifest are needed.

```sh
godot --headless --path game --script "$PWD/tools/combat/bake_wield.gd" -- "$ANIMATIONS"
for fps in 60 120; do
  godot --headless --fixed-fps "$fps" --path game --script "$PWD/tools/wield_test.gd" || exit 1
done
```

The standalone source test runs Striker at both physics rates. With the
game scripts and exported engine resources mounted at the same virtual
root and the adjacent tools folder available, it also loads Peter through
the game's own suit selection code.
