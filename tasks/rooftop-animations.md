# Rooftop animation inventory

Source files come from the [spiderCDN animations-v2 release](https://github.com/v1shay/spiderCDN/releases/tag/animations-v2). Paths start inside the extracted `Animations/` directory. Row numbers refer to [Catalog.csv](https://github.com/v1shay/spiderCDN/releases/download/animations-v2/Catalog.csv), counting the header as row 1.

## Eight playable dodges

Double-tap the same key within 250 ms. Each direction alternates between its two rows, starting with the first. All eight played in the Chrome rooftop test. Travel is the intended distance on clear ground, before any movement from the first tap.

| Keys | Move | Row | Source file | Frames at 30 Hz | Duration | Travel |
|---|---|---:|---|---:|---:|---:|
| W W | Dive roll | 6087 | `Mixamo/FBX/action_adventure_pack/falling_to_roll_bc002eda.fbx` | 1–44 | 0.61 s | 3.2 m |
| W W | Twist flip | 6312 | `Mixamo/FBX/individual_clips/front_twist_flip_191f8a08.fbx` | 10–60 | 0.73 s | 3.6 m |
| A A | Cartwheel | 6163 | `Mixamo/FBX/capoeira_pack/au_2b59978e.fbx` | 20–75 | 0.68 s | 3.0 m |
| A A | Low spin | 6174 | `Mixamo/FBX/capoeira_pack/esquiva_2_011e1efb.fbx` | 12–64 | 0.61 s | 2.5 m |
| S S | Backflip | 6278 | `Mixamo/FBX/free_test_pack/back_flip_to_uppercut_2a090d1b.fbx` | 33–76 | 0.65 s | 2.7 m |
| S S | Back roll | 6173 | `Mixamo/FBX/capoeira_pack/esquiva_1_976be4bc.fbx` | 54–110 | 0.71 s | 2.4 m |
| D D | Side spring | 6186 | `Mixamo/FBX/capoeira_pack/macaco_side_1f323ae3.fbx` | 32–83 | 0.67 s | 3.0 m |
| D D | Duck under | 6176 | `Mixamo/FBX/capoeira_pack/esquiva_4_dae385ae.fbx` | 17–62 | 0.54 s | 2.5 m |

The [bake script](../tools/combat/bake_dodges.gd) reads eight different source FBXs. Low spin and Side spring are reflected to face the requested direction. Each counts once. The [controller](../game/combat/dodge.gd) handles horizontal movement separately so the mesh stays with the collision body.

## Attack inventory

At the Motion Studio expansion, 84 melee moves use 75 distinct takes, including 17 multi-contact moves. The original 62 moves use 53 takes. Mirrors, retimings and cuts of one take share its source ID. See [moves.gd](../game/combat/moves.gd) for the playable groups and [the manifest](../tools/combat/extra_takes.json) for the new source rigs, take names, durations, file hashes and tier assignments.

The selector exhausts a tier's sources before recycling. Close, mid and far share progress. Contexts with three tiers share the last one for heavy and full. If switching contexts leaves only the immediately preceding motion unused, the selector borrows the oldest alternative once and keeps the unused one pending. A session remembers eight recent sources and the last 1,800 four-move windows. Confirmed links receive priority among otherwise comparable choices. Different cuts of the same take rotate separately.

### Additional Motion Studio attacks

[Studio N IDs](https://smv2-motion-studio.v1shay.chatgpt.site/?suit=homecoming#N3867) and release rows are separate indexes. The table uses inclusive original 30 Hz frames. RH and LH mean right and left hand, RF and LF mean right and left foot. Runtime frame offsets start at the beginning of each baked span.

| Studio | Move | Catalog row | Frames | Contacts | Playback (s) |
|---|---|---:|---:|---|---:|
| N3867 | High snap | 3891 | 0–9 | 5 LF | 0.32 |
| N3876 | Inverted pair | 3900 | 20–50 | 26 RH, 46 LH | 0.84 |
| N3880 | Rolling chop | 3904 | 4–17 | 8 RH, 11 LH | 0.50 |
| N3883 | Turning palm | 3907 | 32–42 | 38 RH | 0.36 |
| N3884 | Falling palm | 3908 | 22–36 | 29 LH | 0.39 |
| N3886 | Floor wheel | 3910 | 112–131 | 117 RF, 120 LF, 122 RF, 125 LF | 0.79 |
| N3926 | Rake and return | 3950 | 5–20 | 10 LH, 18 LH | 0.56 |
| N3927 | Plunge | 3951 | 37–47 | 40 RH | 0.38 |
| N3929 | Spring kick | 3953 | 8–15 | 12 LF | 0.35 |
| N3933 | Vaulting fist | 3957 | 0–11 | 4 LH | 0.41 |
| N3934 | Double palm | 3958 | 6–13 | 8 RH | 0.45 |
| N3939 | Descending cross | 3963 | 11–21 | 13 LH, 15 RH | 0.51 |
| N3945 | Somersault heel | 3969 | 10–17 | 16 RF | 0.295 |
| N3984 | Anvil | 4008 | 25–32 | 26 RH | 0.45 |
| N3988 | Body check | 4012 | 0–11 | 4 RH | 0.33 |
| N3989 | Skimming hook | 4013 | 0–8 | 3 RH | 0.30 |
| N6224 | Dive and kick | 14787 | 0–20 | 3 RH, 14 RF | 0.63 |
| N6241 | Wire drive | 14804 | 3–19 | 10 RH | 0.44 |
| N6244 | Floor press | 14807 | 5–17 | 11 LH | 0.40 |
| N6251 | Wire boots | 14814 | 2–19 | 8 RF | 0.46 |
| N6253 | Reel catch | 14816 | 0–17 | 6 LH | 0.40 |
| N6254 | Swinging fist | 14817 | 0–10 | 6 RH | 0.34 |

### Reproduce the additional bank

Use the [animations-v2 release](https://github.com/v1shay/spiderCDN/releases/tag/animations-v2). The catalog SHA-256 is `730ceb82f3d75393b9aaa52f699dbe12adab8cd623fb0a819bc5ecb296fe0046` and the archive SHA-256 is `6a4bbd5a159b2cc6738f7f2ef83e78c1173db18686155a003f0b3b5afd6c44b7`. Extract the manifest's 22 source paths under an external directory. Set `ANIMATIONS` to that directory and `GODOT` to a Godot 4.7 editor binary. Run from the repository root.

```sh
"$GODOT" --headless --path game --script "$PWD/tools/combat/bake_extra.gd" -- "$ANIMATIONS"
"$GODOT" --headless --fixed-fps 60 --path game --script "$PWD/tools/combat_test.gd"
```

The baker verifies the CDN files and three [project models](../combat-clips/INDEX.md). The release's Homemade rig has a trailing ` (1)` in its name. The project GLB omits it. Character clips need the GLB's skeleton and bind transforms. The six gameplay clips are already normalized. Only the selected windows ship in the compressed bank. The suite checks the cut offsets, playback times, limbs and assignments against the manifest. See [source credits and release caveats](../game/combat/SOURCES.txt).

### Audition notes

The audit compared four limb paths at 61 phases and checked neighboring contact frames. Across 84 playable cuts, including comparisons against reflections, the closest new pair with any other cut was Reel catch and Lead snap at 0.32 m root mean square limb separation. Inverted pair uses the descending left hand at frame 46 because the earlier high pass at 30 missed a staggering opponent.

| Omitted Studio entries | Reason |
|---|---|
| N3866, N3868, N3874–75, N3878, N3882, N3913–15, N3936, N3943, N3974–75, N3981–83, N3985, N3991 | Existing attack sources |
| N3879, N6237 | Same sampled paths as N3878 and N6241 respectively |
| N3870, N3916, N3977, N6236, N6252 | Dash, jump or extension without a clear separate strike |
| N3877, N3881, N3935, N3938, N3987, N3990 | Weak extension or short rig pose without a usable contact window |
| N3928, N3937, N3930 | Similar takeoff or two-foot extension. Kept the clear rising contact of N3929 |
| N3931–32, N3940, N3944, N3986, N3993, N3995, N3997–99 | Extreme vertical travel or hidden poses. The matching landing in N3998 and N3999 counts zero times |
| N3951, N3957, N3962–67, N3972–73 | Pavitr handspring, passive or special movements lacked a convincing centered strike on the fixture |
| N5539–50 | Equipment guard and reach clips reserved for the arm system |

## Original audition shortlist

These 20 candidates were considered before implementation. Some were selected with different cuts or inputs. This historical list does not count toward the playable totals.

| Catalog row | Proposed input | Source file |
|---:|---|---|
| 3891 | Tap R, close | `Characters/Other/spider-gwen-across-the-spider-verse/Spider-Gwen.fbx/0002 - Armature_hero_spidergwen01_S03_atk02.res` |
| 3898 | Tap R during approach | `Characters/Other/spider-gwen-across-the-spider-verse/Spider-Gwen.fbx/0009 - Armature_hero_spidergwen01_S03_skill01-01.res` |
| 3901 | Tap R in the air | `Characters/Other/spider-gwen-across-the-spider-verse/Spider-Gwen.fbx/0012 - Armature_hero_spidergwen01_S03_skill03-01.res` |
| 6194 | Medium R, push forward | `Mixamo/Godot/capoeira_pack/pontera_bb97e286.res` |
| 6165 | S + medium R | `Mixamo/Godot/capoeira_pack/bencao_0abac5f7.res` |
| 6169 | A/D + medium R | `Mixamo/Godot/capoeira_pack/chapa_2_416d46bc.res` |
| 6187 | A/D + medium R | `Mixamo/Godot/capoeira_pack/martelo_2_166a4f86.res` |
| 3987 | Medium R, follow-up | `Characters/Other/spider-man-pavitr-prabhakar/Spider-Man (Pavitr Prabhakar).fbx/0013 - Armature_Anim_SpiderManPavitr_Special_A.res` |
| 3905 | W + medium R | `Characters/Other/spider-gwen-across-the-spider-verse/Spider-Gwen.fbx/0016 - Armature_hero_spidergwen01_S03_skill04-02.res` |
| 6161 | A/D + heavy R | `Mixamo/Godot/capoeira_pack/armada_7e55cfca.res` |
| 6193 | W + heavy R | `Mixamo/Godot/capoeira_pack/meia_lua_de_frente_098303b0.res` |
| 6195 | A/D + heavy R | `Mixamo/Godot/capoeira_pack/queshada_1_7280f806.res` |
| 6197 | S + heavy R | `Mixamo/Godot/capoeira_pack/rasteira_1_ac8618c8.res` |
| 3988 | Heavy R, close distance | `Characters/Other/spider-man-pavitr-prabhakar/Spider-Man (Pavitr Prabhakar).fbx/0014 - Armature_Anim_SpiderManPavitr_Special_B_RM.res` |
| 3900 | Heavy R after a web pull | `Characters/Other/spider-gwen-across-the-spider-verse/Spider-Gwen.fbx/0011 - Armature_hero_spidergwen01_S03_skill02.res` |
| 6172 | Full R near a downed target | `Mixamo/Godot/capoeira_pack/chapaeu_de_couro_434ffd55.res` |
| 6189 | S + full R | `Mixamo/Godot/capoeira_pack/martelo_do_chau_b049c5a8.res` |
| 6191 | A/D + full R | `Mixamo/Godot/capoeira_pack/meia_lua_de_compasso_c255b604.res` |
| 3996 | Full R, close finisher | `Characters/Other/spider-man-pavitr-prabhakar/Spider-Man (Pavitr Prabhakar).fbx/0022 - Armature_Anim_SpidermanPavitr_Special_Attack.res` |
| 3989 | Full R after a web zip | `Characters/Other/spider-man-pavitr-prabhakar/Spider-Man (Pavitr Prabhakar).fbx/0015 - Armature_Anim_SpiderManPavitr_Special_C.res` |
