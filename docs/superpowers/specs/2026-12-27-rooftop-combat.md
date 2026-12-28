# Rooftop combat feel and animation variety

A player should be able to approach the crew, make a short swing, jump into a launch, hit someone and continue fighting on the roof. Leaving should be as simple as continuing to travel. Keep the existing controls. The player asked for the first couple of swings to be gentler, smaller jumps, hard contact from airborne Space, visible arm attacks on heavy strikes, fluid combos, a small push on a close T tap, and enough variety to play for 30 minutes before noticing repetition.

## Proposed playtest settings

The following values are starting points for review. The player specified the feel and the 30-minute ambition. They did not prescribe multipliers, distances, frame windows or damage.

- Begin assistance when a live, alerted opponent is within 15 m with a clear path to the player, or either side lands a hit within that range. A crew loading at 54 m and idle flyovers should leave traversal alone. Scale added swing propulsion to 50% and 75% on the first two successful catches. Ground jumps during the opening keep 70% of their lift and 60% of added horizontal drive. End the opening after the second release, eight seconds, crew clear, or separation beyond 22 m, whichever happens first. Leave the third swing, escape routes, camera and incoming velocity alone.
- A second Space in free flight keeps its trajectory and cooldown. During powered travel, physically crossing an enemy deals 42 body damage and knocks them away at 12 m/s with 3 m/s lift on a fresh hit. One hit per enemy per launch. A near miss, wall, ordinary fall or trailing visual cannot deal damage.
- Grounded, close heavy and full R periodically deploy the equipped arms. Start with two readable patterns, a crossing strike and a downward smash. The tips must reach the enemy when the hit lands. Preserve other heavies, charge, stamina, weight resistance and enemy learning.
- Link an R press after a confirmed final beat into another attack without snapping through idle. Preserve the cost of a miss, multi-hit timing, one attack per release, directional choice, dodges and the opportunity for enemies to counter.
- A close tap of T should visibly move an unrestrained light opponent about one stride or less and leave a follow-up possible. Preserve ranged shots, aimed body parts, mark, hold, pull, zip and barrage. Measure displacement after hitstop.
- Expand the moves players actually see, especially in small contextual pools. Measure first repeated source and first repeated combination separately over 30 minutes. At one attack per second, a literal guarantee would require 1,800 eligible motions even for a single repeated input. Propose exhausting each eligible source pool before reuse on repeated input and avoiding familiar short sequences across mixed inputs. Report the actual first repeat even when early. Do not count alternate names, mirrors, retimings, different suits or different cuts of one take as new source motions.

## Evidence from this checkout

At `42706c2`, [moves.gd](../../../game/combat/moves.gd) has 62 melee entries using 53 source keys and 11 multi-contact attacks. Neutral tiers have 20/24/28/32 source keys. Above-light, below-light, down-light and down-heavy each have one choice. Both light juggle choices use `gwen_atk03`. Selection advances a per-pool cursor with only a last-name check. R release is buffered for 300 ms of wall time even while impact freezes gameplay. Both existing headless suites passed on Godot 4.7 at 60 Hz.

The dash is already implemented in [traversal.gd](../../../game/traversal.gd). Training cancels attacks while `dash_age < 1.2`. Visual arm tips are updated in the render loop. Twip already sends a horizontal 5 m/s impulse, halved on heavy bodies, with grounded drag of 15 m/s² per axis. Test actual motion before tuning. A near-vertical wrist ray can give a poor push direction at point-blank range.

## Animation audit, December 27

I checked the [animations-v2 release](https://github.com/v1shay/spiderCDN/releases/tag/animations-v2) against its [SHA256SUMS](https://github.com/v1shay/spiderCDN/releases/download/animations-v2/SHA256SUMS). The [catalog](https://github.com/v1shay/spiderCDN/releases/download/animations-v2/Catalog.csv) SHA-256 is `730ceb82f3d75393b9aaa52f699dbe12adab8cd623fb0a819bc5ecb296fe0046`. The locally cached archive matches `6a4bbd5a159b2cc6738f7f2ef83e78c1173db18686155a003f0b3b5afd6c44b7`.

Of 15,412 rows, 15,237 are motions. Melee & combos, Capoeira, Kicks and Punches account for 840, 552, 118 and 60 rows. Those totals include retargets, incompatible rigs and equipment-dependent moves. The six actual packaged kits match the catalog's **Guard** and **Reach** names at rows 5563–5574. Each has only these two clips. Sampling left high tips on the unpacked scenes showed maximum local Z near mid-Reach, about 1.50–1.81 m, still roughly a metre off center. The harness faces out of the back. Raw Reach alone does not establish forward contact. Author and verify two fitted attack clips against the existing kit skeletons.

### Shortlist for the body animations

I verified the source hashes of 31 additional Mixamo FBXs against `mixamo_source_sha256`, sampled them using the project's neutral baker and fitted them to the striker fixture. Row numbers count the header as 1. Use the catalog's `source` field for the FBX. `file` points at a different resource. The frame below is a candidate forward extension at 30 Hz, within 0.55 m of center, measured in the fixture's local frame. It is an audition cue. Contact, transitions, hand poses and visual quality on live suits still need review.

| Row | Motion | Inspect first | Intended use |
|---|---|---|---|
| 6527 | Standing Melee Attack Backhand | right hand 31 | crossing arm strike |
| 6528 | Standing Melee Attack Downward | right hand 25 | downward arm smash |
| 6529 | Standing Melee Attack Horizontal | right hand 28 | alternate sweep |
| 6525 / 6526 | Standing Melee Attack 360 High / Low | right hand 31 / 29 | turns and low finish |
| 6532 / 6533 / 6534 | Standing Melee Combo Attack 1–3 | right hand 59 / 78 / 29 | inspect all preceding beats |
| 6535 | Standing Melee Run Jump Attack | both hands 51 | aerial finish |
| 6530 / 6531 | Standing Melee Attack Kick 1–2 | right foot 21 / 23 | catch and approach |
| 6197 / 6198 | Rasteira 1–2 | left foot 18 / right foot 27 | downed and low attacks |
| 6162 / 6171 | Armada To Esquiva / Chapa-Giratoria | left foot 39 / 69 | lateral links |
| 6167 | Capoeira (2) | right foot 165, left foot 378 | multiple cuts, one source |
| 6223 / 6210 | Mutant Punch / Swiping | right hand 9 / 31 | short body shots |
| 6426 / 6427 | Zombie Punching 1–2 | left hand 10 / 27, right hand 20 / 38 | paired blows |
| 6424 / 6425 | Zombie Kicking 1–2 | right foot 26 / 37 | front kicks |
| 6212 / 6219 | Jump Attack / Mutant Jump Attack | inspect takeoff through landing | air approach |
| 6656 / 6657 / 6664 | Soccer kicks | left foot 9, right foot 8 / 26 | low contacts only |
| 6166 / 6199 / 6419 | Capoeira / Troca 1 / Zombie Headbutt | inspect whole take | reserve, no obvious clean limb strike |
| 6229 | Mutant Swiping | exclude | duplicates 6210 on the fixture |

Rows 6210 and 6229 have different hashes but identical hand and foot positions rounded to 1 mm at 61 evenly spaced phases. Reject visible duplicates, awkward creature movement, empty weapon grips and equipment-dependent actions. Use only project-supplied or authorized motion. Preserve attribution in [SOURCES.txt](../../../game/combat/SOURCES.txt) and its release caveats. The survey added no assets to the game.

## Updated direction after the first playtest

The player designated [Motion Studio](https://smv2-motion-studio.v1shay.chatgpt.site/?suit=homecoming#N1286) as the first stop for all new motion selection. This supersedes the earlier FBX shortlist. Its 6,256 entries include 86 kicks, 41 punches, 22 air attacks, 178 grapples and 68 strikes. The ability groups include 197 arms-raised entries, 8 control entries and 29 holds. These are classification counts across rigs and movement phases. Each implementation must check the specific source and its gameplay fit.

- New aerial actions should support an upward attack, a descending attack and a wire-assisted aerial follow-up, with hit-confirmed movement. Preserve free-flight Space.
- Provide an actual raise, control, hold and release sequence on the equipped arms. Add directional grapples that reposition an opponent through physical contact, including a launch or throw. Keep the plain T pull and heavy zip. Existing U stays unchanged and new ultimates are out of scope.
- Retrieve matched Studio entries from the CDN and use project-supplied or authorized material. If the chosen clip needs a different skeleton, fit the matching source on the project's rig or author an original action using available poses. Log rejection reasons. Use the same family ID when sampled motion matches. The fixture's four limb paths for N6237 and N6241 were identical at 30 Hz. N3878 and N3879 also matched.
- Initial same-anchor replays showed that adding 75% propulsion on the second swing triggered a wall run. With 38% then 50% the player landed on the roof both times, and the next swing restored normal movement. Keep validating from different approaches.
