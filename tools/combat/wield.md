# Wield source and timing audit

The four animations in `game/combat/wield.res` come from the project's local
[animations-v2 archive](https://github.com/v1shay/spiderCDN/releases/tag/animations-v2).
[The manifest](wield.json) records the [Motion Studio](https://smv2-motion-studio.v1shay.chatgpt.site/?suit=homecoming#N6167)
IDs, families, archive paths, SHA-256 digests and source markers. The source
library is `Libraries/Authoring/venom_moves.res`. Its supplied neutral
`Skeleton:` tracks already use the convention expected by
`VenomMotion.retarget_span`. No raw character bind is required for these
tracks. The archive alone does not establish public redistribution rights.

Each pair plays the complete source on the right and then its left-hand
reflection. All four Wield sources can start on the ground or in the air.
The shared rotation also includes GS01 at indices 6–7, P20 at 10–11 and
the two-handed G18 heave outside the one-handed index pairs.
All four use measured forward
wrist travel for the handoff. Their original clips have no projectile event.
Catch and release times in the manifest are source seconds. The table gives
seconds after F at the chosen playback rate.

| Indices | Studio | Source | Catch | Release | End |
| --- | --- | --- | ---: | ---: | ---: |
| 0–1 | N6167 | WieldSwing | 0.158 | 0.213 | 1.111 |
| 2–3 | N6168 | WieldSwing2 | 0.200 | 0.263 | 1.167 |
| 4–5 | N6166 | WieldStomp | 0.156 | 0.248 | 1.147 |
| 8–9 | N6157 | WieldFlySwing | 0.125 | 0.211 | 0.875 |

The review of build `a125431` retired F01 and F02, both grips of N6170.
The remaining variants correspond to F03 through F10 in that video.

The checks cover wrist clearance from the torso and head, forward travel
at release, foot height after the entry blend, and playback through the
last frame. Contact with the full prop mesh and planted foot drift need
an in-game check.

## Reproduce

Use Godot 4.7 from the repository root. Set `ANIMATIONS` to the extracted
`Animations` folder. Only the four source paths in the manifest are needed.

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
