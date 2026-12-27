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

See the [current fighting system](../FIGHTING-SYSTEM.md#hero-animation-list) for every playable strike, source key, frame range, limb and finish. The [input tables](../FIGHTING-SYSTEM.md#combos-and-position) list all four ground rotations and the directional, aerial and web combinations.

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
