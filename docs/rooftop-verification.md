# Rooftop combat verification

## Web choreography on December 29, 2026

Tested `final-fighting-system-fully-updated` with the [current controls](../COMBAT-MASTERY.md). Both boot packs, 297 region indexes and 88,513 map files passed validation. The desktop pack was 24,822,846 bytes with SHA-256 `4f1afdd45345f9f4d8eef89259907212511e37fd55db45a64ab6638857f5ab84`. Its bytes matched the native capture pack.

### What repeated R does

The [exchange tests](../tools/web_exchange_test.gd) reset the opponents between attempts while keeping the move rotations. Each solo attempt starts 1.25 m away on clear ground. In each group attempt two bystanders enter on opposite sides after the opener. Both 60 and 120 Hz produced the following outcomes.

| Setup | Observed result per rate |
|---|---|
| 20 neutral three-tap attempts | 10 crossings followed by 10 shoulder releases |
| 10 group attempts | 6 releases with both bystanders struck |
| Heavy opponent | The hero crosses outside the opponent and keeps the target for the next tap |
| Unsafe lane or interrupted throw | No crossing over the lip or through a wall, no delayed release after another hit |

The mixed replay uses moving enemies and stages a new approach for each request, alternating between 1.3, 3 and 9 metres. Route A varies R directions and charge. Route B adds T, Space and dodges. A visible automatic strand from the wrist counted once per melee start, including a miss. Manual T and swing lines were excluded. This measures casts. The separate trials above measure completed throws.

| Simulation Hz | A Easy | A Hard | B Easy | B Hard |
|---:|---:|---:|---:|---:|
| 60 | 79 / 107 | 77 / 106 | 72 / 108 | 75 / 106 |
| 120 | 75 / 101 | 82 / 108 | 75 / 108 | 70 / 106 |

Across 850 starts, 605 had visible automatic webs (71.2%). Chest zip punch accounted for 246, double pull for 147, floor restraint for 56 and object restraint for 21. The longer maneuvers were rarer in this replay, with five circles, four slides and one outside kick. Staying on one close target for successive neutral taps is the best way to see the longer sequences.

### Playback and presentation

- All twelve combat suites in the [plan](superpowers/plans/2026-12-29-web-choreography.md) passed with fixed rates of 60 and 120. The new motion and impact tests also set the physics rates explicitly. Two reviewers checked native gameplay frames. The final pass rechecked corrections to the aerial follow-up, landing, heavy follow-up and combo totals.
- A silent 45.67 s native capture ran with 60 Hz physics and 30 recorded frames/s. It used the actual roof, assisted difficulty, disarmed opponents, fixed input times and the gameplay camera. The group sweep staged two stunned bystanders at the second R release. The wall and double-pull examples used briefly stunned targets. The standalone dodge and finisher used a staged kick and preloaded Focus respectively.
- The sweep recorded 5 hits and 50 damage, including 14 per bystander. The double pull dealt 18 each on collision. The wall pin lasted 2 s. W + R then regular and fast R taps reached an earned aerial finish without Space. The normal case lifted the hero 5.73 m and the opponent 5.64 m. The two landings had 1.56 and 1.26 m horizontal separation. No extra attack played after the knockout.
- The local combat clock reached 0.25× on a perfect dodge, 0.18× on throws and 0.10× on finishes. Tight camera angles can still overlap silhouettes or briefly crop a boot during the shoulder arc.
- Chrome opened the fall route, passed the locker and reached gameplay at 1280 × 720 with matching WebGL buffer and 1.0 render scale. A direct Web Audio probe after R started all three buffers at 48 kHz. The fights were recorded in native Godot. A full browser fight, perceived sound balance and sustained browser frame pacing remain unverified.

## Earlier build · Wider web aim and easier aerial follow-ups

Tested December 28, 2026 on `feature/rooftop-combat-redesign`. The [quick guide](../COMBAT-MASTERY.md) covers the inputs. All ten combat suites passed at fixed 60 and 120 fps. Both boot packs, 297 region indexes and 88,513 map files passed validation. The desktop pack was 24,782,674 bytes with SHA-256 `30eccdc73bf6e265779df57be47e28a5c8cc3eced42ac1bcb16508bad8a2abc0`.

- **Manual T aim** gained 35% tolerance. At 20 m, both difficulties accepted an offset of 1.33 times the old tolerance and rejected 1.37 times, standing still and moving at 24 m/s. A shot landed at 45.9 m and a second tap reeled the same opponent. Cover blocked acquisition and 46.1 m was outside range.
- **Air combos** landed 2, 4, 4 and 2 airborne hits in four W + R, Space and repeated R cases at each physics rate. The last case used a heavy opponent. All four directional catch tests released their grips and cleared the throw. S produced one floor bounce.
- **Dodge counters and finishes** triggered at both physics rates. Both lateral dodges countered, including a case with R buffered. Two sequences of alternating Light and Medium strikes per rate earned a finisher starting at zero Focus.
- **Pacing and cues** were checked with rendered rigs on a plain floor. Both lateral counters dealt 22 damage, left the player at 100 HP and slowed combat to 32% speed. The effect lasts 620 ms including the ramps. The base combat rate is 0.78× before tier adjustments. The HUD showed the perfect dodge and T markers over loose props.
- **Automatic R webs** appeared on 622 of 847 melee starts (73.4%). All eight runs cleared 60%. This counts visible automatic casts, including misses. Manual T shots are excluded.

| Physics Hz | R only, Easy | R only, Hard | Mixed, Easy | Mixed, Hard |
|---:|---:|---:|---:|---:|
| 60 | 80 / 105 | 76 / 102 | 80 / 108 | 75 / 106 |
| 120 | 83 / 108 | 78 / 102 | 77 / 110 | 73 / 106 |

The combat runs used native Godot with the exported desktop pack and city collision. A full browser fight and sustained browser frame pacing remain unverified.

## Automatic counters and earned finishes

This section records the earlier build before the aim, pacing and launch changes above.

Tested December 28, 2026 on `feature/rooftop-combat-redesign`. Use the [quick guide](../COMBAT-MASTERY.md) for current inputs. Both web boot packs, 297 region indexes and 88,513 map files passed validation. The desktop pack was 24,777,266 bytes, up 808,000 bytes from the previous build. Its SHA-256 was `8f0531ea79f3993dff2c121c273fb4e1ccb962368824a9ab184b7e13159a6449`.

The [reaction credits](../game/combat/SOURCES.txt) were expanded after the gameplay runs. Comparing all 632 entries in each rebuilt pack confirmed that only the credits changed. The updated desktop pack is 24,777,762 bytes with SHA-256 `b82cbf2a9a1c08788013beb1d27af6341a6af8665b421de88aa0f2b737b93440`.

**Automatic melee webs appeared on 610 of 831 starts (73.4%).** Every run cleared 60%. Route A uses R alone. Route B includes manual T branches, launch pursuit and evades. The replays used the exported desktop pack, city collision across 49 cells, a moving crew of three and the equipped Gunmetal kit. Each melee start counts once including misses and interruptions. A visible automatic strand counts even if it misses. Manual T, swing lines and safety catches earn no credit.

| Physics Hz | Route | Visible webs / starts | Share | Attached | Starts with contact |
|---:|---|---:|---:|---:|---:|
| 60 | A Easy | 81 / 100 | 81.0% | 80 | 86 |
| 60 | A Hard | 67 / 105 | 63.8% | 67 | 65 |
| 60 | B Easy | 81 / 110 | 73.6% | 81 | 93 |
| 60 | B Hard | 81 / 109 | 74.3% | 78 | 89 |
| 120 | A Easy | 80 / 102 | 78.4% | 76 | 86 |
| 120 | A Hard | 75 / 100 | 75.0% | 74 | 83 |
| 120 | B Easy | 70 / 100 | 70.0% | 68 | 79 |
| 120 | B Hard | 75 / 105 | 71.4% | 73 | 83 |

### Contact and movement checks

- **Pacing and poses.** All ten [combat suites](../FIGHTING-SYSTEM.md#verification) passed at fixed 60 and 120 fps. The timing fixtures separately set physics rates. The [span review](../tasks/rooftop-animations.md) covers 26 extended actions. Body one-two now finishes all 540 ms of fitted motion even on an automatic follow-up. The special suite checked 240 sweeps and 64 dodge transitions. The six arm kits passed 20,768 samples with zero measured tip error.
- **Rendered samples.** On a plain test floor at 60 Hz, R alone produced visible webs for 16 ticks on Cross jab and 34 on Drive. A double-tap against Front kick produced Cartwheel into Slip counter on the left and Side spring into Pivot counter on the right. Each landed one hit for 22 damage, left the player at 100 HP and reached 0.55× combat time.
- **Earned finishes.** Takedown, disarm at both weights and heavy guard break each confirmed at both rates and took Focus from 80 to 30. Q and left mouse each started a swing. The rooftop suite also interrupted the heavy sequence between contacts and verified no late damage or Focus debit.
- **Paired reactions.** The [source audit](../tools/combat/reaction_pairs.json) covers 146 Studio victim entries across 109 families. Of those entries, 74 remained unresolved, 64 were unavailable and 8 were rejected. No original pair had verifiable matching source, rig and timing data. The playable map uses 71 locally fitted variants for 123 outgoing and eight incoming beats. All 262 mirrored and unmirrored test events selected their mapped responses. The worst grip gap in the isolated hold fixture was 0.47 mm. Outside hits on either participant broke the hold or finisher and played the new injury.
- **Props.** Tests covered aiming at a rifle versus its owner, interruption during aim and reload, throwing at another fighter, moving targets, cover, missed throws, F carry conflicts and streamed object cleanup. The rendered encounter spawned three loose objects.
- **Traversal.** The first assisted swing stayed on the roof and a deliberate second swing could leave at both rates. The deck and air above it had zero vent lift. The control vent still worked. At 120 Hz each directional aerial interception held for 17 ticks. The slam produced one bounce. A launch without Space left the player grounded.
- **Edge rescues.** Successful knockoffs passed all seven rescue scenarios at each rate, including simultaneous catches and interruption. The initial 120 Hz right-edge attempt never reached a knockoff. With the web random seed fixed at 13007 a Gut hook took 10 HP and interrupted Wire boots at 142 ms. With seed 1 the web stunned the attacker, the kick landed and the safety catch ran. Both outcomes preserve the opponent’s ability to interrupt.

### Scope and limits

Chrome’s fullscreen size check timed out before navigation. A separate headless Chrome run loaded the fall opening, reached the locker, entered gameplay and moved for four seconds. It reported 122 live tiles, a 1440 × 900 viewport, canvas, WebGL drawing buffer and world, render scale 1, and no captured errors. Rooftop combat used native Godot 4.7 with the exported desktop pack. There was no continuous browser fight or sustained browser frame pacing measurement. The reference rig showed a 6.96 cm contact shift on Rising kick after fitting. The older Flash punch crouch still places one foot joint about 11 cm below the fixture floor. No production or old-branch changes were made.

## Historical results before automatic dodge counters

The following results describe earlier builds. H and the manual finisher prompts below are retired.

Tested December 28, 2026 on `feature/rooftop-combat-redesign`, gameplay commit `906b683`. The [quick guide](../COMBAT-MASTERY.md) gives the route from the locker. The previous showcase and its repeated charge levels belong to `feature/nyc-combat-training` at `64abee0`.

**Automatic webs appeared on 327 of 439 melee starts (74.5%).** Each route cleared the requested 60% independently. The first assisted swing landed on the roof in all 48 trials. The second deliberate outward swing left the platform at both physics rates. The deck vent produced no launch, lift or boost cue.

## Quick taps and visibility

The December 28 follow-up at `19ee210` includes the parry fix at `4313ab5`. All six suites, the four movement and combat routes below, the edge and aerial replays and the packed finisher checks passed again. The rebuilt desktop pack has 23,969,266 bytes and SHA-256 `e6636ad16e9186a621fd3d2525b2c3a206ce2222061f823d14b7efe6fa85048f`.

- **H tap.** Start 1.32 m from an opponent on the deck. During Front kick, tap H for 50 ms as the attack passes 390 ms of clip time. At 60 Hz on Easy, contact followed the press by six ticks. Before the fix the kick took 11 HP. After the fix the player kept 100 HP, earned 20 Focus and stunned the attacker. Tapping R landed Turning palm for 15 damage. At both 60 and 120 Hz on Easy and Hard the quick tap parried. An earlier press at 140 ms of clip time blocked when held and took damage when released after 50 ms.
- **R alone.** The rendered close Cross jab with a chest zip showed a strand for 16 ticks at 60 Hz, up from five. The wrist arc and attached patch remained visible at impact. A separate check staged six 60 ms R taps apiece at gaps of 1.32, 2.4 and 5 m against an active opponent. At each physics rate 15 of 18 starts drew webs. Geometry was present for 15–28 ticks at 60 Hz and 32–57 ticks at 120 Hz on those casts. The four longer routes below retained their original totals.
- **Scope.** These follow-up checks used native Godot with the exported desktop pack, city collision, animated rigs and combat HUD. Rendered samples use a plain test floor for visibility. The browser startup measurements at the end of this report belong to the earlier build. Browser combat feel remains unmeasured.

## Web use against a moving crew

The native Godot 4.7 replay loaded the exported desktop pack, 49 cells of city collision, actual navigation, the equipped Gunmetal kit and three active opponents. It used seed 13007 and 60 physics ticks per second. The player started each independent request facing an opponent on supported ground. Opponents pursued, attacked and reacted throughout. Only the setup between requests repositioned the player. Crews were replaced after losses, with motion history retained.

| Route | Visible automatic webs / melee starts | Share | Attached | Starts with contact | Canceled starts | Automatic steps with contact / started |
|---|---:|---:|---:|---:|---:|---:|
| A Easy | 89 / 111 | 80.2% | 88 | 97 | 9 | 34 / 38 |
| A Hard | 81 / 111 | 73.0% | 79 | 83 | 9 | 23 / 24 |
| B Easy | 81 / 111 | 73.0% | 81 | 91 | 15 | 23 / 25 |
| B Hard | 76 / 106 | 71.7% | 75 | 75 | 18 | 9 / 14 |

- **Route A** repeats R holds of 60, 180, 350, 60, 60, 500, 180, 350, 60 and 550 ms. Cycle neutral, W, D, S, A and distances of 1.3, 3 and 9 m.
- **Route B** adds T–R, R–R–T, a Space follow attempt and a directional evade per ten base requests. Each run finishes the block that reaches at least 100 starts. The replay advances physics to the nearest tick and keeps the requested input timestamps.
- **Counting** uses the first beat of each striking animation, including misses, arm attacks, automatic steps, 16 T-directed strikes and interrupted moves. Multiple contacts count once. Of 388 R presses, 50 never started a strike. The remaining 338 starts plus 101 automatic steps give 439. No duplicate charge or contact without an active strike was recorded.
- **Visibility** requires a visible melee strand with a real target, endpoints at least 1 cm apart and a start within 30 cm of either animated wrist. Two strands count once. Manual T lines, swing lines, rescues and Barrage earn no credit. This checks scene geometry, without measuring how long a player notices the line.
- **Misses** include four visible casts that failed to attach. Another 17 selections had no qualifying visible release. Of the other starts, 49 lacked a target, 30 had no automatic selection and 16 were T-directed. A total of 93 starts had no melee contact. Cancellation and contact can overlap when a later beat is interrupted.

The baseline at `c899add`, with gameplay unchanged from `64abee0`, recorded zero automatic webs over 407 starts. The final runs observed 200 chest zips, 56 reel kicks, 40 double pulls, 13 wrist interrupts, 10 trips, seven twin-line drives and one launch and drag. The 9 m approaches favor zips. Pendulum kicks, orbit strikes and wall restraints were verified separately under controlled conditions. The [web tests](../tools/melee_web_test.gd) exercise all ten techniques, including deliberately staged attacks and obstacles. With stable practice partners the four 100-start tests recorded 80, 75, 80 and 81 attachments respectively for straight Easy, mixed Easy, straight Hard and mixed Hard.

## Variety and links

The [inventory](../tasks/rooftop-animations.md#attack-inventory) contains 84 ordinary moves, 17 with multiple contacts. All 75 body sources belong to exactly one standalone tier. Light, Medium and Heavy own 27, 24 and 24 sources respectively. Mirroring, alternate cuts, suit changes and the two arm patterns add no new body sources. No new clips were imported.

| Route | Body sources | Named cuts | Mirrored starts | Full openers reaching a second attack |
|---|---:|---:|---:|---:|
| A Easy | 40 | 45 | 6 | 11 / 14 |
| A Hard | 52 | 56 | 5 | 9 / 14 |
| B Easy | 52 | 55 | 8 | 10 / 14 |
| B Hard | 48 | 52 | 2 | 8 / 12 |

Full starts a route on release. Of 54 Full openers, 38 reached a second attack and 33 of those second attacks registered contact. Interruptions, misses and changes in target position can end a route early. Controlled tests confirmed every contact in three zip routes and two trip routes. The 1,800-draw selector check covered all 84 names with no adjacent source repeat. In the moving encounter two adjacent pairs shared a source, both on B Easy as a mirrored Full opener followed a Light attack. Contextual moves and combos can reuse a source. There is no fixed time before a repeat.

A native window with the production camera, rigs and collision used a plain test floor in place of city art. Reviewed frames showed Straight → Uppercut → Flip kick at two ranges, Rolling chop switching opponents for Side kick, Spring kick → Flip kick and a jump cutting off a Full Cross jab. The review sampled transitions. It did not cover every move on every suit.

## Movement and contacts

- **Opening movement.** At 60 and 120 Hz, hold Q for 450 ms facing out from the marker, raised center and six points near the lip. Start at 0, 2.15 or 8 m/s. Baseline landings on the roof were 5/48. The new result was 48/48. Quick and charged jumps landed at both rates. The second outward release escaped and the next catch used normal propulsion. Higher incoming momentum can still carry the player off.
- **Vents.** Test grounded and airborne starts at the rooftop outlet and three outside outlets at both rates. The training outlet stayed inactive. The two grounded control vents launched normally. All three outside outlets retained airborne lift. The [vent suite](../tools/roof_vent_test.gd) also checks draft entry and neighboring spillover.
- **Arms and grapples.** Six kits × two patterns produced 18,924 physics samples with maximum tip error 0. Arm opportunities fell on slots 2, 5, 7, 10 and 12. At 3 m, T–T followed by R held for 180 or 500 ms retained the moving target and landed Reel catch for both weights at both tick rates, eight of eight. A close T tap moved a light opponent 1.001 m and a heavy 0.276 m over 250 ms in the henchman fixture.
- **Air and ring-outs.** Space followed a launch at 350 ms. With no Space press the player stayed down. The forward redirect connected at both rates. Left and right throws and one 4 m/s floor bounce passed at 120 Hz. The edge replay covered two sides, live and lethal hits, simultaneous falls and a busy player. Both falling enemies were arrested on frame 28 at 60 Hz and frame 56 at 120 Hz. The five-second hang, reset, departure, death and seven-second rematch released the expected actors and lines.
- **Defense and finishes.** The [rooftop suite](../tools/rooftop_test.gd) checks guard, parry, recovery, steering, interrupted attacks and manual branches. Four packed finisher cases started with earned state seeded at 80 Focus, with armed and unarmed opponents of both weights. Each spent 50 on confirmation, required one or two hits, restored the camera and triggered no swing. Q alone and left mouse still started swings. The packed check covered takedown, disarm and guard break.

## Mechanical arm reference review

In [Kabiidev’s Sketchfab viewer](https://sketchfab.com/3d-models/iron-spider-avengers-infinity-war-99e52e57a8dc4feda750af87b87d2955), the `hero_spiderman01_S05` takes show three distinct uses of the four arms. These are visual observations. The installed kit tracks are unchanged.

| Viewer take | Observed movement | How it compares with the installed kit |
|---|---|---|
| `atk-01` | The arms trail the torso turn at different heights. | The current kit moves the chains on shared key times. Staggering their recovery would let the torso lead the turn. |
| `skill02-03` | The tips cross in front, open wide and fold into a crouch. | Arm cross opens before it converges. Its recovery could reopen wider after contact. |
| `skill01-02` | The tips spread low to brace the landing. | Arm smash drives down from overhead. A landing brace would need a separate recovery pose and no additional hit. |

## Reproduction and limits

Follow the [build and six Godot commands](../FIGHTING-SYSTEM.md#verification). All six suites exited successfully with zero failures. The build checked both boot packs, 297 region indexes and 88,513 map files. The desktop pack was 23,963,074 bytes with SHA-256 `35716381ad0a2dd54091f547fda23b288154f2559f6bd915abceafa3e4c0773e`. In isolated copies, adding Cross jab to Medium triggered the overlap check and disabling automatic web starts failed all four web thresholds.

To repeat the browser startup check with Playwright and Chrome installed, start the server and run the following in a second terminal.

```sh
python3 tools/smoke.py http://127.0.0.1:8898 fall
```

The stock fullscreen session closed before completing. The display reserved 37 px vertically and the script permits 30. A retry with an adjusted viewport check closed while waiting for the locker. A temporary headless Chrome run completed the fall opening, locker, Enter handoff and four seconds of movement with 122 city tiles. The 1512 × 982 viewport at device pixel ratio 2 produced matching 3024 × 1964 canvas, WebGL and world buffers at scale 1. Locker appeared at 20.714 s and gameplay at 21.856 s. Across 251 gameplay callback intervals, the 95th percentile was 24.1 ms and the maximum was 58.3 ms.

These are startup measurements. Sustained browser frame rate, input latency and live browser combat feel remain unmeasured. The packed measurements used temporary local replay tools outside the repository. The checked-in suites reproduce individual mechanics and controlled thresholds. The route descriptions above give the input mix for a manual comparison.
