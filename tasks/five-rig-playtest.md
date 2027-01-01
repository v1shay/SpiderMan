# Rooftop animation playtests

[Play mixed combat](http://localhost:8898/?native=1&fps=auto&intro=fall). Press Enter in the locker and follow the aqua Combat Training marker. For the 360° volley, press **5** until there are four opponents. Get between them on the ground with the mechanical arms ready, then press **U**. I26 requires two eligible opponents within 8 m separated by at least 75.5° around the player. U only fires I26. The 30-second cooldown begins when the volley starts.

In the five individual trials, press Enter in the locker. **3** goes to the training roof in these trials and resets the current fight on the roof. **6** toggles the checklist. **8 / 9** select a row. **7** previews the whole clip between actions, with enemy combat suspended during the solo preview. Release movement to stay in preview. A filled square means playback was observed. A gold dot requires a live hit. Crew resets preserve progress and reloading the page clears it.

Select an attack and perform its listed input. Selection gives that take priority only in a compatible situation. Core actions, launchers, throws, defensive moves and fallback attacks remain available. The five names identify source rigs. Your equipped playable suit stays on. Use **5** for a bigger crew, **2** for weights, **1** for difficulty and **4** for hitboxes.

Tap R below 120 ms, release Medium at 120–299 ms, Heavy at 300–499 ms and Full at 500 ms or more. For rising charged attacks, begin charging before jumping. Release movement keys before a neutral follow-up. T has a 220 ms hold threshold. A manual R takes priority over the automatic reel.

## Scope and evidence

All 62 remaining entries from the five trials have roles in mixed combat. The second review cut B19, B03, H11, H12, P14 and P17 from the game and trials. The web review cut P22 and the short Vaulting fist. H21 remains intact. P12 ends at 3.133 s, two frames after its last heel strike. The [manifest](animation-handoff.json) preserves each amended decision under original_review. The idle review cut H35 and H36. The remaining 59 entries stay out of the new bank. Original videos and rigs stay outside the build. Existing uses of previously fitted sources continue. See [the original decisions](animation-handoff.md) for exact raw names, SHA-256 digests and review film timestamps.

**Contact** gives authored seconds from clip start, including every scheduled beat. The two observed columns give actual successful events in the controller fixture at each physics rate. I26 plays the complete take in the existing 2.24 s ultimate window. Missed windows remain misses. A dash means no damage event in that fixture. GS01 has a 0.36 s cast at 2.4× speed and its observed times include projectile flight. The group fixture checks release and damage on two people separately. The I31 pose, dodges, transitions and reactions have no outgoing damage. Each trial also runs every preview without damage.

- [Swing kick checks](../tools/swing_kick_test.gd) cover held swing in mixed combat. Hold Shift + left mouse or Q while over the deck near a standing opponent. Release between kicks to cycle H16, H18 and H20. Try an approach from above and a target behind cover.
- [Trial inputs and runtime contacts](../tools/review_trial_test.gd) use a fitted striker with a stationary opponent. [Web geometry](../tools/review_web_test.gd), [switch kick](../tools/review_h_test.gd), [groups](../tools/review_people_test.gd), [Ghost-Spider](../tools/review_gs_test.gd) and [mechanical arms](../tools/iron_arms_test.gd) have separate collision and interruption checks.
- Walk continuously with WASD in the city and near an opponent. The same gait should continue through each walk. Hold Shift to run near the opponent, then release Shift and tap R. G26, B20, H38 and H04 rotate during combat runs.
- For the mixed arm rotation, release movement and start within 1.75 m of a standing opponent with the kit ready. Check 12 fresh starts per tier. Expect 4 Light thrusts, 8 Medium arm attacks and 9 arm opportunities each for Heavy and Full. Let Full openers connect so the reserved arms can deploy. Repeat Heavy for a second cycle to see I22 and I28 trade places on successive slam selections.
- [Mixed gameplay checks](../tools/mixed_review_test.gd) exercise the new rotation, movement, landing recoveries, crew clears and the U ultimate. The I26 observed columns combine cast times across four guards and the final claw hit in a separate close-range setup. Six successful web attachments deal 48 damage per guard. The claw can add 8 damage on a real sweep. The same tests cover walls, interrupted sequences, a lost target, unequipped arms and a kit change.
- [Iron hand checks](../tools/combat/iron_hands_test.gd) compare the fitted striker to the S05 skin across all 17 clips. The bake now uses knuckle geometry for the palms, fits 30 finger tracks and preserves the authored sample grid. Mean palm error across 1,632 samples was below 0.001° in normal playback and 0.89° mirrored. This measures joint directions on the fixture. Other suit proportions can differ.
- [Iron measurements](iron-contact-notes.md) cover six kits. I02 uses 74% deployment to fit the two thrusts. I19 closes at the final sweep and I23 releases at frame 25 before the collision at frame 38. B13 uses the current Collision gate. It spends 50 Focus on a confirmed takedown, with ordinary collision damage to the second person. There is no kill-count requirement.
- The short inputs in mixed combat keep the existing rapid pursuit, slide and shoulder routes. H01 shares Cross jab, H02 keeps its Heavy Intercept alongside a contextual Light use. I11 contains parts of I14 and I15, I12 overlaps I16–I18, I13 and I23 overlap, I22 and I28 overlap, H25 overlaps H16 and H15, and P12 contains sections of P19 and P14. These counts describe source entries.
- [Five controlled rooftop captures from the first review](</Users/vidit/Movies/Sketchfab Reviews/Rooftop checks/Five rooftop tests.mp4>) show I02, H20, B11, P12 and GS01 at 1× and 0.5×. Native Godot, 1280×720, 60 Hz fixed simulation, 30 fps video. The capture uses nearby city tiles and a disarmed opponent. P12's first contact lands before the opponent interrupts the follow-up. Camera and hit slow motion are in-game. No browser streaming or audio in this reel.
- Earlier browser spot check on the Iron link, Easy and Hard, 2,134 × 1,334 canvas at 100% scale. A short 74-interval requestAnimationFrame sample averaged 20.27 ms, p95 25.1 ms and worst 58.4 ms. These callback gaps do not measure GPU time or sustained performance.

All five sources credit Kabiidev under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The edits fit the body and four arm tracks to playable skeletons, delegate travel to collision physics and synchronize wrists, releases and contact windows. [Shipped credits](../engine/resources/ATTRIBUTION.txt).

## Brand New Day

[Play Brand New Day](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall&combat=brand) · [Source](https://sketchfab.com/3d-models/spider-man-brand-new-day-mff-ae006607e5f748359fc532634b2c61cf) · [Original review](</Users/vidit/Movies/Sketchfab Reviews/Brand New Day - All 20 Takes.mp4>)

| ID | Status | Input or use | Contact (s) | 60 Hz (s) | 120 Hz (s) |
|---|---|---|---|---|---|
| B01 | Use | Opening one-two · Tap R | 0.1, 0.3 | 0.1, 0.3 | 0.092, 0.292 |
| B02 | Use | Turning kick · Medium R | 0.333 | 0.3 | 0.3 |
| B10 | Use | Rising side kick · Launch W + R, then Medium R in pursuit | 0.333, 0.767 | 0.317, 0.733 | 0.308, 0.733 |
| B11 | Use | Web scissors · Medium R | 0.7, 1.333 | 0.667, 1.3 | 0.667, 1.3 |
| B12 | Use | Double web slam · Heavy R | 1.2, 1.4, 2.167 | 1.167, 1.383, 2.133 | 1.167, 1.383, 2.133 |
| B13 | Use | Twin web takedown · Automatic Collision, 50 Focus, broken unarmed light + light partner | 3 | Group test | Group test |
| B14 | Use | Aerial web flurry · Jump + full R | 0.133, 0.6, 0.867, 1.133, 1.867, 2.7 | 0.15, 0.567, 0.85, 1.1, 1.833, 2.667 | 0.142, 0.567, 0.85, 1.1, 1.833, 2.667 |
| B15 | Cut | Excluded | — | — | — |
| B04 | Open | Unassigned | — | — | — |
| B09 | Cut | Excluded | — | — | — |
| B19 | Cut | Excluded | — | — | — |
| B20 | Use | Walk · Sprint near a foe | — | — | — |
| B05 | Cut | Excluded | — | — | — |
| B06 | Bank | Reserve only | — | — | — |
| B07 | Use | Collapse · Lethal frontal body blow on the ground | — | — | — |
| B08 | Use | Flinch · Frontal body blow on the ground | — | — | — |
| B17 | Cut | Excluded | — | — | — |
| B16 | Cut | Excluded | — | — | — |
| B18 | Use | Web dive kick · Jump, tap T onto opponent, Full R while airborne | 0.433, 0.533, 1, 1.1, 2.067 | 0.417, 0.533, 0.967, 1.083, 2.033 | 0.408, 0.533, 0.967, 1.075, 2.033 |
| B03 | Cut | Excluded | — | — | — |

## Iron Spider

[Play Iron Spider](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall&combat=iron) · [Source](https://sketchfab.com/3d-models/iron-spider-avengers-infinity-war-99e52e57a8dc4feda750af87b87d2955) · [Original review](</Users/vidit/Movies/Sketchfab Reviews/Iron Spider - All 32 Takes.mp4>)

| ID | Status | Input or use | Contact (s) | 60 Hz (s) | 120 Hz (s) |
|---|---|---|---|---|---|
| I01 | Open | Unassigned | — | — | — |
| I02 | Use | Diagonal arm burst · Heavy R | 0.5, 0.6 | 0.5, 0.6 | 0.492, 0.6 |
| I14 | Use | Rising arm spiral · Full R | 0.2, 0.367, 0.567, 0.667, 1.433 | 0.167, 0.333, 0.55, 0.633, 1.433 | 0.167, 0.333, 0.542, 0.633, 1.425 |
| I15 | Use | Diving hammer · Link heavy R | 0.267 | 0.267 | 0.258 |
| I16 | Use | Left arm thrust · Medium R or mixed Light opener | 0.3 | 0.3 | 0.3 |
| I17 | Use | Right arm thrust · Medium R or mixed Light opener | 0.4 | 0.367 | 0.367 |
| I18 | Use | Closing arm thrust · Medium R | 0.367 | 0.367 | 0.367 |
| I19 | Use | Aerial twin throw · Air Heavy R, two light opponents | 1.867 | Group test | Group test |
| I20 | Open | Unassigned | — | — | — |
| I21 | Use | Crossing arm sweep · Heavy R | 0.467 | 0.45 | 0.442 |
| I22 | Use | Vaulting arm slam · Heavy R | 0.15, 0.4, 0.767, 0.933 | 0.133, 0.367, 0.733, 0.9 | 0.125, 0.367, 0.733, 0.9 |
| I23 | Use | Web collision · Linked Full R, two light opponents | 1.267 | Group test | Group test |
| I25 | Defer | Existing use unchanged | — | — | — |
| I27 | Open | Unassigned | — | — | — |
| I28 | Use | Diving arm slam · Heavy R | 0.183, 0.533, 0.9, 1.067 | 0.167, 0.5, 0.867, 1.033 | 0.158, 0.5, 0.867, 1.033 |
| I04 | Open | Unassigned | — | — | — |
| I10 | Defer | Existing use unchanged | — | — | — |
| I11 | Use | Rising arm combination · Full R | 0.2, 0.367, 0.567, 0.667, 1.433, 1.867 | 0.167, 0.333, 0.55, 0.633, 1.433, 1.917 | 0.167, 0.333, 0.542, 0.633, 1.425, 1.9 |
| I12 | Use | Triple web pull · Full R | 0.3, 0.833, 1.267 | 0.3, 0.8, 1.267 | 0.292, 0.8, 1.267 |
| I13 | Use | Web pull and backflip · Full R | 0.867, 1.4, 1.667 | 0.833, 1.367, 1.633 | 0.833, 1.367, 1.642 |
| I31 | Use | Recovery · After a confirmed Iron knockdown, idle and safe | — | — | — |
| I32 | Open | Unassigned | — | — | — |
| I05 | Bank | Reserve only | — | — | — |
| I06 | Bank | Reserve only | — | — | — |
| I07 | Bank | Reserve only | — | — | — |
| I08 | Bank | Reserve only | — | — | — |
| I09 | Bank | Reserve only | — | — | — |
| I29 | Cut | Excluded | — | — | — |
| I24 | Use | Arm sweep and cartwheel · Heavy R | 0.133, 0.967, 1.133 | 0.1, 0.933, 1.1 | 0.1, 0.933, 1.1 |
| I26 | Use | 360° web volley · U when surrounded | 0.067, 0.467, 0.8, 1.033, 1.733, 2.133, 2.467, 2.733, 2.933, 3.367, 3.667 | 0.05, 0.267, 0.45, 0.583, 0.967, 1.2, 1.383, 1.533, 1.633, 1.883, 2.033 | 0.042, 0.267, 0.45, 0.575, 0.967, 1.192, 1.375, 1.525, 1.633, 1.875, 2.025 |
| I30 | Review | Disputed, inactive | — | — | — |
| I03 | Open | Unassigned | — | — | — |

## Homemade Suit

[Play Homemade Suit](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall&combat=homemade) · [Source](https://sketchfab.com/3d-models/spider-man-homemade-suit-homecoming-5d5ba82cc2194dd49bcc4ec11736c090) · [Original review](</Users/vidit/Movies/Sketchfab Reviews/Homemade Suit - All 38 Takes.mp4>)

| ID | Status | Input or use | Contact (s) | 60 Hz (s) | 120 Hz (s) |
|---|---|---|---|---|---|
| H01 | Use | Cross and jab · Tap R | 0.12, 0.3 | 0.1, 0.3 | 0.1, 0.292 |
| H02 | Use | Turning side kick · Tap R | 0.4 | 0.367 | 0.367 |
| H03 | Use | Hook and axe kick · Heavy R | 0.367, 0.833 | 0.333, 0.8 | 0.333, 0.8 |
| H14 | Use | Flip kick · Air medium R | 0.833 | 0.8 | 0.8 |
| H15 | Use | Plunging combination · Full R | 0.2, 0.64, 0.92, 1.32 | 0.167, 0.617, 0.9, 1.333 | 0.167, 0.608, 0.892, 1.333 |
| H16 | Use | Rising swing kick · Air R | 0.63 | 0.6 | 0.6 |
| H17 | Use | Spring kick · Air medium R | 0.1, 0.4 | 0.067, 0.367 | 0.067, 0.367 |
| H18 | Use | Switch kick · Air R + room | 0.44 | 0.417 | 0.408 |
| H19 | Cut | Excluded | — | — | — |
| H20 | Use | Twin zip kick · Fall + R | 0.6 | 0.567 | 0.567 |
| H21 | Use | Vault and flip · Air medium R | 0.14, 0.44 | 0.117, 0.417 | 0.108, 0.408 |
| H22 | Use | Diving palms · Air medium R | 0.26 | 0.233 | 0.233 |
| H23 | Use | Dive cast · Falling R before H24 | — | — | — |
| H24 | Use | Zip descent · Falling R via H23 | 0.14 | 0.117 | 0.108 |
| H25 | Use | Swing combination · Air full R | 1.08, 1.52, 1.8 | 1.05, 1.5, 1.767 | 1.05, 1.492, 1.767 |
| H26 | Use | Air transition · Air Full R between H25 and H27 | — | — | — |
| H27 | Use | Diving cross · Air Full R after H26 | 0.43, 0.5 | 0.417, 0.5 | 0.408, 0.492 |
| H28 | Use | Crossed web pull · Air heavy R | 1.14, 1.78 | 1.117, 1.75 | 1.108, 1.75 |
| H31 | Defer | Existing use unchanged | — | — | — |
| H32 | Defer | Existing use unchanged | — | — | — |
| H33 | Use | Flip back · Double S, counter exit 1.20 s | — | — | — |
| H04 | Use | Combat jog · Sprint near a foe | — | — | — |
| H10 | Use | Swinging somersault · Air heavy R | 0.58, 1.5 | 0.55, 1.467 | 0.55, 1.467 |
| H11 | Cut | Excluded | — | — | — |
| H12 | Cut | Excluded | — | — | — |
| H13 | Cut | Excluded | — | — | — |
| H37 | Cut | Excluded | — | — | — |
| H38 | Use | Walk · Sprint near a foe | — | — | — |
| H05 | Defer | Existing use unchanged | — | — | — |
| H06 | Defer | Existing use unchanged | — | — | — |
| H07 | Defer | Existing use unchanged | — | — | — |
| H08 | Defer | Existing use unchanged | — | — | — |
| H09 | Defer | Existing use unchanged | — | — | — |
| H34 | Defer | Existing use unchanged | — | — | — |
| H35 | Cut | Removed after idle review | — | — | — |
| H29 | Use | Rolling kicks · Heavy R | 0.967, 1.1 | 0.933, 1.067 | 0.933, 1.067 |
| H30 | Use | Spin chain · Full R | 1.367, 2.233, 2.567, 2.8, 3.1 | 1.333, 2.217, 2.533, 2.767, 3.067 | 1.333, 2.217, 2.533, 2.767, 3.067 |
| H36 | Cut | Removed after idle review | — | — | — |

## Pavitr Prabhakar

[Play Pavitr Prabhakar](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall&combat=pavitr) · [Source](https://sketchfab.com/3d-models/spider-man-pavitr-prabhakar-4c4dab68017c488596bdd39e8eaf383a) · [Original review](</Users/vidit/Movies/Sketchfab Reviews/Pavitr Prabhakar - All 23 Takes.mp4>)

| ID | Status | Input or use | Contact (s) | 60 Hz (s) | 120 Hz (s) |
|---|---|---|---|---|---|
| P01 | Use | Handspring sweep · Heavy R | 0.867, 1.633 | 0.85, 1.6 | 0.85, 1.6 |
| P05 | Use | Aerial web exchange · Air full R | 1.333, 2.533, 2.867, 4.367, 5.333, 5.667 | 1.3, 2.5, 2.833, 4.333, 5.3, 5.633 | 1.3, 2.5, 2.833, 4.333, 5.3, 5.633 |
| P07 | Cut | Excluded | — | — | — |
| P09 | Review | Disputed, inactive | — | — | — |
| P19 | Use | Web draw · Tap T twice | 0.767 | 0.733 | 0.733 |
| P12 | Use | Web draw and split kick · Hold T ≥220 ms, release, press T again | 0.833, 1.967, 2.7, 3.067 | 0.8, 1.933, 2.667, 3.033 | 0.8, 1.933, 2.667, 3.033 |
| P14 | Cut | Excluded | — | — | — |
| P13 | Open | Unassigned | — | — | — |
| P15 | Cut | Excluded | — | — | — |
| P16 | Cut | Excluded | — | — | — |
| P17 | Cut | Excluded | — | — | — |
| P18 | Cut | Excluded | — | — | — |
| P22 | Cut | Excluded | — | — | — |
| P23 | Use | Yo-yo strike · Jump + R | 1.167, 1.4 | 1.133, 1.367 | 1.133, 1.367 |
| P21 | Cut | Excluded | — | — | — |
| P20 | Use | Diving zip kick · Fall + R, then throw an available rifle or loose object on contact | 1.633, 1.733 | 1.617, 1.7, object 2.2 | 1.608, 1.7, object 2.2 |
| P02 | Use | Combat idle · Combo stance | — | — | — |
| P03 | Use | Drop-in recovery after landing, from 0.55 s | — | — | — |
| P04 | Use | Entry recovery after landing, from 2.40 s | — | — | — |
| P06 | Cut | Excluded | — | — | — |
| P10 | Open | Unassigned | — | — | — |
| P11 | Open | Unassigned | — | — | — |
| P08 | Open | Unassigned | — | — | — |

## Ghost-Spider

[Play Ghost-Spider](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall&combat=ghost) · [Source](https://sketchfab.com/3d-models/ghost-spider-marvel-strike-force-98f04943ecec4e71852498f124d12f59) · [Original review](</Users/vidit/Movies/Sketchfab Reviews/Ghost-Spider - All 8 Takes.mp4>)

| ID | Status | Input or use | Contact (s) | 60 Hz (s) | 120 Hz (s) |
|---|---|---|---|---|---|
| GS01 | Use | Wrist shot · Tap T | 0.36 cast | 0.167 | 0.175 |
| GS04 | Cut | Excluded | — | — | — |
| GS02 | Use | Handspring · Double S, counter exit 1.87 s | — | — | — |
| GS03 | Cut | Excluded | — | — | — |
| GS05 | Cut | Excluded | — | — | — |
| GS06 | Open | Unassigned | — | — | — |
| GS07 | Cut | Excluded | — | — | — |
| GS08 | Cut | Excluded | — | — | — |

## Reproduce the checks

Both desktop and mobile packs passed the build check covering 297 region indexes and 88,513 map files. All 30 suites passed at both 60 and 120 Hz. The mixed web build reached the locker at 2,134 × 1,334. The contact checks ran in native Godot. Moving enemies can interrupt long chains, and the fixtures do not cover every suit and device.

After building, use the helper in [AGENTS.md](../AGENTS.md#run-combat-checks) from the project root.

```sh
run_rooftop_checks combat henchman arm_strike rooftop melee_web roof_vent combat_timing special_moves paired_reaction throwable web_exchange impact roof_charge body_spacing reel_blend air_combat wield full_crowd
run_rooftop_checks gwen_actions gwen_context gwen_trial combat/bake_reviewed iron_arms review_gs review_h review_web review_people review_trial mixed_review
# Requires the supplied S05 source in the location recorded in the manifest.
run_rooftop_checks combat/iron_hands
```
