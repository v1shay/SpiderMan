# Rooftop animation inventory

For new selections, start in [SMV2 Motion Studio](https://smv2-motion-studio.v1shay.chatgpt.site/?suit=homecoming#N1286). Check the controller, gameplay, micro motion and source rig views. Match the Studio ID by rig, take and duration, then verify the source bytes. The release files below come from the [spiderCDN animations-v2 release](https://github.com/v1shay/spiderCDN/releases/tag/animations-v2). Paths start inside the extracted `Animations/` directory. Row numbers refer to [Catalog.csv](https://github.com/v1shay/spiderCDN/releases/download/animations-v2/Catalog.csv), counting the header as row 1.

## Eight playable dodges

Double-tap the same key within 250 ms. Each direction alternates between its two rows, starting with the first. All eight played in the earlier branch’s Chrome rooftop test. Travel is the intended distance on clear ground, before any movement from the first tap.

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

There are **84 ordinary R moves from 75 underlying body motions**. The [first 62 moves](../FIGHTING-SYSTEM.md#hero-animation-list) use 53 takes. The 22 additions below each contribute a distinct take. Seventeen of the 84 moves have multiple contacts. Two equipped attacks bring the name count to **86** and reuse body motions. Raising and controlling the arms, kit styles, mirror images, alternate cuts and playback speeds add no body sources. Arm Dash uses traversal movement and a separate body collision test.

[Catalog](../game/combat/catalog.gd) assigns each ordinary body source to one standalone tier. The earlier showcase reel illustrates the previous allocation. No new body assets were imported for this change.

| Tier | Named moves | Distinct takes | Neutral takes | Examples |
|---|---:|---:|---:|---|
| Light | 31 | 27 | 21 | Body one-two, Cross jab, Rolling chop |
| Medium | 27 | 24 | 17 | Drive hook, Cartwheel kick, Side kick |
| Heavy | 26 | 24 | 16 | Flurry, Double spin, Triple wheel |

Cross and Jab rotate as shorter cuts of Cross jab. Drive and Haymaker share Drive hook. Hook and Body hook share Double hook. Rising blow shares Flip kick. Sweep and Windmill share Wheel pair. Full draws linked routes. A sequence, explicit air or tether technique, counter, finisher or equipped attack can reuse a source in context. A/D reflect side contact where appropriate.

[Rotation](../game/combat/rotation.gd) shares standing history across distance bands. A cycle draws eligible sources before refilling. If the only unused source just played elsewhere, an older alternative can stand in for one turn. Fitted contacts, reach, posture, current wrist use, cover, history, link preference and pose continuity affect selection. Alternate cuts retain their own history. A committed miss counts as a draw. Crew resets retain rotation progress.

### Measured rotation

With fixed neutral eligibility the first repeat occurred on draws **22, 18 and 17** for Light, Medium and Heavy. A fixed three-take technique repeats on the fourth draw. The [selector test](../tools/combat_test.gd) with seed 7 reached all 84 names over 1,800 mixed draws. It had no adjacent repeat, first repeated a source on draw 42 and first repeated a four-source sequence at draw 432. There were 1,717 distinct four-source windows out of 1,797. Live fights have different constraints. This exercise gives no guaranteed interval between repeats.

| Context | Fitted moves |
|---|---|
| W in air, target from 0.65 m below to 0.10 m above | Spring kick, Wire boots, Drop kick |
| W in air, target more than 0.65 m below | Sweep, Leg sweep, Floor press |
| W in air, target more than 0.10 m above | Vaulting fist, Rising blow, Rising kick |
| S in air | Double palm, Plunge, Floor press |
| A/D on a light line | Reel catch, Turning palm, Skimming hook |
| Light against a downed opponent | Floor press, Falling palm, Diving fist |
| S on a light line | Plunge, Double palm, Palm slam |
| Neutral R released airborne on a heavy line | Wire drive, Wire boots, Swinging fist |

### Additional Motion Studio attacks

[Studio N IDs](https://smv2-motion-studio.v1shay.chatgpt.site/?suit=homecoming#N3867) and release rows are separate indexes. The table uses inclusive original 30 Hz frames. RH and LH mean right and left hand, RF and LF mean right and left foot. Runtime frame offsets start at the beginning of each baked span. The source duration is the full take. Playback is the fitted cut before charge speed changes. The [manifest](../tools/combat/extra_takes.json) records full rig identifiers, paths, SHA-256 digests and initial assignments. [Catalog](../game/combat/catalog.gd) supplies the current tier, aerial and grapple assignments.

| Studio | Move | Rig and take | Source (s) | Catalog row | Frames | Contacts | Playback (s) | Finish |
|---|---|---|---:|---:|---:|---|---:|---|
| N3867 | High snap | Gwen `atk02` | 0.3 | 3891 | 0–9 | 5 LF | 0.32 | light |
| N3876 | Inverted pair | Gwen `skill02` | 2.4 | 3900 | 20–50 | 26 RH, 46 LH | 0.84 | launch |
| N3880 | Rolling chop | Gwen `skill04-01` | 2.833 | 3904 | 4–17 | 8 RH, 11 LH | 0.5 | heavy |
| N3883 | Turning palm | Gwen `skill05-02` | 2.4 | 3907 | 32–42 | 38 RH | 0.36 | heavy |
| N3884 | Falling palm | Gwen `skill07-01` | 4 | 3908 | 22–36 | 29 LH | 0.39 | light |
| N3886 | Floor wheel | Gwen `skill07-02` | 9.567 | 3910 | 112–131 | 117 RF, 120 LF, 122 RF, 125 LF | 0.79 | down |
| N3926 | Rake and return | Homemade `skill01-01` | 1 | 3950 | 5–20 | 10 LH, 18 LH | 0.56 | heavy |
| N3927 | Plunge | Homemade `skill01-02` | 1.667 | 3951 | 37–47 | 40 RH | 0.38 | down |
| N3929 | Spring kick | Homemade `skill02-02` | 0.8 | 3953 | 8–15 | 12 LF | 0.35 | launch |
| N3933 | Vaulting fist | Homemade `skill03-01` | 0.833 | 3957 | 0–11 | 4 LH | 0.41 | launch |
| N3934 | Double palm | Homemade `skill03-02` | 0.633 | 3958 | 6–13 | 8 RH | 0.45 | down |
| N3939 | Descending cross | Homemade `skill04-03` | 0.767 | 3963 | 11–21 | 13 LH, 15 RH | 0.51 | down |
| N3945 | Somersault heel | Homemade `skill07-04` | 1.4 | 3969 | 10–17 | 16 RF | 0.295 | launch |
| N3984 | Anvil | Spot `sv_spot01_skill03-02` | 1.64 | 4008 | 25–32 | 26 RH | 0.45 | down |
| N3988 | Body check | Spot `sv_spot01_skill04-03` | 1.04 | 4012 | 0–11 | 4 RH | 0.33 | light |
| N3989 | Skimming hook | Spot `sv_spot01_skill05-01` | 0.48 | 4013 | 0–8 | 3 RH | 0.3 | light |
| N6224 | Dive and kick | venom_gameplay `JumpAttackDesc` | 0.867 | 14787 | 0–20 | 3 RH, 14 RF | 0.63 | down |
| N6241 | Wire drive | venom_gameplay `SuperWireAttack` | 1 | 14804 | 3–19 | 10 RH | 0.44 | heavy |
| N6244 | Floor press | venom_gameplay `WallAttackEnd` | 1.333 | 14807 | 5–17 | 11 LH | 0.4 | down |
| N6251 | Wire boots | venom_gameplay `WireAttack` | 0.778 | 14814 | 2–19 | 8 RF | 0.46 | down |
| N6253 | Reel catch | venom_gameplay `WirePull` | 1.333 | 14816 | 0–17 | 6 LH | 0.4 | light |
| N6254 | Swinging fist | venom_gameplay `WireSwing` | 0.892 | 14817 | 0–10 | 6 RH | 0.34 | light |

### Equipped arm patterns

The body reuses two cuts above. Four deployed tips share one contact, with no hand or foot fallback. The fitted track peaks halfway through its normalized phase. [Arm strikes](../game/combat/arm_strikes.gd) maps that peak to the body's impact time, then folds through recovery. The table gives the nominal body clip at heavy speed. Full plays the opener at 0.95×. An equipped follow-up uses Heavy speed. Slots 2, 5, 7, 10 and 12 of each eligible cycle alternate the two patterns. A broken route can leave its pattern due.

| Attack | Body take | Original frames | Playback | Impact frame and time | Weight | Base push and finish |
|---|---|---:|---:|---|---:|---|
| Arm cross | N6254 WireSwing | 0–10 | 370 ms | 6 at 222 ms | 30 | 9 m/s, heavy |
| Arm smash | N3934 Homemade skill03-02 | 6–13 | 560 ms | 8 at 160 ms | 32 | 11 m/s, down |

The [kit baker](../tools/combat/bake_arm_strikes.gd) samples Guard at 1.50 s of 3 s and Reach at 0.75 s of 1.5 s. Raw Reach leaves the upper tips too far apart. Fitted chains bring them across the center or down from overhead, with the lower tips reaching inside the arc. Each style has four clips in [arm_strikes.res](../game/combat/arm_strikes.res). Raise holds its final pose and Control follows the grapple. Only Arm cross and Arm smash can hit.

| Kit | Guard | Reach |
|---|---|---|
| alabaster | N5539 | N5540 |
| aurum | N5541 | N5542 |
| gunmetal | N5543 | N5544 |
| ignition | N5545 | N5546 |
| tendril | N5547 | N5548 |
| voltage | N5549 | N5550 |

A neutral close charge raises the kit between 150 and 300 ms. A grapple can lift it in 50 ms and close the grip in 80 ms. Ordinary release folds from full lift in 140 ms of combat time. See [eligibility and cadence](../FIGHTING-SYSTEM.md#equipped-arms) and [measured tip alignment](../docs/rooftop-verification.md#movement-and-contacts).

### Reproduce the additional banks

Use the [animations-v2 release](https://github.com/v1shay/spiderCDN/releases/tag/animations-v2). The catalog SHA-256 is `730ceb82f3d75393b9aaa52f699dbe12adab8cd623fb0a819bc5ecb296fe0046` and the archive SHA-256 is `6a4bbd5a159b2cc6738f7f2ef83e78c1173db18686155a003f0b3b5afd6c44b7`. Extract the manifest's 22 source paths under an external directory. For the arm bake, include `Gameplay/arm_kits/<style>.glb/0001 - Guard.res` and `0002 - Reach.res` for each style. A [local build](../README.md#run-locally) supplies the packed kit scenes in `dist/arm_kits`. Set `ANIMATIONS` to the external source directory containing `Characters`, `Rig Clips` and `Gameplay` and `GODOT` to a Godot 4.7 editor binary. Run from the repository root.

```sh
"$GODOT" --headless --path game --script "$PWD/tools/combat/bake_extra.gd" -- "$ANIMATIONS"
"$GODOT" --headless --path game --script "$PWD/tools/combat/bake_arm_strikes.gd" -- "$PWD/dist/arm_kits" "$ANIMATIONS"
"$GODOT" --headless --fixed-fps 60 --path game --script "$PWD/tools/combat_test.gd"
"$GODOT" --headless --fixed-fps 60 --path game --script "$PWD/tools/arm_strike_test.gd"
```

The body baker verifies the CDN files and three [project models](../combat-clips/INDEX.md). The release's Homemade rig has a trailing ` (1)` in its name. The project GLB omits it. Character clips need the GLB's skeleton and bind transforms. The six gameplay clips are already normalized. Only the selected windows ship in the compressed bank. The suite checks the cut offsets, playback times, limbs and assignments against the manifest. See [source credits and release caveats](../game/combat/SOURCES.txt).

The arm baker checks six packed scene hashes and verifies the twelve supplied sources against the equipped tracks. Repeat bakes matched the checked-in SHA-256 values.

| Bank | SHA-256 |
|---|---|
| `strikes_extra.res` | `8dd9f1a6c61d0910be74e0ee5cba2e9d412230d6a887546d800c1e1a4429fbfa` |
| `arm_strikes.res` | `400523af4d81c8fd362d77a19cf219a6d293f89d805afd872e91dc1e4c56420c` |

### Audition notes

The audit compared four limb paths at 61 phases and checked neighboring contact frames. Across 84 playable cuts, including comparisons against reflections, the closest new pair with any other cut was Reel catch and Lead snap at 0.32 m root mean square limb separation. Inverted pair uses the descending left hand at frame 46 because the earlier high pass at 30 missed a staggering opponent.

| Excluded from body additions | Reason |
|---|---|
| N3866, N3868, N3874–75, N3878, N3882, N3913–15, N3936, N3943, N3974–75, N3981–83, N3985, N3991 | Existing attack sources |
| N3879, N6237 | Same sampled paths as N3878 and N6241 respectively |
| N3870, N3916, N3977, N6236, N6252 | Dash, jump or extension without a clear separate strike |
| N3877, N3881, N3935, N3938, N3987, N3990 | Weak extension or short rig pose without a usable contact window |
| N3928, N3937, N3930 | Similar takeoff or two-foot extension. Kept the clear rising contact of N3929 |
| N3931–32, N3940, N3944, N3986, N3993, N3995, N3997–99 | Extreme vertical travel or hidden poses. The matching landing in N3998 and N3999 counts zero times |
| N3951, N3957, N3962–67, N3972–73 | Pavitr handspring, passive or special movements lacked a convincing centered strike on the fixture |
| N5539–50 | Equipment Guard and Reach poses used for the six accessory rigs |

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
