# Rooftop fighting system

This guide covers the playable hero and Henry squad on `feature/nyc-combat-training` through gameplay commit `896f5da`. To start the game, see [Run locally](README.md#run-locally).

[Controls](#controls) · [R timing](#r-timing-and-damage) · [Combo inputs](#combos-and-position) · [Moving web shots](#t-while-moving) · [Dodges and ultimate](#dodging-and-web-barrage) · [Hero clips](#hero-animation-list) · [Enemy behavior](#how-henry-fights) · [Henry clips](#henry-animation-list) · [Verification](#verification)

**Try this first.** At the locker press Enter, follow the aqua Combat Training marker, and press **5** until you have one opponent. Aim for the aqua dot, hold **T** briefly, then hold **R** for about a fifth of a second and release. The line brings you together for a medium combo. Try **S** followed immediately by a 350 ms **R** hold to open the backward heavy rotation with Triple wheel.

## Controls

| Input | Action |
|---|---|
| R down, then release | Choose power by elapsed time. Watch the label and charge ring under the reticle. |
| W, A, D or S then R | Press the direction within 250 ms before R while facing an opponent. The direction is remembered through the charge. |
| W W, A A, S S or D D | Press, release and press the same direction again within 250 ms to dodge. |
| Tap T | Fire a web from the extended wrist. A gold WEBBED label means the next damaging melee contact has a bonus. |
| Hold T for 220 ms or longer | Keep a line. Release and press T again to reel, or release R to reel and attack. |
| U | Web Barrage. The HUD shows its remaining cooldown. |
| 1 / 2 | Toggle Easy and Hard / swap which opponents are heavy. |
| 3 / 4 / 5 | Reset the encounter and meters / toggle hitboxes and AI decisions / cycle the crew from one to four. |

Training activates within 54 m of the roof at `(-3174, 56.82, -3344)` once the floors have loaded. It clears beyond 80 m. Two enemies spawn by default. Use the [fall opening](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall), turn a little right, and swing toward the marker. The combat camera shifts over the shoulder. Enemy labels show weight, health, marks, restraint and damage. Key 4 shows animated hitboxes in red for head, gold for torso, aqua for arms and blue for legs.

Ordinary swings, jumps, running and falls can carry attacks. Wall runs, ledge actions, rails, traversal pulls and zips, pole work, slingshots, thread gaps, wings, vehicle carries and several special tricks reserve the body. Menus, hit reactions, suit changes and leaving the arena can interrupt combat. City movement uses the existing traversal solver.

## R timing and damage

| Release after | Tier | Stamina | Single-hit base | Animation speed | Minimum recovery after last impact | Neutral ground sources |
|---|---|---:|---:|---:|---:|---:|
| 0–119 ms | Light | 5 | 9–12 | 1.13× | 180 ms | 20 |
| 120–299 ms | Medium | 10 | 16–24 | 1.05× | 240 ms | 24 |
| 300–499 ms | Heavy | 18 | 30–49 | 1× | 320 ms | 28 |
| 500 ms and up | Full | 18 | 44–49 | 0.95× | 380 ms | 32 |

The keyboard measures time. Power rises within medium and heavy, and stops increasing at 500 ms. Each move has a weight from 12 to 32. That weight sets its position within the tier's damage range. The stamina meter holds 100, starts refilling after 550 ms and recovers 25 per second. A miss still costs stamina. A refused strike flashes LOW STAMINA. Web shots, dodges, traversal and Barrage use no melee stamina.

The input buffer lasts 300 ms. A final clean contact can open the next move 45% of the way through recovery. A completely missed strike gives the squad a 450 ms counter opportunity. Hits link for 1.15 seconds. Standing still between hits plays Stance. The rotation continues across misses and pauses so the next exchange starts with a different move.

- **Approach.** Easy can select a target within 3.4 m on the ground or 4 m in the air. Hard uses 2.8 m and a narrower facing test. Aim and a nearby opponent are sampled before the windup. At release, range and line of sight still matter. All charge tiers can turn into a strike and step toward it. The step budget is 2.25 m on Easy or a line and 1.45 m on Hard, shared by all hits. It accounts for the active limb's sideways offset, slides against solid geometry and stops when the opponent slips out of the attack direction.
- **Contact.** Each blow sweeps its actual hand or foot, then its forearm or shin, against eleven capsules on Henry's animated body. The window starts 35 ms before the authored contact and ends up to 75 ms after it. Closely spaced blows transfer to the next limb sooner. The early window favors the intended height over the guard. City geometry blocks contact. Each blow can hit one opponent once, including an opponent who steps in front.
- **Damage.** Multiply base by 1.5 for head, 1 for body, 0.8 for arm or 0.85 for leg. Add a separate closing-speed bonus of up to 60% of base at 36 m/s. Add 18 once for a primed web. Apply that opponent's repeat multiplier last. A connected blow triggers a short freeze, an impact star, camera shake and a reaction. The HUD counts landed blows and their damage.
- **Multi-hit balance.** Divide 125% of the move's base across its authored contacts and round per blow. Each can miss or hit a different zone. Early hits give a light reaction, small push and 30 ms freeze. The last blow supplies the listed finish. Missing a beat never awards its damage. One input costs stamina once and teaches each affected enemy once.

## Combos and position

There are **62 named melee moves from 53 distinct source takes**. Eleven moves have two to four timed contacts within a single continuous clip. A source can appear in several charge tiers. Different frame cuts, left/right reflections and repeated uses of a source within one tier do not inflate its source count.

Each row below rotates in order. The first move in a row is the opener on a fresh rotation. An immediate repeat of the last move is skipped when possible. A and D share a rotation and A reflects the pose and the contact limbs. The choice is deterministic so you can practice it. Against a standing target, use the directional inputs for immediate access to combinations.

| Fresh input | Tap opener | Medium opener | Heavy or full opener |
|---|---|---|---|
| W then R | Cross jab | Drive hook | Flurry |
| A or D then R | Body one-two | Double hook | Double spin |
| S then R | Split kicks | Kick and palm | Triple wheel |
| R after a light pull | Cross jab | Body one-two | Flurry |
| R while zipping to a heavy | Split kicks | Scissor pair | Wheel pair |

**Neutral ground rotation.** These pools cover close (up to 1.75 m), mid (through 2.7 m) and far (beyond 2.7 m). They share progress across distances. A move can play outside its reach and miss.

**Light** · Cross, Lead snap, Snap kick, Quick lead, Straight, Flash punch, Low jab, Gut hook, Front thrust, Short hook, Toe strike, Drive, Inside crescent, Long cross, Hook, Outside crescent, Body one-two, Heel thrust, High kick, Diving fist.

**Medium** · Body one-two, Drive, Side kick, Double hook, High hammer, Kick and palm, Gut hook, Power hook, Turning crescent, Cross jab, Roundhouse, Front thrust, Long cross, High kick, Split kicks, Short hook, Heel thrust, Armada, Inside crescent, Cartwheel kick, Power roundhouse, Scissor pair, Compass kick, Push kick.

**Heavy** · Drive hook, Armada, Power hook, Triple wheel, Palm slam, Turning heel, Double hook, Overhead heel, Roundhouse, High hammer, Double spin, Side kick, Kick and palm, Drop hammer, Push kick, Power roundhouse, Scissor pair, Turning crescent, High kick, Ground hammer, Cartwheel kick, Wheel pair, Reverse compass, Drop kick, Split kicks, Compass kick, Heel thrust, Flurry.

**Full** · Flurry, Turning heel, Wheel pair, Palm slam, Triple wheel, Intercept, Drop hammer, Double spin, Haymaker, Ground hammer, Power roundhouse, Kick and palm, Power hook, Overhead heel, Scissor pair, Drop kick, Push kick, Cartwheel kick, Double hook, Side kick, High hammer, Armada, Split kicks, Reverse compass, High kick, Turning crescent, Roundhouse, Compass kick, Heel thrust, Body one-two, Flying kick, Cross jab.

**Situational rotations.** A pulled, airborne or downed opponent takes priority, then the hero's own aerial state, then relative height, angle and distance. A fresh direction overrides standing ground, side and behind choices. A falling opponent's estimated height determines juggle, catch or down. Heavy and full share the last column in these smaller pools.

| Context | Light | Medium | Heavy and full |
| --- | --- | --- | --- |
| Behind | Body one-two, Low jab, Straight | Drive hook, Body hook, Roundhouse | Flurry, Windmill, Haymaker |
| Crossing sideways | Cross jab, Short hook, Hook | Scissor pair, Roundhouse, Body hook, Side kick | Wheel pair, Cartwheel kick, Windmill |
| Dropping from above | Axe kick | Swing kick, Axe kick | Axe kick, Palm slam |
| Striking upward from below | Rising blow | Rising kick, Uppercut | Leaping uppercut, Rising kick |
| Swing or air approach | Swing kick, Intercept | Flying kick, Swing kick | Intercept, Flying kick |
| Juggle | Rising blow, Flip kick | Flip kick, Rising kick | Rising kick, Flip kick |
| Catch | Cross jab, Straight, Jab | Body one-two, Drive, Push kick | Drive hook, Haymaker, Power hook |
| Downed | Sweep | Leg sweep, Sweep | Palm slam |
| Light pull | Cross jab, Low jab | Body one-two, Drive, Body hook | Flurry, Haymaker, Palm slam |
| Heavy zip | Split kicks, Intercept, Swing kick | Scissor pair, Swing kick, Flying kick | Wheel pair, Intercept, Flying kick |
| W | Cross jab, Uppercut, Rising blow | Drive hook, Rising kick, Uppercut, Rising blow | Flurry, Leaping uppercut, Rising kick |
| A / D | Body one-two, Hook, Body hook, Short hook | Double hook, Body hook, Short hook, Hook, Power hook, Cartwheel kick | Double spin, Cartwheel kick, Power hook, Haymaker |
| S | Split kicks, Push kick, Sweep | Kick and palm, Sweep, Side kick, Leg sweep, Push kick, Roundhouse | Triple wheel, Side kick, Windmill, Push kick |

## How a combo plays

Take **S then R** with a 350 ms hold, facing a standing opponent on the first use of that rotation.

1. **Choose the move.** The S press remembers the opponent ahead. Pressing R within 250 ms keeps that direction through the charge. Releasing R at 350 ms selects heavy, spends 18 stamina and starts Triple wheel from the back rotation.
2. **Fit the clip.** The game fits frames 89–127 of `capoeira_3_58f1b562` to the selected suit. The animation plays continuously over 830 ms at heavy speed. The controller moves the collision body toward the strike while the animation drives the limbs.
3. **Check each kick.** The right foot reaches its first contact at frame 97, the left at 104 and the right at 113. That works out to about 175, 328 and 524 ms of animation time. Hit freezes extend the elapsed time you see. Each change of foot starts a new sweep at that foot's actual position.
4. **Resolve the result.** The first two hits use a small push so the next kick can reach. The final kick can knock Henry down. Each successful contact adds to the HUD hit count. Henry remembers one heavy S input even when all three kicks land.
5. **Continue the exchange.** The next heavy or full S input advances to Side kick. A new direction or power class changes what Henry expects. Resetting the crew clears its memory while the hero's animation rotation continues.

The [move table](game/combat/moves.gd) stores the first contact in `TAKES` and additional contacts in `FOLLOW_UPS`. The [training controller](game/combat/training.gd) uses `_request` to start a move, `_set_beat` to select the active limb, `_melee` to check the sweep and `_land` to apply damage and feedback.

## T while moving

The dot sits at 50% across and 45% down the screen. The selected name and dot turn aqua. Direct aim wins, with a little preference for keeping the previous target on near ties. Moving fast widens the acceptable miss distance up to a speed of 24 m/s. Hard has a narrower assist. Above 10.8 m/s a 150 ms grace period keeps a recently highlighted, visible target selectable during a fast pass. A fresh selection takes priority. Targets must be visible and within 34 m.

Press T while the target is highlighted. The shot remembers that opponent and the body part under the dot, falling back to the chest when assist selected the target. During windup and flight it follows that part. A tap leaves the wrist at its actual launch position, so moving the camera or hero afterward does not drag the shot into another lane. A closer body can intercept it and geometry can stop it. An unaimed miss follows the original camera ray. Flight uses 125 m/s, clamped to 30–350 ms, with 650 ms between releases.

On impact T deals 5 base damage scaled by zone, interrupts the opponent and leaves a five-second mark on the near surface of the struck bone capsule. The web expands and settles with that part. The first damaging melee hit spends its +18 bonus. The mark can remain visible after the bonus is spent.

- A held line lasts up to 1.6 seconds after release. Cover, a break beyond 36 m, expiry, a dodge or interruption can cut it.
- T again pulls a light enemy toward you at up to 26 m/s. A heavy pulls you toward him at up to 27 m/s. A plain reel stuns on arrival. R on a line waits for striking distance, then uses the pull or zip pool.
- Ground shots use Twip. Falling shots reflect it. Rising casts use `venom_zip_cast_quick` from the prepared WireAttack motion. High targets use `zip_cast_over`. Those special casts release at 84% of their clip and use the farther-reaching wrist. Yank draws the arm back.

## Dodging and Web Barrage

A single direction still moves. A second press on the ground starts a camera-relative dodge when the hero is free. The warning helps time it, and you can dodge before the warning. The hero evades bullets and melee from 50 ms up to 320 ms into the animation. Startup and recovery are exposed. Obstacles and missing floor limit travel. The dodge releases a held line and cannot interrupt a charge, projectile in flight, reel, hit reaction or Barrage.

Paths below start in the [CDN release](https://github.com/v1shay/spiderCDN/releases/tag/animations-v2) under `Animations/`. Row numbers match its `Catalog.csv`. Low spin and Side spring play reflected.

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

U plays **Barrage** for 1.75 seconds and starts a 30-second cooldown. Six pulses begin at 160 ms, 250 ms apart. Each hits every exposed enemy within 8 m for 8 damage, up to 48 per enemy. Eight visible strands fan out from the wrists. A surviving enemy hit during the spin must still be visible and in range at the end to be wrapped for two seconds. Wrapped targets take damage without being pushed. Web Barrage is the only playable ultimate.

## Hero animation list

The source keys below match [moves.gd](game/combat/moves.gd). Frames use 30 Hz. Durations are before charge speed changes. The ordered impact column names each active limb at its source frame. RH and LH denote hands, RF and LF feet. The final column gives the usual reaction before zone, enemy memory, falling and death rules. The last nine rows cover the ultimate, casts, stance and reactions. The two suit casts and eight dodges are documented above.

| Move | Source key | Frames | Seconds | Contacts or release | Finish |
| --- | --- | --- | --- | --- | --- |
| Cross | `homemade_atk_01` | 0–7 | 0.27 | 3.5 RH | light |
| Jab | `homemade_atk_01` | 6–12 | 0.27 | 9 LH | light |
| Drive | `spot_atk01` | 1–10 | 0.34 | 4.4 RH | light |
| Haymaker | `spot_atk01` | 10–19 | 0.37 | 14.2 LH | heavy |
| Hook | `spot_skill02` | 3–13 | 0.36 | 7.1 RH | heavy |
| Body hook | `spot_skill02` | 52–61 | 0.36 | 56 LH | heavy |
| Uppercut | `Uppercut` | 7–23 | 0.44 | 14 LH | launch |
| Rising kick | `gwen_atk01` | 6–17 | 0.44 | 11.1 LF | launch |
| Rising blow | `gwen_atk03` | 1–14 | 0.44 | 4.8 LH | launch |
| Flip kick | `gwen_atk03` | 13–27 | 0.46 | 18 RF | down |
| Push kick | `spot_atk02` | 5–18 | 0.46 | 9.3 RF | down |
| Palm slam | `spot_skill03_01` | 6–20 | 0.48 | 11.5 RH | down |
| Sweep | `gwen_skill03_02` | 3–18 | 0.46 | 9.4 LF | down |
| Windmill | `gwen_skill03_02` | 36–51 | 0.48 | 41.4 RF | down |
| Roundhouse | `Mma_Kick` | 12–48 | 0.52 | 29 RF | heavy |
| Cartwheel kick | `gwen_skill01_02` | 2–16 | 0.5 | 6.2 LF | down |
| Swing kick | `spot_skill05_03` | 4–20 | 0.48 | 9 RF | down |
| Axe kick | `homemade_atk_03` | 17–30 | 0.46 | 23.8 LF | down |
| Intercept | `homemade_atk_02` | 7–22 | 0.46 | 10.6 RF | down |
| Quick lead | `Lead_Jab` | 4–22 | 0.28 | 11 LH | light |
| Low jab | `Lead_Jab_2` | 6–34 | 0.32 | 15 LH | light |
| Straight | `Punching` | 2–24 | 0.3 | 11 RH | light |
| Long cross | `Cross_Punch` | 22–46 | 0.37 | 34 RH | light |
| Power hook | `Hook_Punch` | 20–50 | 0.46 | 34 RH | heavy |
| Short hook | `Right_Hook` | 2–27 | 0.35 | 10 RH | light |
| Leg sweep | `Leg_Sweep` | 10–56 | 0.54 | 31 RF | down |
| Side kick | `Side_Kick` | 9–43 | 0.5 | 21 RF | down |
| Leaping uppercut | `Surprise_Uppercut` | 22–46 | 0.5 | 34 RH | launch |
| Flying kick | `Flying_Kick` | 6–22 | 0.45 | 13 LF | down |
| Armada | `armada_7e55cfca` | 22–49 | 0.44 | 38 LF | heavy |
| Front thrust | `bencao_0abac5f7` | 9–32 | 0.35 | 19 RF | light |
| Heel thrust | `chapa_2_416d46bc` | 9–34 | 0.39 | 20 RF | heavy |
| Turning heel | `chapa_giratoria_2_074428a8` | 39–70 | 0.51 | 54 RF | down |
| Overhead heel | `chapaeu_de_couro_434ffd55` | 32–65 | 0.51 | 47 LF | down |
| Snap kick | `martelo_2_166a4f86` | 4–30 | 0.32 | 14 LF | light |
| High hammer | `martelo_3_f9c37c0e` | 14–45 | 0.47 | 27 LF | heavy |
| Ground hammer | `martelo_do_chau_b049c5a8` | 21–54 | 0.48 | 34 RF | down |
| Drop hammer | `martelo_do_chau_sem_mao_9440a2db` | 23–55 | 0.49 | 37 RF | down |
| Reverse compass | `meia_lua_de_compasso_back_ff8034f3` | 32–64 | 0.5 | 48 LF | down |
| Compass kick | `meia_lua_de_compasso_c255b604` | 23–51 | 0.48 | 36 RF | heavy |
| Inside crescent | `meia_lua_de_frente_098303b0` | 14–43 | 0.4 | 27 LF | light |
| Toe strike | `pontera_bb97e286` | 8–35 | 0.34 | 20 RF | light |
| Outside crescent | `queshada_1_7280f806` | 51–78 | 0.39 | 64 LF | light |
| Turning crescent | `queshada_2_64a1739f` | 32–60 | 0.43 | 45 LF | heavy |
| Triple wheel | `capoeira_3_58f1b562` | 89–127 | 0.83 | 97 RF → 104 LF → 113 RF | down |
| Scissor pair | `scissor_kick_72b7b7f3` | 15–40 | 0.58 | 22 RF → 28 LF | down |
| Drop kick | `goalkeeper_drop_kick_df1bb868` | 54–82 | 0.48 | 65 RF | down |
| Body one-two | `Body_Jab_Cross` | 6–32 | 0.54 | 13 LH → 20 RH | light |
| Lead snap | `Lead_Jab_3` | 4–25 | 0.29 | 12 LH | light |
| Gut hook | `Hook` | 19–45 | 0.38 | 30 LH | light |
| High kick | `Kicking` | 23–52 | 0.45 | 37 LF | heavy |
| Power roundhouse | `Mma_Kick_2` | 9–39 | 0.48 | 22 RF | down |
| Flurry | `spot_skill03_03` | 2–30 | 0.75 | 7 RH → 10 LH → 18 LH → 22 RH | heavy |
| Double spin | `gwen_skill05_01` | 31–62 | 0.72 | 36 RF → 52 RF | down |
| Flash punch | `gwen_skill01_01` | 0–11 | 0.31 | 4 RH | light |
| Split kicks | `homemade_skill07_02` | 0–17 | 0.5 | 4 RF → 8 LF | heavy |
| Diving fist | `homemade_skill03_04` | 4–16 | 0.36 | 7 LH | heavy |
| Kick and palm | `spot_skill01` | 9–31 | 0.62 | 15 LF → 28 LH | heavy |
| Cross jab | `homemade_atk_01` | 0–12 | 0.4 | 3.5 RH → 9 LH | light |
| Drive hook | `spot_atk01` | 1–19 | 0.5 | 5 RH → 15 LH | heavy |
| Double hook | `spot_skill02` | 2–30 | 0.62 | 7 RH → 19 LH | heavy |
| Wheel pair | `gwen_skill03_02` | 19–50 | 0.68 | 26 LF → 42 RF | down |
| Barrage | `Spin_In_Place` | 3–34 | 1.75 | — | — |
| Twip | `spot_skill02` | 53–56.3 | 0.19 | 56 LH | web |
| Yank | `spot_skill02` | 56.3–52 | 0.26 | — | — |
| Stance | `gwen_wait` | 0–32 | 1.07 | — | — |
| Hurt 1 | `spot_hit` | 1–19 | 0.46 | — | — |
| Hurt 2 | `gwen_hit` | 1–20 | 0.46 | — | — |
| Hurt heavy | `homemade_hit` | 1–17 | 0.6 | — | — |
| Shot | `homemade_die` | 2–41 | 1.05 | — | — |
| Kip up | `Kip_Up` | 6–52 | 0.85 | — | — |

The new [strikes bank](game/combat/strikes.res) contains 29 source takes. Eighteen come from the [spiderCDN animations-v2 release](https://github.com/v1shay/spiderCDN/releases/tag/animations-v2). Append `.fbx` to each hash-suffixed source key. Scissor pair and Drop kick live under `Animations/Mixamo/FBX/soccer_game_pack/`. The other sixteen live under `Animations/Mixamo/FBX/capoeira_pack/`. Five more come from the existing fight FBXs (`Body_Jab_Cross`, `Lead_Jab_3`, `Hook`, `Kicking`, `Mma_Kick_2`). The remaining six are additional clips from the supplied hero models (`spot_skill03_03`, `gwen_skill05_01`, `gwen_skill01_01`, `homemade_skill07_02`, `homemade_skill03_04`, `spot_skill01`). The FBX takes store their source path and SHA-256. The game loads baked resources locally.

## How Henry fights

Each henchman has **160 health** and his own perception, movement, weapon, memory and reactions. A heavy is 12% larger, has larger hitboxes, takes half the normal impulse and stays down for 150 ms after a fall versus 350 ms for a light. Both have the same health. Defeated enemies stop intercepting attacks and webs. Falling more than 4 m below home also removes a henchman. Clearing the roof treats bullet wounds, then starts another crew after seven seconds.

| AI state | What the player sees | What changes the decision |
|---|---|---|
| Patrol | Walks between posts, pauses and watches. | Checks about every 120 ms. A 120° patrol cone reaches 38 m with clear sight. Alert opponents look wider. Hearing reaches 5 m, or 14 m when you exceed 6 m/s. Allies within 26 m can share a sighting. |
| Search | Investigates the last known position, pauses and checks nearby points. | A sighting resumes combat. The search timer returns him to patrol after 16 s. Hearing alone can start the timer partway through. |
| Chase | Runs to close the gap or find a firing lane. | Ordinary brawl range starts inside 7 m. The nearest member of a group can close from 15 m. He needs you on the ground at similar height and vulnerable. Losing sight for over five seconds prompts a search. |
| Attack | Circles, steps into range and commits to a melee animation. | Within 2.15 m he chooses a strike by distance. A recent miss or a learned pattern can trigger a fast counter. |
| Shoot | Raises the rifle, leads the target, locks, fires, then moves or reloads. | He checks for allies across the barrel, cover, sight and the squad's firing turn. A long shot can use a kneeling stance. |
| Cover | Runs to shelter, kneels and looks for a shot. | Below 30% health he can retreat once. Being cornered or waiting too long sends him back out. |

**Squad coordination.** One member can own the rifle turn and one the brawl turn. These roles can overlap. Teammates separate within 2.4 m and check a 0.75 m clearance around a firing lane. Other members can flank, search or move to cover. Navigation samples up to 70 cells per tick on a 41 by 41 grid at 1 m spacing, then uses A* over walkable cells away from drops.

**Reading your inputs.** Each Henry remembers direction, power class and whether a line set up the attack. Heavy and full share one class. He can read a windup that misses. Changing only the animation does not fool him. Repetition scales damage through 100%, 80%, 60%, 40%, 20% and zero. After the first repeat he can keep fighting through the hit. Further repeats provoke a backstep, a jab counter or a slip. Another input reduces other memories by one step. Each two seconds of quiet removes another step. The HUD shows the multiplier or VARY YOUR STRIKES.

**Rifle.** The raise lasts about 500 ms. Aim tracks predicted movement for at least 950 ms on Easy or 550 ms on Hard. The red beam then locks for 420 or 300 ms respectively. Change course after lock or time a dodge. Spider-Sense tracks rifle danger. Bullets travel at 90 m/s for up to 700 ms, testing city cover and the moving player capsule. Four rounds lead to a 2.9 s reload. A bullet costs 50 health.

**Melee.** At 1.05 m or closer Henry picks Elbow, Headbutt, Gut hook or Haymaker. Through 1.60 m he picks Haymaker, Gut hook, Jab or Rifle butt. Through 2.15 m he picks Front kick or Rifle butt. He avoids immediate repeats. He stops turning for the final 42% of windup, then sweeps the named joint or rifle stock from 60 ms before to 120 ms after the contact time. A strike can land once. Hard uses normal playback speed and 250–700 ms cooldowns. Easy uses 88% speed and 600–1,200 ms cooldowns. A successful jab shortens the next wait to 50 ms.

**Hero survival.** You start with 100 health and recover 12 per second after five quiet seconds. A first bullet caps recovery at 50 until the crew is cleared. A second bullet ends the run. Light and heavy flinches interrupt the current action. A gunshot knocks you down, then Kip up restores control on the ground. In the air you can recover and catch yourself with a swing or another traversal action. A post-shot landing after a drop exceeding 10 m is fatal if you have not caught yourself. The HUD warns you after you fall below the roof. Post-reaction protection lasts 250 ms after flinch, 800 ms after an airborne recovery or 1.1 s after getting up. Death restarts the fight after 2.6 s.

## Henry animation list

The first 18 clips are in [henry_takes.res](game/combat/henry_takes.res). The seven melee rows include nominal contact time, damage and reaction on the hero. The rifle is positioned from the animated grip after the pose updates. The final eleven are in [henry.scn](game/combat/henry.scn). Run is the base practice body's return animation. The combat AI uses Charge when pursuing.

| Clip | Source | Frames | Seconds | Use or impact |
| --- | --- | --- | --- | --- |
| Raise | `Rifle_Down_To_Aim` | 0–20 | 0.55 | Raise rifle |
| Fire | `Firing_Rifle_4` | 0–8 | 0.27 | Standing recoil |
| Kneel aim | `Fire_Rifle` | 0–1 | 1 loop | Crouched aim |
| Kneel fire | `Fire_Rifle` | 0–31 | 0.8 | Crouched recoil |
| Reload | `Reloading` | 0–110 | 2.9 | Back away and refill |
| Watch | `Rifle_Idle` | 0–319 | 10.6 loop | Watch post or search |
| Patrol | `Rifle_Walk` | 0–39 | 1.3 loop | Walk patrol |
| Advance | `Walk_With_Rifle` | 0–43 | 1.43 loop | Investigate |
| Charge | `Rifle_Run` | 0–20 | 0.67 loop | Chase or reach cover |
| Strafe left | `Strafe_Left` | 0–31 | 1.03 loop | Circle left |
| Strafe right | `Strafe_Right` | 0–43 | 1.2 loop | Circle right |
| Rifle butt | `Rifle_Punch` | 10–56 | 1.35 | 0.62 s · stock · 13 heavy |
| Haymaker | `Right_Hook` | 0–24 | 0.95 | 0.38 s · right hand · 12 heavy |
| Jab | `Lead_Jab` | 2–22 | 0.62 | 0.3 s · left hand · 8 light |
| Elbow | `Elbow_Punch` | 8–34 | 0.88 | 0.38 s · right forearm · 10 light |
| Gut hook | `Hook` | 14–48 | 0.98 | 0.47 s · left hand · 10 light |
| Front kick | `Kicking` | 20–52 | 1 | 0.54 s · left foot · 11 heavy |
| Headbutt | `Headbutt` | 8–38 | 0.9 | 0.43 s · head · 11 light |
| Guard | `rifle_idle` | Full | 2.13 loop | Spawn or return to guard |
| Run | `rifle_run_forward` | Full | 0.6 loop | Base target return |
| Back | `rifle_run_backward` | Full | 0.6 loop | Evade a learned attack |
| Rise | `pistol_kneel_to_stand` | Full | 0.75 | Get up |
| Headshot | `rifle_death_from_front_headshot` | 8–72 | 1.35 | Head knockdown |
| Kneel | `rifle_idle_crouching` | Full | 2.13 loop | Leg reaction |
| Flinch 1 | `spot_hit` | 1–19 | 0.46 | Light hit, odd |
| Flinch 2 | `gwen_hit` | 1–20 | 0.46 | Light hit, even |
| Stagger | `homemade_hit` | 1–17 | 0.66 | Hard hit or pull |
| Fall | `homemade_die` | 2–41 | 1.12 | Knockdown or launch |
| Stun | `spot_stun` | 0–40 | 1.33 loop | Reel arrival or restraint |

Heavy head hits can trigger Headshot. A leg hit makes Henry kneel. Ordinary hits alternate flinches, and a strong body hit or web pull uses Stagger. Launches and knockdowns use Fall. A hit on a falling body can lift it again. The fall slows in the air, then a surviving henchman lies briefly and plays Rise. Stun holds a pulled or restrained opponent. A defeated opponent stays down.

## Implementation history and ownership

| Milestone | What shipped on this branch |
|---|---|
| `314e7aa` | Training site, directional attacks, web interactions and Barrage. |
| `94697e2`, `9e5210c`, `e047885`, `b96c166` | Supplied model library, Henry rig, bone-based contacts, web attachments and separate baked runtime assets. |
| `a35ac6e` | Charged and positional strikes, stamina, aerial web casts and cooldowns. |
| `e6ff920`, merged in `5c4a02e` | Enemy perception, squad coordination, rifle, brawling, reactions, hero health, wounds and restart. |
| `62b76f2` | Eight double-tap dodges, movement, exposed recovery and a timed evade window. |
| `896f5da` | Faster charge and recovery, persistent move rotations, 29 additional sources, 11 multi-contact attacks, moving-shot targeting, web attachment and line follow-ups. |

- [Training](game/combat/training.gd) handles inputs, targeting, buffered requests, animation clocks, contacts, web states and encounters. [Display](game/combat/display.gd) draws the encounter HUD. [Playtest](game/playtest.gd) connects the arena, warm-up, input forwarding and danger indicator.
- [Moves](game/combat/moves.gd), [rhythm](game/combat/rhythm.gd), [dodge](game/combat/dodge.gd) and [player health](game/combat/player_health.gd) control hero choices and outcomes. [Motion fitting](game/venom_motion.gd) maps neutral bone tracks to the active suit. [Traversal](game/traversal.gd) provides positioning and gives combat poses priority while preserving the swing solver.
- [Target](game/combat/target.gd) and [hitboxes](game/combat/hitbox.gd) own animated body parts, web marks and reactions. [Henchman](game/combat/henchman.gd), [squad](game/combat/squad.gd) and [navigation](game/combat/nav.gd) control decisions, roles, projectiles and roof routes.
- [Source credits](game/combat/SOURCES.txt), [raw model index](combat-clips/INDEX.md) and [bakers](tools/combat/) document provenance. The game uses fitted banks and keeps raw GLBs outside the web pack. Check the Henry and Mixamo redistribution terms before public release.

## Verification

From the repository root, use a Godot 4 debug or editor executable for the first two checks. The web build uses the supplied runtime.

```sh
godot --headless --fixed-fps 60 --path game --script "$PWD/tools/combat_test.gd"
godot --headless --fixed-fps 60 --path game --script "$PWD/tools/henchman_test.gd"
python3 tools/build.py
python3 tools/check.py
node tools/serve.mjs
```

The combat test checks charge boundaries, stamina, distinct sources, rotation coverage, both mirror states, every contact frame against a posed Henry, out-of-range misses, web marks and dodges. The henchman test checks decisions, firing, contacts, reactions, learning and group behavior. An aligned pose test establishes reach. It cannot tell you how a combo feels against a moving player or how often it lands.

For a live check, try the four neutral openers on a fresh session, then A and D, W, and S plus R. Check that a missed first blow can lead into another contact. Run sideways while tapping T, then try the same shot during a swing. Test cover, both line directions, a late dodge, repeated inputs, a crew reset, a death and a return to the roof. Use key 4 to distinguish a missed limb from an AI evade.

### Recorded playtest for this pass

Chrome ran the fall opening and locker at a 3024 × 1964 drawing buffer and 1.0 internal scale. A separate diagnostic pack positioned the hero and held the crew in guard for repeatable input checks. The clean export contains no test controls.

| Exercise | Observed result |
|---|---|
| Neutral R from about 2 m on Easy | Cross landed once, Body one-two twice, Drive hook twice and Flurry four times. |
| Neutral R on Hard | Medium, heavy and full landed 2, 2 and 4 hits respectively. |
| Direction followed by R | A plus medium landed two mirrored hooks. S plus heavy landed three kicks. |
| Moving T, roughly 20 m/s across the roof | Eight shots at four camera pitches across both modes marked the selected enemy. |
| T while attached to a swing | Six shots at three press timings against the two targets marked the intended opponent after the aim grace change. |
| Hold T then medium R | The light pull and the heavy zip each landed two melee hits. |
| Airborne cast from about 19 m | Both highlighted shots marked the opponent. A third shot outside the selection missed. |

These are short controlled checks. An active opponent can interrupt, evade, block the lane or move out of range. The live crew was also exercised separately. Individual suit and clip combinations have not all been reviewed visually.
