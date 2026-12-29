# Rooftop animation inventory

For new selections, start in [SMV2 Motion Studio](https://smv2-motion-studio.v1shay.chatgpt.site/?suit=homecoming#N1286). Check the controller, gameplay, micro motion and source rig views. Match the Studio ID by rig, take and duration, then verify the source bytes. The release files below come from the [spiderCDN animations-v2 release](https://github.com/v1shay/spiderCDN/releases/tag/animations-v2). Paths start inside the extracted `Animations/` directory. Row numbers refer to [Catalog.csv](https://github.com/v1shay/spiderCDN/releases/download/animations-v2/Catalog.csv), counting the header as row 1.

## Eight playable dodges

Double-tap the same key within 250 ms. Each direction alternates between its two rows, starting with the first. All eight played in the earlier branch’s Chrome rooftop test. Travel is the intended distance on clear ground, before any movement from the first tap.

| Keys | Move | Row | Source file | Frames at 30 Hz | Duration before 0.78× | Travel |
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

## Contextual actions and reactions

The [special bank](../game/combat/SOURCES.txt) contains five original attacks and three prop gestures. Its contact and release frames are in [moves.gd](../game/combat/moves.gd). The [baker](../tools/combat/bake_pairs.gd) fits 71 response variants from credited local hit and fall takes with additional torso, head and arm keys. These include mirrored and knockdown variants. Compatible moves can share a response. The [audit](../tools/combat/reaction_pairs.json) records each move, contact, recipient, reaction and source gap separately.

## Attack inventory

There are **84 ordinary R moves from 75 underlying body motions**. The [first 62 moves](../FIGHTING-SYSTEM.md#hero-animation-list) use 53 takes. The 22 additions below each contribute a distinct take. Seventeen of the 84 moves have multiple contacts. Two equipped attacks bring the name count to **86** and reuse body motions. Raising and controlling the arms, kit styles, mirror images, alternate cuts and playback speeds add no body sources. Arm Dash uses traversal movement and a separate body collision test.

[Catalog](../game/combat/catalog.gd) assigns each ordinary body source to one standalone tier. The earlier showcase reel illustrates the previous allocation. The original tier allocation uses only those 75 sources. The extension adds five contextual attacks and three object-handling clips outside the ordinary rotation.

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

[Studio N IDs](https://smv2-motion-studio.v1shay.chatgpt.site/?suit=homecoming#N3867) and release rows are separate indexes. The table uses inclusive 30 Hz frame slots. The last slot of N6251 and N6254 samples the exact source endpoint between ticks. RH and LH mean right and left hand, RF and LF mean right and left foot. Runtime frame offsets start at the beginning of each baked span. The source duration is the full take. Playback is the fitted cut before charge speed changes. The [manifest](../tools/combat/extra_takes.json) records full rig identifiers, paths, SHA-256 digests and initial assignments. [Catalog](../game/combat/catalog.gd) supplies the current tier, aerial and grapple assignments.

| Studio | Move | Rig and take | Source (s) | Catalog row | Frames | Contacts | Playback (s) | Finish |
|---|---|---|---:|---:|---:|---|---:|---|
| N3867 | High snap | Gwen `atk02` | 0.3 | 3891 | 0–9 | 5 LF | 0.32 | light |
| N3876 | Inverted pair | Gwen `skill02` | 2.4 | 3900 | 20–72 | 26 RH, 46 LH | 1.456 | launch |
| N3880 | Rolling chop | Gwen `skill04-01` | 2.833 | 3904 | 4–17 | 8 RH, 11 LH | 0.5 | heavy |
| N3883 | Turning palm | Gwen `skill05-02` | 2.4 | 3907 | 32–42 | 38 RH | 0.36 | heavy |
| N3884 | Falling palm | Gwen `skill07-01` | 4 | 3908 | 22–36 | 29 LH | 0.39 | light |
| N3886 | Floor wheel | Gwen `skill07-02` | 9.567 | 3910 | 112–131 | 117 RF, 120 LF, 122 RF, 125 LF | 0.79 | down |
| N3926 | Rake and return | Homemade `skill01-01` | 1 | 3950 | 5–20 | 10 LH, 18 LH | 0.56 | heavy |
| N3927 | Plunge | Homemade `skill01-02` | 1.667 | 3951 | 37–49 | 40 RH | 0.456 | down |
| N3929 | Spring kick | Homemade `skill02-02` | 0.8 | 3953 | 8–15 | 12 LF | 0.35 | launch |
| N3933 | Vaulting fist | Homemade `skill03-01` | 0.833 | 3957 | 0–11 | 4 LH | 0.41 | launch |
| N3934 | Double palm | Homemade `skill03-02` | 0.633 | 3958 | 6–18 | 8 RH | 0.771429 | down |
| N3939 | Descending cross | Homemade `skill04-03` | 0.767 | 3963 | 11–23 | 13 LH, 15 RH | 0.612 | down |
| N3945 | Somersault heel | Homemade `skill07-04` | 1.4 | 3969 | 10–41 | 16 RF | 1.306429 | launch |
| N3984 | Anvil | Spot `sv_spot01_skill03-02` | 1.64 | 4008 | 25–49 | 26 RH | 1.542857 | down |
| N3988 | Body check | Spot `sv_spot01_skill04-03` | 1.04 | 4012 | 0–31 | 4 RH | 0.93 | light |
| N3989 | Skimming hook | Spot `sv_spot01_skill05-01` | 0.48 | 4013 | 0–9 | 3 RH | 0.3375 | light |
| N6224 | Dive and kick | venom_gameplay `JumpAttackDesc` | 0.867 | 14787 | 0–26 | 3 RH, 14 RF | 0.819 | down |
| N6241 | Wire drive | venom_gameplay `SuperWireAttack` | 1 | 14804 | 0–30 | 10 RH | 0.5775 | heavy |
| N6244 | Floor press | venom_gameplay `WallAttackEnd` | 1.333 | 14807 | 0–40 | 11 LH | 0.727273 | down |
| N6251 | Wire boots | venom_gameplay `WireAttack` | 0.778 | 14814 | 0–24 | 8 RF | 0.487059 | down |
| N6253 | Reel catch | venom_gameplay `WirePull` | 1.333 | 14816 | 0–40 | 6 LH | 0.941176 | light |
| N6254 | Swinging fist | venom_gameplay `WireSwing` | 0.892 | 14817 | 0–27 | 6 RH | 0.918 | light |

### Timing audit and restored spans

Run the [timing fixture](../tools/combat_timing_test.gd) from the repository root using the commands below. Its first table reports each source, saved range, fitted range, fitted seconds and contact time in clip seconds. It covers 84 ordinary attacks, two arm patterns, eight dodges, seven enemy strikes, rifle and movement clips, special moves, web casts, object handling, finishers and reactions. The fixture checks every fitted body key against the saved source and maps the six gameplay clips back to the independently packed traversal library. It also rejects a copy of Cross jab shortened just before the second contact. The direct source comparison on the 22 Studio spans checked 17,060 saved keys, including the two vertical adjustments below. The repeat bake produced the same digest.

Full-take and saved-span lengths answer different questions. For the older whole-take banks the source column measures the neutral animation available to the runtime. Some original authoring files and the upper cast's suit-specific source are unavailable to this fixture. For dodges and Henry’s cut banks the original durations come from the installed FBXs and the Henry GLB. The eight dodge files matched their embedded digests. The enemy FBX bank has no embedded per-source digest. For Studio character rows the catalog length can exceed the normalized GLB by one 30 Hz sample. N3927, N3933, N3934, N3945 and N3984 end at GLB frames 49, 24, 18, 41 and 49 respectively.

| Reviewed action | Old frames | New frames | What changed |
|---|---:|---:|---|
| Reel catch | 0–17 | 0–40 | The wrist retracts and the torso settles. The left hand still contacts at 141.2 ms. |
| Swinging fist | 0–10 | 0–27 | The inversion continues past contact at 204 ms. Arm cross still stops at 10. |
| Wire drive | 3–19 | 0–30 | Restored approach and recoil. Source frame 10 is now baked frame 10, at 192.5 ms. |
| Wire boots | 2–19 | 0–24 | Restored the opening tuck and rise through the fractional endpoint. The right foot hits at 162.4 ms. |
| Floor press | 5–17 | 0–40 | Follow the dive into the plant and stand. Frame 11 still contacts at 200 ms. |
| Dive and kick | 0–20 | 0–26 | Kept both contacts at 94.5 and 441 ms and restored the exit. |
| Somersault heel | 10–17 | 10–41 | The kick at 16 now turns through the apex at 22 and lands at 31 before settling. |
| Flip kick | 13–27 | 13–31 | Both feet come back down after the airborne kick. |
| Scissor pair | 15–40 | 15–83 | The full return to the feet follows both kicks. |

All 26 extended actions keep their source contact frames, limbs and nominal impact offsets within 0.01 ms. Restoring the beginning of a take changes the number of keys before contact. Fitted sampling can therefore shift the projected endpoint. The largest shift on the reference rig was 6.96 cm at Rising kick. The combat suite measures the actual fitted limbs again in both orientations. Floor press and Swinging fist were designed for a wall and an airborne arc. The [manifest](../tools/combat/extra_takes.json) raises their hips in rest-height units at frames 3–8 and 11–27 respectively so the hands, feet and head clear a flat roof on the test rig. All rotations are preserved. The second adjustment starts after Arm cross ends. Somersault heel alone allows a normalized hip offset up to 1.86 to include its apex.

| Bank | Selection and exceptions |
|---|---|
| `strikes_extra.res` | Inverted pair begins after a separate flip. Plunge, Double palm, Descending cross and Anvil begin when their drops return to playable height. Each now runs through the end of the normalized take. Body check keeps its exit. Skimming hook stops before the root drops 4.77 hip heights below rest. |
| Other Studio sections | Rolling chop and Falling palm stop in the planted hold before a separate attack. Turning palm ends at the next takeoff. Floor wheel retains its four-contact rotation at 112–131 inside a 287-frame sequence. The following pass leaves the roof. Rake and return, Spring kick and Vaulting fist end at the ascent into the next aerial section. High snap already uses its full take. |
| `moves.res` | Rising kick, Push kick, Cartwheel kick and Intercept now finish their takes. Swing kick excludes the underground start and ends after the plant, before a near-static tail. Cross and Jab, Drive and Haymaker, the two hooks, Rising blow, Sweep and Windmill are independently playable parts of longer combinations. Cross jab already spans 0–12. Hook and Body hook isolate different punches in 90 frames. Extending either across the other attacks would introduce unscored swings. |
| `strikes.res` | Flash punch now finishes its take. Split kicks extends through the landing at 20 before another strike in the 145-frame sequence. Drop kick adds the plant. Flurry, Double spin, Kick and palm and the remaining wheel variants isolate particular passes or beat groups. The other capoeira cuts exclude preparatory steps, repeated swings or returns to the dance loop. |
| `technique.res`, `hero_takes.res` | Flying kick and Leaping uppercut now include their settle. Other standing strikes omit idle leads or tails. Barrage uses one turn with six pulses. Kip up uses the rise between the initial prone hold and the standing hold. |
| Dodges and Henry | The eight dodge cuts isolate a single displacement and plant. Backflip excludes the following uppercut. The rifle and melee cuts separate aim, fire, reload, attack and locomotion. Kneel aim is a held pose. Henry’s native Guard, Kneel, Run and Back loop. The paired responses use full neutral sources with separate impact keys. |
| Web and other actions | Twip and reversed Yank share just one wrist extension in `spot_skill02`. Safety reuses Twip. High and airborne casts use short suit segments. A grapple can hold or release early on contact, interruption or obstruction. Finishers reuse the body rows selected by [Finish](../game/combat/finish.gd). Object hold and Stance loop. Arm Dash follows traversal and has no combat clip. |

### Recovery and playback speed

The follow-up review used the local neutral banks. Ten cuts regain 101 source frames in total. The last column gives fitted seconds before the tier multiplier. High hammer's kicking ankle now ends 14 cm above the test floor, down from 58 cm. Triple wheel ends with both ankles within 16 cm of the floor before the next weight transfer.

| Move | Old final frame | New final frame | Fitted seconds |
|---|---:|---:|---:|
| Roundhouse | 48 | 61 | 0.76 |
| Short hook | 27 | 33 | 0.52 |
| Side kick | 43 | 51 | 0.66 |
| Heel thrust | 34 | 41 | 0.50 |
| Snap kick | 30 | 39 | 0.59 |
| High hammer | 45 | 59 | 0.70 |
| Inside crescent | 43 | 54 | 0.67 |
| Toe strike | 35 | 41 | 0.55 |
| Triple wheel | 127 | 133 | 0.961053 |
| Power roundhouse | 39 | 60 | 0.816 |

Quick lead, Low jab, Straight, Long cross, Leg sweep, Outside crescent, Lead snap and Gut hook keep their frame ranges and play more slowly. Across the 84 ordinary moves, the fastest rate fell from 2.57× to 1.93× source speed. This compares the source span in seconds with the fitted duration at each move's standalone tier, excluding pauses and cinematic slowdown. The timing fixture checks a 2× ceiling and the final foot heights of eight recovered kicks.

All 18 changes retain the source contact frames, limbs and beat counts. In fitted time the largest delay is 77.6 ms for Leg sweep. On the test rig the largest change in the striking limb's position at nominal contact was 5.6 cm for Roundhouse across both orientations. The [contact report](../tools/combat/reaction_pairs.json) records the revised timing. The isolated cuts still stop before separate attacks. For example, extending Kick and palm through its next landing would add a two-handed slam around frame 48.

### Measured exits

The headless fixture steps the actual rooftop controller at 60 and 120 physics ticks per second with matching manual player advances. It uses a stationary practice opponent and substitutes the strand renderer. The clock below starts on R release and includes impact pauses. The applied animation position is read before another action or Stance can replace it in the same tick. These are representative input traces. The per-clip inventory above checks fitted poses independently of opponent motion.

| Route | 60 Hz | 120 Hz |
|---|---|---|
| Body one-two alone | Ends at 733 ms | Ends at 717 ms |
| Buffered R on first contact | Silk hook starts at 733 ms | Silk hook starts at 717 ms |
| Full, seed 6 | Cross → Body one-two → Power hook. Four contacts, ends at 2.367 s | Same sequence and contacts, ends at 2.342 s |
| Light-line throw | Reel catch releases on contact at 167 ms, ends at 1.750 s | Releases at 150 ms, ends at 1.725 s |
| High hammer | One contact at 233 ms, ends at 983 ms | One contact at 225 ms, ends at 958 ms |
| Dash after beat one | Interrupts at 118 ms of the clip | Interrupts at 118 ms of the clip |

At both frequencies the [combat fixture](../tools/combat_test.gd) checks the transition from Triple wheel to a buffered light and from Uppercut to Flip kick. Both follow-ups must start within one physics tick after the fitted clip finishes. The check uses combat time, which slows during cinematic impacts and stops during hitstop. Triple wheel also has a forced 100 ms stop, a miss, a dash interruption and an exhausted follow-up test.

At the original pace, a buffered or automatic Body one-two left at 358 ms of its 540 ms clip at both frequencies. It now reaches 540 ms in all three uninterrupted cases. Heavy and Full kit strikes keep their own authoring spans. The fitted arm timing and accessory sweep suite covered all six styles. The older Flash punch source puts one foot joint about 11 cm below the test floor in its crouch. Correcting the source height requires a change to the older strikes bank. A stationary fixture cannot establish moving-opponent eligibility, per-suit floor clearance or browser presentation timing.

### Equipped arm patterns

Each pattern has an independent body span inside a longer saved take. Four deployed tips share one contact, with no hand or foot fallback. The fitted track peaks halfway through its normalized phase. [Arm strikes](../game/combat/arm_strikes.gd) maps that peak to the body's impact time, then folds through recovery. The table gives unscaled clip time. Heavy plays at 0.78× and Full opens at 0.741×. An equipped follow-up uses Heavy speed. Slots 2, 5, 7, 10 and 12 of each eligible cycle alternate the two patterns. A broken route can leave its pattern due.

| Attack | Body take | Original frames | Playback | Impact frame and time | Weight | Base push and finish |
|---|---|---:|---:|---|---:|---|
| Arm cross | N6254 WireSwing | 0–10 | 370 ms | 6 at 222 ms | 30 | 9 m/s, heavy |
| Arm smash | N3934 Homemade skill03-02 | 6–13 | 560 ms | 8 at 160 ms | 32 | 11 m/s, down |

The kit’s Guard pose remains an equipment reference. Henry also has his own Guard idle. The old player H block is gone. Stance can still loop between hits.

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
"$GODOT" --headless --path game --script "$PWD/tools/combat_timing_test.gd"
"$GODOT" --headless --fixed-fps 60 --path game --script "$PWD/tools/combat_test.gd"
"$GODOT" --headless --fixed-fps 60 --path game --script "$PWD/tools/arm_strike_test.gd"
```

The body baker verifies the CDN files and three [project models](../combat-clips/INDEX.md). The release's Homemade rig has a trailing ` (1)` in its name. The project GLB omits it. Character clips need the GLB's skeleton and bind transforms. The six gameplay clips are already normalized. The compressed bank holds the full six gameplay takes and the reviewed character spans. The suite checks the cut offsets, playback times, limbs and assignments against the manifest. See [source credits and release caveats](../game/combat/SOURCES.txt).

The arm baker checks six packed scene hashes and verifies the twelve supplied sources against the equipped tracks. Repeat bakes matched the checked-in SHA-256 values.

| Bank | SHA-256 |
|---|---|
| `strikes_extra.res` | `58c77e10631f276ad7963a9a5ab42cfc61b5efe5411b5aaf4e3dbb894264ef26` |
| `arm_strikes.res` | `400523af4d81c8fd362d77a19cf219a6d293f89d805afd872e91dc1e4c56420c` |

### Audition notes

Before the span changes, the audit compared four limb paths at 61 phases and checked neighboring contact frames. Across 84 playable cuts, including comparisons against reflections, the closest new pair with any other cut was Reel catch and Lead snap at 0.32 m root mean square limb separation. Inverted pair uses the descending left hand at frame 46 because the earlier high pass at 30 missed a staggering opponent.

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
