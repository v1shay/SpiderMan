# Combat animation handoff · Five reviewed rigs

**30 December 2026 · Citywide rooftop combat · 121 source entries**

## Playtest update

The [mixed game decisions](five-rig-playtest.md) and [manifest](animation-handoff.json) supersede the original review below. The playtest removed B19, B03, H11, H12, P14 and P17, promoted all other Keep entries and moved I26 to the surrounded U ultimate. The tables below preserve the first review.

## Playtest update

The [mixed game decisions](five-rig-playtest.md) and [manifest](animation-handoff.json) supersede the original review below. The playtest removed B19, B03, H11, H12, P14 and P17, promoted all other Keep entries and moved I26 to the surrounded U ultimate. The tables below preserve the first review.

## Start here in the next chat

> Implement the reviewed animation selections below on our existing playable models. Read the current project AGENTS.md and check the working tree first. Preserve the current fighting system, controls, Gwen additions and fitted moves. Use the supplied GLBs for motion and the five MP4s for visual reference. Start with the four-arm retarget and an airborne web combo so the two hardest paths work end to end. Then cover the remaining selections and report results by review ID. Keep unassigned, deferred and disputed takes outside new rotation. Do not delete source material or publish anything.

Project root is `/Users/vidit/Desktop/SpiderMan`. The branch at review was `final-fighting-system-fully-updated`, based on `fe335f6`. Run `git status -sb` and `git diff --stat` again. There were live, uncommitted Gwen changes including `game/combat/gwen.res`, `gwen_context.gd`, `tools/combat/bake_gwen.gd`, shared combat files and tests. Check their current state. Preserve them, including untracked work. This document records decisions only.

[Brand New Day](#brand-new-day) · [Iron Spider](#iron-spider) · [Homemade Suit](#homemade-suit) · [Pavitr Prabhakar](#pavitr-prabhakar) · [Ghost-Spider](#ghost-spider) · [Engineering notes](#engineering-notes) · [Verification](#verification)

The [machine-readable manifest](animation-handoff.json) contains exact case-sensitive names, zero-based GLB indices, durations, source paths and hashes, video frames and decisions. The Markdown tables contain every decision independently. Use the [review index](</Users/vidit/Movies/Sketchfab Reviews/Take index.txt>) for navigation only. Its original note that decisions are open predates this review.

## What the player should feel

- **Keep the existing combat variety.** Choose new actions by target, trajectory, charge, range, available room and the preceding move. Preserve existing fitted strikes, follow-through, reactions and Gwen routes. Maintain the existing camera, impact sounds, shake, hitstop, slow motion and small dodge cue. No expanding shockwave circles.
- **Homemade Suit is the first choice for aerial web combat.** H16 and H18 are swing kicks with a position switch on H18. H20 and the H21–H28 group cover zips, airborne transitions and returns to the ground. Mix in B10–B12, B14, B18, I19 and Pavitr where their actions fit better. Avoid replaying the same motion under different names.
- **Webs must visibly do the work.** Find the actual cast, attachment, tension, pull, swing and release moments in each take. Start the strand at the animated wrist and keep its endpoint on the moving target, held prop or valid swing anchor. P19 pulls the target toward the player. P20 takes the player to the opponent. Make the web visible on B11, B12’s ending, B14, B18, I12, I26, the H swing and zip family, P05, P12, P14, P19, P20, P22, P23 and GS01 wherever the motion calls for it. Never damage through a missed or severed line.
- **Use all four existing mechanical arms.** Retarget Iron Spider’s authored body and independent arm motion across the player’s equipped arm kits and suit models. Retain the cadence of occasional R attacks. Keep the actual kit geometry, mounting, materials, cleanup and dash behavior.
- **Replace choreographed debris with opponents** for B13 and I19. I23 prefers people and may also use real debris. Check reach, clearance, mass, collision and each participant’s state. A multi-person beat needs enough valid people. If it cannot run, select a compatible existing action. End all ownership and web lines on interruption.
- **Choose reactions by the hit.** Favor contact location, incoming direction, force, standing or airborne state and outcome before variation. Distinguish a flinch from a defeat. Use the existing paired reactions when they fit better. Preserve dialogue for later systems.

## How to read the decisions

| Status | Count | Meaning |
|---|---:|---|
| Use | 51 | Fit to the assigned role. Includes four inferred links in the approved Homemade aerial group. |
| Keep | 20 | Retain for a suitable use. Do not invent a tier or force the take into ordinary R rotation. |
| Bank | 6 | Save for future dialogue or the specified conditional reaction. |
| Defer | 10 | No new integration in this pass. Preserve existing uses. |
| Cut | 20 | Exclude this take from the new selection. Keep source GLBs, review videos and existing fitted moves intact. |
| Open | 12 | No individual decision. Leave unassigned. |
| Review | 2 | Conflicting directions. Preserve and leave inactive pending clarification. |

A `~` beside a status marks an interpretation of group feedback or an unclear spoken ID. It appears as `inferred: true` in JSON. A role like “Medium or Heavy” leaves the precise tier open. The four inferred uses are H21, H22, H23 and H26. Their individual contact windows need measurement.

**Explicit cuts** — B05, B09, B15, B16, B17 · I29 · H13, H19, H37 · P06, P07, P15, P16, P18, P21 · GS03, GS04, GS05, GS07, GS08.

**Corrections and limits**

- Keep I21. The deletion was corrected to I29. Keep P19 after the explicit reversal. P09 was first cut and then mentioned as a possible alternative. I30 received both “fade” and praise. Leave P09 and I30 unresolved. GS06 was never assigned.
- B13 is a group finisher involving people. The phrase about multiple kills did not establish whether several prior defeats are required or several enemies should fall together. Avoid a new kill-count gate without clarification.
- B18 is a Full combo ender after jump and an airborne T action. The exact T gesture was unspecified. For P12 and P14 the user specifically wants **hold T, then press T again**. Keep those intents distinct.
- “Combo finisher” means the closing action of a chain unless the context explicitly calls for a takedown. Preserve automatic 50-Focus finisher criteria. Do not make every chain end lethal or add an ultimate system because a take is named Ultimate.
- I08 is inferred from the playback order immediately before I09. The general instruction to skip Iron Spider idle dances has explicit exceptions for I11, I12, I13 and I31. H05–H09 and H34 are deferred with the Homemade dialogue/reactions group.

## Source lookup

Originals are in [the supplied folder](</Users/vidit/Downloads/Sketchfab - 5 originals>) with the [original index](</Users/vidit/Downloads/Sketchfab - 5 originals/Source index.txt>). All five models credit [Kabiidev](https://sketchfab.com/kabiidev) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Preserve author, source URLs, license and a description of edits in `game/combat/SOURCES.txt` and shipped credits when adding derived assets.

Rows follow **video playback order** within each film. The digits are the one-based ordinal in the original GLB. For example, GS02 is the second GLB animation and the third take shown. Read `animations[int(digits) - 1]` and verify its exact name. IDs are local to these five reviews. Keep them separate from combat library IDs, Gwen’s G series, Motion Studio N IDs and CDN row numbers. Original and replay times are film positions in minutes and seconds. Length is the unedited source duration, including zero for static poses. The review uses two angles at 30 fps and 0.5× replays. Use source key times for contact, since the films contain lead-in and end holds.

## Brand New Day

[Watch all 20 entries](</Users/vidit/Movies/Sketchfab Reviews/Brand New Day - All 20 Takes.mp4>) · [Sketchfab listing](https://sketchfab.com/3d-models/spider-man-brand-new-day-mff-ae006607e5f748359fc532634b2c61cf) · [Open the original GLB](</Users/vidit/Downloads/Sketchfab - 5 originals/spider-man-brand-new-day-mff-20261230-010150-693602.glb>)

- Source file `/Users/vidit/Downloads/Sketchfab - 5 originals/spider-man-brand-new-day-mff-20261230-010150-693602.glb`
- Rig `hero_spiderman01_S12_02` · 133 skin joints
- SHA-256 `cf1f24bfac38b0a8f00e182806472235e0493f89eafffe024d2c9d9ec990e980`
- [Aligned preview copy](</Users/vidit/Movies/Sketchfab Reviews/.work/B/aligned.glb>) with the original animation channels

| ID | Exact GLB take | Length | 1× / 0.5× | Decision | Intended use |
|---|---|---:|---|---|---|
| **B01** | `Armature\|hero_spiderman01_S12@atk-01` | 0.467 s | 00:00.00 / 00:00.97 | Keep ~ | Opening attacks praised together. Retain as a candidate without assigning a charge tier. |
| **B02** | `Armature\|hero_spiderman01_S12@atk-02` | 0.800 s | 00:02.43 / 00:03.73 | Keep ~ | Same opening approval as B01. Check coverage against existing strikes. |
| **B10** | `Armature\|hero_spiderman01_S12@skill01` | 1.533 s | 00:05.87 / 00:07.90 | Use | High priority aerial combo against an opponent already in the air. Preserve the sequence of hits. |
| **B11** | `Armature\|hero_spiderman01_S12@skill02` | 1.867 s | 00:11.50 / 00:13.87 | Use | High priority web combo. Show each wrist cast, connection and pull in sync with the body. |
| **B12** | `Armature\|hero_spiderman01_S12@skill03` | 2.833 s | 00:18.13 / 00:21.47 | Use | Web combo with an explicit final web action. Keep the ending through attachment and recovery. |
| **B13** | `Armature\|hero_spiderman01_S12@skill04` | 3.700 s | 00:27.67 / 00:31.87 | Use | Multi-opponent finisher. Replace the manipulated objects with opponents. Favor a group takedown and validate each victim. Exact multi-kill condition remains open. |
| **B14** | `Armature\|hero_spiderman01_S12@skill05` | 3.500 s | 00:39.80 / 00:43.80 | Use | Full attack combo with webs. Jump into the air with a combo ready, then perform the web-assisted chain. |
| **B15** | `Armature\|hero_spiderman01_S12@skill06` | 9.000 s | 00:51.33 / 01:00.83 | Cut | Reject the entire skill06 take. |
| **B04** | `Armature\|hero_spiderman01_S12@dash` | 0.400 s | 01:19.37 / 01:20.27 | Open | Dash. No specific request to change movement. |
| **B09** | `Armature\|hero_spiderman01_S12@idle` | 2.000 s | 01:21.60 / 01:24.10 | Cut | Idle. Exclude from this integration. |
| **B19** | `Armature\|hero_spiderman01_S12@wait` | 1.067 s | 01:28.63 / 01:30.20 | Keep | Waiting pose. Low priority, interruptible if selected. |
| **B20** | `Armature\|hero_spiderman01_S12@walk` | 0.667 s | 01:32.87 / 01:34.03 | Keep | Walk. Retain for a compatible movement context. |
| **B05** | `Armature\|hero_spiderman01_S12@dialog_idle` | 2.000 s | 01:35.90 / 01:38.40 | Cut | Dialogue idle has no current purpose. |
| **B06** | `Armature\|hero_spiderman01_S12@dialog_speak` | 3.167 s | 01:42.93 / 01:46.60 | Bank | Speaking animation for future dialogue. Keep out of combat selection. |
| **B07** | `Armature\|hero_spiderman01_S12@die` | 2.267 s | 01:53.47 / 01:56.23 | Use | Defeat reaction. Use only for a matching lethal result. |
| **B08** | `Armature\|hero_spiderman01_S12@hit` | 0.667 s | 02:01.30 / 02:02.47 | Use | Hit reaction. Choose by the actual impact before varying clips. |
| **B17** | `Armature\|hero_spiderman01_S12@stun` | 2.667 s | 02:04.33 / 02:07.50 | Cut | Reject this stun reaction. |
| **B16** | `Armature\|hero_spiderman01_S12@skill06_cam` | 9.000 s | 02:13.37 / 02:22.87 | Cut | Reject the corresponding skill06 camera take too. |
| **B18** | `Armature\|hero_spiderman01_S12@succ_cam` | 3.567 s | 02:41.40 / 02:45.47 | Use | Full-press combo ender after a jump and an airborne T action. Preserve the web setup. Exact T gesture was unspecified. |
| **B03** | `Armature\|hero_spiderman01_S12@collection` | 0.000 s | 02:53.13 / pose | Keep | Collection pose. Preserve as a static pose with no damage. |

## Iron Spider

[Watch all 32 entries](</Users/vidit/Movies/Sketchfab Reviews/Iron Spider - All 32 Takes.mp4>) · [Sketchfab listing](https://sketchfab.com/3d-models/iron-spider-avengers-infinity-war-99e52e57a8dc4feda750af87b87d2955) · [Open the original GLB](</Users/vidit/Downloads/Sketchfab - 5 originals/iron-spider-avengers-infinity-war-20261230-010153-268807.glb>)

- Source file `/Users/vidit/Downloads/Sketchfab - 5 originals/iron-spider-avengers-infinity-war-20261230-010153-268807.glb`
- Rig `hero_spiderman01_S05_01` · 107 skin joints
- SHA-256 `8f4710bdf03c11d5012ffbf8620ea9398c611ee54f145e1c1b9af3802d0d7169`
- [Aligned preview copy](</Users/vidit/Movies/Sketchfab Reviews/.work/I/aligned.glb>) with the original animation channels

| ID | Exact GLB take | Length | 1× / 0.5× | Decision | Intended use |
|---|---|---:|---|---|---|
| **I01** | `Armature\|hero_spiderman01_S05@atk-01` | 0.467 s | 00:00.00 / 00:00.97 | Open | Opening arm attack received no individual tier. Keep outside new selection until assigned. |
| **I02** | `Armature\|hero_spiderman01_S05@atk-02` | 1.033 s | 00:02.43 / 00:03.97 | Use | Heavy R with the equipped arms. |
| **I14** | `Armature\|hero_spiderman01_S05@skill01-01` | 1.600 s | 00:06.57 / 00:08.67 | Use | Full-press R combo with coordinated mechanical arms. |
| **I15** | `Armature\|hero_spiderman01_S05@skill01-02` | 0.767 s | 00:12.40 / 00:13.67 | Use | Downward finishing hit inside a combo. |
| **I16** | `Armature\|hero_spiderman01_S05@skill02-01` | 0.433 s | 00:15.73 / 00:16.67 | Use | Medium or Heavy arm hit. Choose the tier after measuring contact. |
| **I17** | `Armature\|hero_spiderman01_S05@skill02-02` | 0.467 s | 00:18.07 / 00:19.03 | Use | Medium or Heavy arm hit. Keep its own timing. |
| **I18** | `Armature\|hero_spiderman01_S05@skill02-03` | 0.967 s | 00:20.50 / 00:21.97 | Use | Medium or Heavy arm hit. Keep its own timing. |
| **I19** | `Armature\|hero_spiderman01_S05@skill03-01` | 1.900 s | 00:24.43 / 00:26.83 | Use | High priority aerial combo finisher. Manipulate actual opponents in place of the debris. |
| **I20** | `Armature\|hero_spiderman01_S05@skill03-02` | 0.900 s | 00:31.17 / 00:32.57 | Open | Second skill03 take. No individual assignment. |
| **I21** | `Armature\|hero_spiderman01_S05@skill04-01` | 1.000 s | 00:34.90 / 00:36.40 | Use | Medium or Heavy arm hit. The later deletion was immediately corrected to I29. |
| **I22** | `Armature\|hero_spiderman01_S05@skill04-02` | 1.267 s | 00:38.93 / 00:40.70 | Use | Medium or Heavy arm hit. |
| **I23** | `Armature\|hero_spiderman01_S05@skill05` | 2.100 s | 00:43.77 / 00:46.37 | Use | Combo finisher. Prefer enemies as manipulated targets. Real debris is also acceptable when available. |
| **I25** | `Armature\|hero_spiderman01_S05@skill07-02` | 4.867 s | 00:51.10 / 00:56.47 | Defer | Ignore this base take. I26 has a separate instruction. |
| **I27** | `Armature\|hero_spiderman01_S05@skill07-03` | 2.000 s | 01:06.73 / 01:09.23 | Open | No individual assignment. The reviewed motion is nearly static. Do not infer a damaging hit. |
| **I28** | `Armature\|hero_spiderman01_S05@skill07-04` | 1.400 s | 01:13.77 / 01:15.67 | Use | Heavy R with the equipped arms. |
| **I04** | `Armature\|hero_spiderman01_S05@dash` | 0.400 s | 01:19.00 / 01:19.90 | Open | Dash. No requested change to Arm Dash. |
| **I10** | `Armature\|hero_spiderman01_S05@idle` | 2.000 s | 01:21.23 / 01:23.73 | Defer | Ignore generic idle or dance motions. I11–I13 are explicit exceptions. |
| **I11** | `Armature\|hero_spiderman01_S05@idle02` | 2.633 s | 01:28.27 / 01:31.40 | Use | Full R attack combo despite the idle02 name. |
| **I12** | `Armature\|hero_spiderman01_S05@idle03` | 1.933 s | 01:37.20 / 01:39.63 | Use | Full R combo. Shoot webs and pull the opponent forward into range. |
| **I13** | `Armature\|hero_spiderman01_S05@idle04` | 2.367 s | 01:44.03 / 01:46.90 | Use | Full R attack combo despite idle04. Compare against similar choreography before counting a distinct move. |
| **I31** | `Armature\|hero_spiderman01_S05@wait` | 1.067 s | 01:52.17 / 01:53.73 | Use | Brief post-combo pose while opponents are falling. Yield immediately to input, danger or a new action. |
| **I32** | `Armature\|hero_spiderman01_S05@walk` | 0.633 s | 01:56.40 / 01:57.53 | Open | Walk. No combat assignment. |
| **I05** | `Armature\|hero_spiderman01_S05@dialog_angry` | 1.867 s | 01:59.33 / 02:01.70 | Bank | Angry dialogue for future noncombat systems. |
| **I06** | `Armature\|hero_spiderman01_S05@dialog_idle` | 2.000 s | 02:05.97 / 02:08.47 | Bank | Dialogue idle for future noncombat systems. |
| **I07** | `Armature\|hero_spiderman01_S05@dialog_speak` | 3.167 s | 02:13.00 / 02:16.67 | Bank | Speaking for future noncombat systems. |
| **I08** | `Armature\|hero_spiderman01_S05@die` | 1.467 s | 02:23.53 / 02:25.50 | Bank ~ | The spoken ID before I09 was unclear. In playback order it appears to be this defeat take. Reserve for a fitting defeat only. |
| **I09** | `Armature\|hero_spiderman01_S05@hit` | 0.667 s | 02:28.97 / 02:30.13 | Bank | Keep the hit reaction for a matching impact. No routine use. |
| **I29** | `Armature\|hero_spiderman01_S05@stun` | 1.667 s | 02:32.00 / 02:34.17 | Cut | Stun. This is the corrected deletion, leaving I21 in play. |
| **I24** | `Armature\|hero_spiderman01_S05@skill07-01_cam` | 1.667 s | 02:38.03 / 02:40.20 | Use | Keep as a hit. Use the body and arm motion from this camera variant. |
| **I26** | `Armature\|hero_spiderman01_S05@skill07-02_cam` | 4.033 s | 02:44.07 / 02:48.60 | Use | Hit with actual web shots from the wrists to people. Show emission and attachment. |
| **I30** | `Armature\|hero_spiderman01_S05@succ_cam` | 2.833 s | 02:57.20 / 03:00.53 | Review | The note includes both “fade” and praise. Preserve this take off rotation pending a clear decision. |
| **I03** | `Armature\|hero_spiderman01_S05@collection` | 0.000 s | 03:06.73 / pose | Open | Static collection pose. No combat assignment. |

## Homemade Suit

[Watch all 38 entries](</Users/vidit/Movies/Sketchfab Reviews/Homemade Suit - All 38 Takes.mp4>) · [Sketchfab listing](https://sketchfab.com/3d-models/spider-man-homemade-suit-homecoming-5d5ba82cc2194dd49bcc4ec11736c090) · [Open the original GLB](</Users/vidit/Downloads/Sketchfab - 5 originals/spider-man-homemade-suit-homecoming-20261230-005742-596440.glb>)

- Source file `/Users/vidit/Downloads/Sketchfab - 5 originals/spider-man-homemade-suit-homecoming-20261230-005742-596440.glb`
- Rig `hero_spiderman01_S04_00` · 114 skin joints
- SHA-256 `c85e2f934dd4a40fc64555da99921c3f5be6f91305f707eb8e2536281b7f6dd3`

| ID | Exact GLB take | Length | 1× / 0.5× | Decision | Intended use |
|---|---|---:|---|---|---|
| **H01** | `Armature\|Armature\|hero_spiderman01_S04@atk-01\|Base Layer` | 0.400 s | 00:00.00 / 00:00.90 | Use | Light R. Compare existing Cross, Jab and Cross jab cuts. |
| **H02** | `Armature\|Armature\|hero_spiderman01_S04@atk-02\|Base Layer` | 0.840 s | 00:02.23 / 00:03.57 | Use | Light R. Preserve the existing Intercept use and fit this light use separately if needed. |
| **H03** | `Armature\|Armature\|hero_spiderman01_S04@atk-03\|Base Layer` | 1.160 s | 00:05.77 / 00:07.43 | Keep | Strong approval for this attack. No explicit tier. Compare Axe kick. |
| **H14** | `Armature\|Armature\|hero_spiderman01_S04@skill01-01\|Base Layer` | 1.000 s | 00:10.30 / 00:11.80 | Keep ~ | Retain as a skill candidate. No specific tier or role assigned. |
| **H15** | `Armature\|Armature\|hero_spiderman01_S04@skill01-02\|Base Layer` | 1.640 s | 00:14.33 / 00:16.47 | Use | Full R combo. Compare the existing short Plunge cut with the entire take. |
| **H16** | `Armature\|Armature\|hero_spiderman01_S04@skill02-01\|Base Layer` | 0.640 s | 00:20.27 / 00:21.40 | Use | Swing kick with web support. |
| **H17** | `Armature\|Armature\|hero_spiderman01_S04@skill02-02\|Base Layer` | 0.800 s | 00:23.20 / 00:24.50 | Keep ~ | Evaluate as a swing-kick transition alongside H16 and H18. Compare Spring kick. |
| **H18** | `Armature\|Armature\|hero_spiderman01_S04@skill02-04\|Base Layer` | 0.800 s | 00:26.63 / 00:27.93 | Use | Swing kick that switches positions with the opponent. Validate both landing spaces. |
| **H19** | `Armature\|Armature\|hero_spiderman01_S04@skill02-05\|Base Layer` | 0.560 s | 00:30.07 / 00:31.13 | Cut | Exclude this swing variant. |
| **H20** | `Armature\|Armature\|hero_spiderman01_S04@skill02-06\|Base Layer` | 0.880 s | 00:32.80 / 00:34.20 | Use | High priority aerial web zip. Support a return to the ground after an air combo. |
| **H21** | `Armature\|Armature\|hero_spiderman01_S04@skill03-01\|Base Layer` | 0.800 s | 00:36.50 / 00:37.80 | Use ~ | Aerial web-zip family. Verify the precise beat against Vaulting fist. |
| **H22** | `Armature\|Armature\|hero_spiderman01_S04@skill03-02\|Base Layer` | 0.600 s | 00:39.93 / 00:41.03 | Use ~ | Aerial web-zip family. Compare Double palm and the Arm smash body cut. |
| **H23** | `Armature\|Armature\|hero_spiderman01_S04@skill03-03\|Base Layer` | 0.200 s | 00:42.77 / 00:43.47 | Use ~ | Aerial web-zip family. Short beat, check continuity before giving it contact. |
| **H24** | `Armature\|Armature\|hero_spiderman01_S04@skill03-04\|Base Layer` | 0.560 s | 00:44.40 / 00:45.47 | Use | Explicit aerial web-zip combat pick. Fit to the approach or return beat shown. |
| **H25** | `Armature\|Armature\|hero_spiderman01_S04@skill04-01\|Base Layer` | 2.440 s | 00:47.13 / 00:50.07 | Use | Aerial web-zip combat. Preserve travel and follow-through. |
| **H26** | `Armature\|Armature\|hero_spiderman01_S04@skill04-02\|Base Layer` | 0.080 s | 00:55.47 / 00:56.07 | Use ~ | Very short airborne bridge in the approved sequence. Use as a transition if it has no clean impact. |
| **H27** | `Armature\|Armature\|hero_spiderman01_S04@skill04-03\|Base Layer` | 0.760 s | 00:56.77 / 00:58.03 | Use | Strong aerial combat pick. Compare Descending cross. |
| **H28** | `Armature\|Armature\|hero_spiderman01_S04@skill06\|Base Layer` | 2.120 s | 01:00.10 / 01:02.73 | Use | Strong aerial combat pick. Preserve the web and manipulation beats that have valid targets. |
| **H31** | `Armature\|Armature\|hero_spiderman01_S04@skill07-02\|Base Layer` | 4.840 s | 01:07.50 / 01:12.83 | Defer | Skip new use of this take. Preserve the existing Split kicks cut. |
| **H32** | `Armature\|Armature\|hero_spiderman01_S04@skill07-03\|Base Layer` | 2.000 s | 01:23.03 / 01:25.53 | Defer | Skip new use for now. |
| **H33** | `Armature\|Armature\|hero_spiderman01_S04@skill07-04\|Base Layer` | 1.360 s | 01:30.07 / 01:31.93 | Use | Backward evasive dodge. Preserve movement and dodge timing. Compare Somersault heel. |
| **H04** | `Armature\|Armature\|hero_spiderman01_S04@dash\|Base Layer` | 0.400 s | 01:35.20 / 01:36.10 | Keep ~ | General approval of remaining takes. Retain dash as a movement option. |
| **H10** | `Armature\|Armature\|hero_spiderman01_S04@idle02\|Base Layer` | 1.960 s | 01:37.43 / 01:39.90 | Use | High priority swinging move despite idle02. Fit to the swing motion and line. |
| **H11** | `Armature\|Armature\|hero_spiderman01_S04@idle03\|Base Layer` | 3.360 s | 01:44.37 / 01:48.23 | Keep ~ | Remaining movement option. Inspect before choosing a context. |
| **H12** | `Armature\|Armature\|hero_spiderman01_S04@idle04\|Base Layer` | 2.200 s | 01:55.50 / 01:58.20 | Keep | Approved alongside H10. Evaluate for swing or web movement without forcing a combat tier. |
| **H13** | `Armature\|Armature\|hero_spiderman01_S04@idle\|Base Layer` | 2.000 s | 02:03.13 / 02:05.63 | Cut | Exclude this idle. |
| **H37** | `Armature\|Armature\|hero_spiderman01_S04@wait\|Base Layer` | 1.000 s | 02:10.17 / 02:11.67 | Cut | Exclude this waiting pose. |
| **H38** | `Armature\|Armature\|hero_spiderman01_S04@walk\|Base Layer` | 0.640 s | 02:14.20 / 02:15.33 | Keep ~ | Retain walk. No movement replacement requested. |
| **H05** | `Armature\|Armature\|hero_spiderman01_S04@dialog_angry\|Base Layer` | 1.840 s | 02:17.13 / 02:19.47 | Defer | Dialogue. No action in this pass. |
| **H06** | `Armature\|Armature\|hero_spiderman01_S04@dialog_idle\|Base Layer` | 2.000 s | 02:23.67 / 02:26.17 | Defer | Dialogue idle. No action in this pass. |
| **H07** | `Armature\|Armature\|hero_spiderman01_S04@dialog_speak\|Base Layer` | 3.160 s | 02:30.70 / 02:34.37 | Defer | Speaking. No action in this pass. |
| **H08** | `Armature\|Armature\|hero_spiderman01_S04@die\|Base Layer` | 1.360 s | 02:41.23 / 02:43.10 | Defer | Defeat reaction. Preserve current uses. |
| **H09** | `Armature\|Armature\|hero_spiderman01_S04@hit\|Base Layer` | 0.640 s | 02:46.37 / 02:47.50 | Defer | Hit reaction. Preserve current uses. |
| **H34** | `Armature\|Armature\|hero_spiderman01_S04@stun\|Base Layer` | 1.640 s | 02:49.30 / 02:51.43 | Defer | Stun reaction. Leave this package’s reactions alone for now. |
| **H35** | `Armature\|Armature\|hero_spiderman01_S04@succ02\|Base Layer` | 2.800 s | 02:55.23 / 02:58.53 | Keep ~ | Retain for a suitable future context. No forced celebration. |
| **H29** | `Armature\|Armature\|hero_spiderman01_S04@skill07-01_cam\|Base Layer` | 1.640 s | 03:04.67 / 03:06.80 | Keep ~ | Retain camera variant for a compatible use. No specific trigger. |
| **H30** | `Armature\|Armature\|hero_spiderman01_S04@skill07-02_cam\|Base Layer` | 4.000 s | 03:10.60 / 03:15.10 | Keep ~ | Retain camera variant separately. H31 was deferred. Check motion overlap. |
| **H36** | `Armature\|Armature\|hero_spiderman01_S04@succ_cam\|Base Layer` | 2.800 s | 03:23.63 / 03:26.93 | Keep ~ | Retain success camera variant for a suitable context. |

## Pavitr Prabhakar

[Watch all 23 entries](</Users/vidit/Movies/Sketchfab Reviews/Pavitr Prabhakar - All 23 Takes.mp4>) · [Sketchfab listing](https://sketchfab.com/3d-models/spider-man-pavitr-prabhakar-4c4dab68017c488596bdd39e8eaf383a) · [Open the original GLB](</Users/vidit/Downloads/Sketchfab - 5 originals/spider-man-pavitr-prabhakar-20261230-005745-119347.glb>)

- Source file `/Users/vidit/Downloads/Sketchfab - 5 originals/spider-man-pavitr-prabhakar-20261230-005745-119347.glb`
- Rig `Char_SpiderManPavitr_Mesh_PREFAB_01` · 72 skin joints
- SHA-256 `3e1b4282f7ee348d3863f0cb0668e7fcff736fe25cb29b758d12b0f6ac19987c`

| ID | Exact GLB take | Length | 1× / 0.5× | Decision | Intended use |
|---|---|---:|---|---|---|
| **P01** | `Armature\|Anim_SpiderManPavitr_Basic_SideHandSpring_RM` | 2.067 s | 00:00.00 / 00:02.57 | Use | Heavy R handspring. Find a real sweeping contact and fit approach distance. |
| **P05** | `Armature\|Anim_SpiderManPavitr_Fatality_RM` | 6.867 s | 00:07.23 / 00:14.60 | Use | High priority airborne melee combo. Synchronize swings, web casts and pulls that bring opponents toward the player. Preserve the full exchange. |
| **P07** | `Armature\|Anim_SpiderManPavitr_Passive` | 1.667 s | 00:28.87 / 00:31.03 | Cut | Exclude passive take. |
| **P09** | `Armature\|Anim_SpiderManPavitr_Safety` | 2.700 s | 00:34.90 / 00:38.10 | Review | First called a cut, then mentioned as an alternative to P19. Keep off rotation until clarified. |
| **P19** | `Armature\|Anim_SpidermanPavitr_Special_Intro` | 1.500 s | 00:44.03 / 00:46.03 | Use | Keep after the verbal reversal. Web-zip opener that brings the target toward you. Respect weight and tether constraints. |
| **P12** | `Armature\|Anim_SpiderManPavitr_Special` | 3.933 s | 00:49.57 / 00:54.00 | Use | Web-zip attack for hold T followed by another T press. |
| **P14** | `Armature\|Anim_SpidermanPavitr_Special_Attack` | 2.367 s | 01:02.40 / 01:05.27 | Use | Web-zip attack for hold T followed by another T press. Source name uses lowercase m in Spiderman. |
| **P13** | `Armature\|Anim_SpiderManPavitr_Special_A` | 2.033 s | 01:10.53 / 01:13.07 | Open | Special A received no explicit call. Inspect separately from P14. |
| **P15** | `Armature\|Anim_SpiderManPavitr_Special_B_RM` | 1.600 s | 01:17.67 / 01:19.77 | Cut | Exclude Special B. |
| **P16** | `Armature\|Anim_SpiderManPavitr_Special_C` | 3.100 s | 01:23.50 / 01:27.10 | Cut | Exclude Special C. |
| **P17** | `Armature\|Anim_SpiderManPavitr_Special_D` | 2.467 s | 01:33.83 / 01:36.80 | Keep | Keep Special D. No exact input specified. |
| **P18** | `Armature\|Anim_SpiderManPavitr_Special_END` | 2.767 s | 01:42.27 / 01:45.53 | Cut | Exclude the Special ending. |
| **P22** | `Armature\|Anim_SpiderManPavitr_Ultimate_START_RM` | 3.833 s | 01:51.60 / 01:55.93 | Use | T-driven aerial attack. Use the movement for normal combat without adding an ultimate system. |
| **P23** | `Armature\|Anim_SpiderManPavitr_Ultimate_YoYo_RM` | 2.100 s | 02:04.13 / 02:06.73 | Use | Jump into this aerial attack. Preserve the yo-yo web motion. |
| **P21** | `Armature\|Anim_SpiderManPavitr_Ultimate_FLYOFFSCREEN` | 1.233 s | 02:11.47 / 02:13.20 | Cut | Exclude fly-offscreen take. |
| **P20** | `Armature\|Anim_SpiderManPavitr_Ultimate_END_RM` | 2.633 s | 02:16.20 / 02:19.33 | Use | Aerial attack finisher. Fire and attach the web, then zip the player onto the opponent. |
| **P02** | `Armature\|Anim_SpiderManPavitr_CombatIdle` | 3.333 s | 02:25.13 / 02:28.97 | Keep | Combat idle. |
| **P03** | `Armature\|Anim_SpiderManPavitr_DropIn` | 1.133 s | 02:36.17 / 02:37.80 | Keep | Drop-in movement. |
| **P04** | `Armature\|Anim_SpiderManPavitr_Entry` | 2.633 s | 02:40.60 / 02:43.73 | Keep | Entry movement. |
| **P06** | `Armature\|Anim_SpiderManPavitr_Fidget_Victory_IN` | 3.667 s | 02:49.53 / 02:53.70 | Cut | Exclude victory fidget. |
| **P10** | `Armature\|Anim_SpiderManPavitr_Shell_Fidget` | 6.000 s | 03:01.57 / 03:08.07 | Open | Shell fidget. No assignment. |
| **P11** | `Armature\|Anim_SpiderManPavitr_Shell_Idle` | 2.033 s | 03:20.60 / 03:23.13 | Open | Shell idle. No assignment. |
| **P08** | `Armature\|Anim_SpiderManPavitr_Run_ABOVEGROUND` | 0.000 s | 03:27.73 / pose | Open | Static run pose. No assignment. |

## Ghost-Spider

[Watch all 8 entries](</Users/vidit/Movies/Sketchfab Reviews/Ghost-Spider - All 8 Takes.mp4>) · [Sketchfab listing](https://sketchfab.com/3d-models/ghost-spider-marvel-strike-force-98f04943ecec4e71852498f124d12f59) · [Open the original GLB](</Users/vidit/Downloads/Sketchfab - 5 originals/ghost-spider-marvel-strike-force-20261230-005727-425309.glb>)

- Source file `/Users/vidit/Downloads/Sketchfab - 5 originals/ghost-spider-marvel-strike-force-20261230-005727-425309.glb`
- Rig `Char_GhostSpider_Mesh_PREFAB_044` · 118 skin joints
- SHA-256 `84fa7671fbd5fb3292606a905e9a0441059a611fe124e0c65d4268cc8e92a1bf`

| ID | Exact GLB take | Length | 1× / 0.5× | Decision | Intended use |
|---|---|---:|---|---|---|
| **GS01** | `ST_Ent_GhostSpider\|Anim_GhostSpider_Basic_Webbed\|Base Layer` | 1.240 s | 00:00.00 / 00:01.73 | Use | T web shot. Synchronize the wrist release and actual target connection. |
| **GS04** | `ST_Ent_GhostSpider\|Anim_GhostSpider_Passsive\|Base Layer` | 2.320 s | 00:04.73 / 00:07.57 | Cut | Exclude the passive take. Source spells it Passsive. |
| **GS02** | `ST_Ent_GhostSpider\|Anim_GhostSpider_Entry\|Base Layer` | 2.080 s | 00:12.73 / 00:15.33 | Use | Dodge. Preserve current evade windows. Direction depends on the fitted movement. |
| **GS03** | `ST_Ent_GhostSpider\|Anim_GhostSpider_Idle\|Base Layer` | 2.480 s | 00:20.03 / 00:23.03 | Cut | Exclude idle. |
| **GS05** | `ST_Ent_GhostSpider\|Anim_GhostSpider_Shell_Fidget\|Base Layer` | 3.320 s | 00:28.53 / 00:32.37 | Cut | Exclude shell fidget. |
| **GS06** | `ST_Ent_GhostSpider\|Anim_GhostSpider_Shell\|Base Layer` | 2.000 s | 00:39.53 / 00:42.03 | Open | Shell was never called out. No inferred cut or combat use. |
| **GS07** | `ST_Ent_GhostSpider\|Anim_GhostSpider_Victory_Idle\|Base Layer` | 2.480 s | 00:46.57 / 00:49.57 | Cut | Exclude victory idle. |
| **GS08** | `ST_Ent_GhostSpider\|Anim_GhostSpider_Victory\|Base Layer` | 2.680 s | 00:55.07 / 00:58.27 | Cut | Exclude victory. |

## Engineering notes

These are implementation recommendations. The table above is the decision record. Paths below are relative to the project root unless absolute.

### Body motion and existing coverage

1. Follow the project’s [Motion Studio](https://smv2-motion-studio.v1shay.chatgpt.site/?suit=homecoming#N1286) process in `tasks/rooftop-animations.md`. Inspect the source rig, controller, gameplay and micro motion. Verify any Studio or CDN match by rig, exact take, duration and digest. The manifest records six known Studio matches from `tools/combat/extra_takes.json`. Null means unverified. Never derive an N ID from a review ordinal.
2. Read `tools/combat/export_takes.gd`, `tools/combat/bake_gwen.gd` and `tools/fixtures/striker.scn`. The current exporter has a fixed filename map and name cleanup rules. Timestamped GLBs require explicit mapping. Match raw names before Godot sanitizes them. Keep `_cam` body actions where selected. The player camera remains authoritative. Preserve B03 separately because the usual exporter skips collection poses and very short clips. H26 is only 0.080 s. Sample the real last key.
3. B, I and H use Bip001 joints. P and GS have Mixamo names. Retarget relative to the skin bind pose, normalize units and facing, fit the existing player skeleton and verify both wrists and feet. Preserve the authored arc while the collision controller owns travel. Keep original takes intact even when fitting a shorter playable span. Separate damage from clip duration. Measure each contact rather than copying the MP4 timestamp into gameplay.
4. The original motion channels matched the corrected review copies for B and I. Their geometry needed alignment to preview. The corrected copies are local visual references only. The original GLBs remain canonical. An exact comparison of targets, key times, interpolation and values found no identical whole-channel sets within a file. This does not establish 121 distinct combat moves. Check body-only repeats, shared clips, alternate cameras and partial cuts before counting a new motion. Keep source identity in recency tracking.

| ID | Existing evidence to check before adding a new cut |
|---|---|
| H01 | Cross, Jab and Cross jab use `homemade_atk_01`. |
| H02 | Heavy Intercept already uses `homemade_atk_02`. New request is Light. `catalog.gd` gives each standalone source one home tier. Keep the existing use and support a distinct contextual Light path, or explicitly reconcile tier rules and test both. Do not silently duplicate the source in two standing pools. |
| H03, H08, H09, H31 | Current Axe kick, Shot, Hurt heavy and Split kicks respectively. Deferring another use leaves these alone. |
| H15, H17 | N3927 Plunge and N3929 Spring kick. A Full combo may reuse a longer source section. |
| H21, H22 | N3933 Vaulting fist and N3934 Double palm. Arm smash also uses H22 body motion. |
| H27, H33 | N3939 Descending cross and N3945 Somersault heel. Preserve the existing strike when adapting H33 for a retreat. |

Older inventory notes flagged Pavitr handsprings and specials for weak centered contact on the fixture. Re-evaluate with actual approach, web travel and target height. P01 still has Heavy intent. A missed sweep must remain a miss.

### Four-arm handoff

The source is the Iron Spider S05 GLB above. Node 78, `spider body bone_067`, has four children. Each is a separate five-node chain. These are **zero-based GLB node indices**, not Godot bone indices. Verify high and low assignments against the bind pose and the review video before baking.

| Source chain | Nodes | Candidate harness prefix |
|---|---|---|
| spider leg L Bone001_068 through Bone005_072 | 79–83 | `L_High_` |
| spider leg L Bone006_073 through Bone010_077 | 84–88 | `L_Low_` |
| spider leg R Bone001_078 through Bone005_082 | 89–93 | `R_High_` |
| spider leg R Bone006_083 through Bone010_087 | 94–98 | `R_Low_` |

- Read `game/arm_harness.gd` functions `for_suit`, `strike_ready`, `sample_strike`, `align_back` and `end_strike`. Existing styles are alabaster, ignition, aurum, gunmetal, voltage and tendril. First five use Socket → Tip per prefix. Tendril uses 00 → 20. Preserve suit selection, sockets on Spine2, asynchronous kit generation checks, trails, dash reset and unloaded-kit fallback.
- Extend the bake path in `tools/combat/bake_arm_strikes.gd` and its `game/combat/arm_strikes.res` output. Today it fits Raise, Control, Arm cross and Arm smash. Capture each selected I take’s **four independent source trajectories** relative to the moving back mount. Fit the target chain lengths and joint axes. Verify tip paths, elbow bends, reach, handedness and body timing on all six styles. Keep each style’s keyed motion in sync with the body. Existing approximate cross/smash curves cannot represent the full source choreography.
- `game/combat/arm_strikes.gd` currently offers two patterns in slots 2, 5, 7, 10 and 12 of twelve eligible starts. It requires loaded, grounded, close, level ≥ 2 and gap ≤ 1.75 m. Full reserves a pattern. Preserve ordinary arm cadence and add explicit context for I19 in the air and any fitted Medium hits. Do not widen every ground check. Check both selection and revalidation in `training.gd`, including forced level 2 on existing patterns and interference with active tethers.
- The existing arm sweep uses a single normalized peak and returns after contact. Use measured phases for multiple beats, hitstop and target changes. Sweep the actual moving tips and test occlusion. Record hits per intended beat and victim to avoid four tips multiplying damage. Missing kits, suit swaps, restart, hitstop and cancellation must never leave stale sweeps or visible orphan arms.

### Inputs, routes and contact

| Player intent | Integration points and behavior |
|---|---|
| R tiers | `game/combat/rhythm.gd` uses Light <120 ms, Medium 120–299 ms, Heavy 300–499 ms and Full ≥500 ms. Full spends stamina once. Keep linked attacks and require contact before advancing damage. |
| Melee | Start at `game/combat/training.gd` and trace `handle → _request → _advance → _land`. Use `moves.gd`, `catalog.gd`, `rotation.gd`, `sequence.gd` and `links.gd` for measured spans, pose joins, charge, recency and chain branches. Preserve automatic R webs without consuming manual T. |
| Tap T and follow-up | GS01 is the shot. Preserve T then T within 1.6 s, T then R, queued reel and release after 220 ms. P19 is the pull-in option. P12 and P14 require a second press following the hold. The current release can already initiate a reel and Light strike. Resolve the extra press within a valid live exchange, without a second reel, duplicated damage or stolen R follow-up. Check `_release_web`, `_resolve_web_tap`, `_strike_web`, `_step_web` and `_reel_self`. |
| Air and swing | Keep W + R launch, neutral R pursuit, S + R single bounce, jump and T routes. Use `air_combat.gd` family, switch_target, descent_target, air_route and landed, plus `game/traversal.gd`. Respect overhead clearance, roof edges, valid zip endpoints and landing. Include P22, P23, P20, B14 and B18 under their assigned conditions. |
| Web and multi-person moves | Use `melee_web.gd` cast drawing, pairing and reel, `web_exchange.gd`, `web_restraint.gd`, `body_spacing.gd`, `environment.gd` and `throwables.gd`. A light target can be reeled. A planted heavy may pull the hero instead. Preserve F throws. Cancel queued release, movement and stale attachments if interrupted. |
| Reactions, dodge and finish | Use `reactions.gd`, `target.gd`, `player_health.gd`, `tools/combat/reaction_pairs.json`, `dodge.gd` and `finish.gd`. Keep double-tap dodge windows and counters. Use the non-blocking pattern in `gwen_context.gd` for I31. Check `_finish_move`, `interrupt_sequence`, `_drop_web` and `cancel` on every exit. |

## Implementation checklist


- [ ] **1 · Establish the baseline.** Check the current branch and live Gwen changes. Validate all five source hashes, 121 ID/name/index matches, all cuts and existing aliases. Record current test results before editing.
- [ ] **2 · Prove arm retargeting after 1.** Fit I02 to the body and all four arms. Compare against the review at windup, contact and recovery. Prove a Heavy hit, a miss and a kit swap on all six styles.
- [ ] **3 · Prove airborne web combat after 1.** Run GS01 and H20 through a real shot, airborne zip and landing. Confirm attachment, line break, manual T and collision-safe recovery.
- [ ] **Checkpoint.** Run arm_strike, air_combat, melee_web and reel_blend at both rates. Capture the new actions next to existing fitted ones. Resolve differences before expanding.
- [ ] **4 · Extend R after 2.** Fit selected arm hits, Full chains, I15 and I31. Exercise tier boundaries, distinct contact beats, no repeats and ordinary unloaded fallback.
- [ ] **5 · Extend T and airborne chains after 3.** Cover the B, H and P combinations, swing kicks, pull direction, H18 position swap, second T and air-to-ground transitions. Verify normal traversal and failed zips.
- [ ] **6 · Add people and prop handling after 4–5.** Demonstrate B13, I19 and I23 against groups, a single target, mixed weights and blocked geometry. Interrupt before release. Confirm valid hits occur once and no stale throws fire.
- [ ] **Checkpoint.** Run combat_timing, special_moves, web_exchange, body_spacing, paired_reaction, throwable and full_crowd. Compare 60 and 120 Hz results and verify every new strike has a real contact window.
- [ ] **7 · Fit remaining contextual selections.** Test H33, GS02, conditional reactions, waits and movement. Preserve dialogue banks. Keep cuts and disputed IDs out of the new rotation.
- [ ] **8 · Deliver after 4–7.** Rebuild, run full tests, reproduce the browser route and provide an ID-by-ID report of implemented, reused, banked, deferred, cut, unresolved and blocked items. Include source credit, input, actual contact time, role and evidence for every newly playable path.

## Verification

Run these steps **after implementing gameplay changes**. From the repository root, build before testing because the arm fixtures read `dist/arm_kits`. Use Godot 4.7. Stop local serving during a rebuild. Use the full project guide for any changed setup or newly added suites.

```sh
python3 tools/build.py && python3 tools/check.py
```

```sh
run_animation_checks() {
  for suite in "$@"; do
    for fps in 60 120; do
      "${GODOT:-godot}" --headless --fixed-fps "$fps" --path game \
        --script "$PWD/tools/${suite}_test.gd" || return 1
    done
  done
}
run_animation_checks combat henchman arm_strike rooftop melee_web roof_vent \
  combat_timing special_moves paired_reaction throwable web_exchange impact \
  roof_charge body_spacing reel_blend air_combat wield full_crowd \
  gwen_actions gwen_context
```

Inspect output for script errors even on exit 0. Add focused fixtures for new roles and repeat them at both rates. Run `node tools/serve.mjs`, open [the local game](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall), press Enter at the locker and follow the aqua Combat Training marker. Use 5 for crew size, 2 for weights, 1 for difficulty, 3 to reset and 4 for hitboxes. Check Easy and Hard.

- Test R releases on each side of 120, 300 and 500 ms. Test T at 219 and 220 ms, hold → release → T with a queued or already-landed line, and tap → tap. Check misses, cooldown, marks and no double-spend.
- Launch with W + R, then neutral R, jump → T → Full R and S + R. Check overhead blockage, heavy anchors, target change, position swap, web tension and the return to the roof. Ensure no phantom strike after a lethal landing.
- Test interruptions before contact, between contacts and before throw release. Include a wall, a roof edge, no second victim, a downed target, a lost line, a kit still loading, suit change and restart. Verify bodies follow collisions, camera clearance and strikes work without an arm kit.
- Confirm all selected roles are reachable in normal play. Show both full speed and slow evidence of the arm tips, target response and web endpoints. Record frame pacing at the current resolution. Retain controls, population, reflection coverage and resolution. Keep raw rigs and review media outside the web build.
