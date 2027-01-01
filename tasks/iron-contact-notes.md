# Iron Spider contact review

The [contact table](../game/combat/review_i.gd) covers the 16 assigned S05 attacks. I31 is a recovery pose. Times below are **source frames at 30 Hz**, including fractional frames. Divide by 30 for source seconds before playback speed or hitstop. The review's normal and half-speed sections hold the start for eight and four video frames respectively. To inspect source frame *f* in the supplied film, seek to `replay_frame + 4 + 2*f` in the [manifest](animation-handoff.json).

I verified the original GLB digest, names and channel counts, inspected both angles of the review and sampled the original body and four chains. Nodes 83, 88, 93 and 98 are hinges. The distal vertices extend approximately 0.325, 0.329, 0.325 and 0.329 local units along their X axes in the aligned review mesh. I compared the trajectories with the 22-joint striker fit and the kit sweep measurements. The original root rises over five units on I21. The fitted hips and collision controller govern playable height and travel.

## Contacts

An asterisk marks a mechanical sweep. The hand on that beat supplies the reaction side. Require contact by a moving tip and count at most one hit per victim for the beat. The gap column lists a centered test position in metres where all six fitted kits intersected a standing target on each marked beat in that row.

| ID | Source frames | Tip test gap | What to check |
|---|---|---:|---|
| I02 | 15*, 18* | 1.45 | Two diagonal pairs. Left high and right low lead, then right high and left low. The 74% deployment brings both through the target. |
| I11 | 6, 11*, 17, 20*, 43*, 56 | 0.85 | Rising left, low left tip, right body hit, right high tip, left high tip and descending right palm. The turn through the back half of the circle adds no frontal hit. |
| I12 | 9*, 25*, 38* | 1.00 | Left, right and left wrist pulls lead the three thrusts. |
| I13 | 26, 42, 50* | 1.00 | Single-target adaptation of the throw. Pull into the rising right foot and the returning left foot. The high tips close as the flip ends. |
| I14 | 6, 11*, 17, 20*, 43* | 0.85 | Rising part of I11. Preserve the airborne exit. |
| I15 | 8 | — | Right palm descends through the center. The claws plant wider and later. |
| I16 | 9* | 1.30 | First forward thrust after the left hand extends. Ignore the initial planted tips. |
| I17 | 12* | 1.15 | Right-hand lead. Ignore the held extension inherited from I16. |
| I18 | 11* | 1.15 | Closing thrust. The tips stay forward through recovery without another attack. |
| I19 | 56 | — | Two taut lines on the final turn. The original ends still attached. Frame 56 is the chosen game release and collision. |
| I21 | 14* | 1.15 | Left high tip cuts inward and down. The long hold after the crossing adds no attack. |
| I22 | 4.5*, 12, 23*, 28 | 1.00 | Downward sweep, rising foot, upward sweep and right palm. |
| I23 | 38 | — | Release at 25. The thrown body meets the second opponent at 38. |
| I24 | 4*, 29, 34 | 1.00 | Right high tip descends, then the cartwheel brings the right and left feet through in order. |
| I26 | 2, 14, 24, 31, 52, 64, 74, 82, 88, 101, 110* | 1.15 | Ten web volleys and a right high tip on the final crouch. |
| I28 | 5.5*, 16, 27*, 32 | 1.00 | Same closing arc as I22. The extra hold changes the interval after the first slam. |

The 22 marked beats each had an intersection at the exact 120 Hz sample for every style in the mechanical bake's compressed sweep capture, with a 0.12 m sweep radius. This checks geometry at fixed gaps. It does not predict every hit against a moving target. In particular, test approach distance on I02 and I16, the short reach at the end of I11 and I14, and I12 after the reel. Occlusion, interruption, knockback and the live 60 Hz route still need gameplay checks.

## Web timing

I12 and I26 have wrist and finger motion without an active strand mesh. I identified casts from the extending arm, straight index and little fingers, and curling middle and ring fingers. Attachment and release on these takes are fitted gameplay timings. Each shot requires a fresh successful attachment. Some I26 wrist directions are lateral or behind the starting heading, so check aim and clearance at each cast. A previous connection cannot validate a later miss.

| ID | Wrist | Cast → attach → release |
|---|---|---|
| I12 | Left | 5 → 7 → 14, 33 → 35 → 42 |
| I12 | Right | 19 → 21 → 27 |
| I13 | Left, right | 8 → 10 → 25, 13 → 15 → 25 |
| I26 | Left | 12 → 14 → 19, 22 → 24 → 27, 29 → 31 → 39, 50 → 52 → 56, 71 → 74 → 77, 86 → 88 → 93, 98 → 101 → 106 |
| I26 | Right | 0 → 2 → 8, 22 → 24 → 26, 62 → 64 → 67, 72 → 74 → 77, 80 → 82 → 84, 99 → 101 → 106 |

The I26 pairs at 24, 74 and 101 have two strands and one reaction each. I13 and I23 share the authored chain timing. The left chain ends at node 116 and the right at 109. Only [review_people.gd](../game/combat/review_people.gd) owns I19 and I23 lines, lifts and impacts.

## Shared performances

I subtracted the hips from each fitted joint position and calculated the root mean square distance across 22 joints per frame. The table gives the median of those distances over each aligned span, excluding mechanical arms and props. The low medians identify common choreography even where the take lengths, transitions or channels differ.

| Longer or alternate take | Comparison frames | Median distance |
|---|---|---:|
| I11 0–48 | I14 0–48 | 0.65 mm |
| I11 48–71 | I15 0–23 | 6.89 mm |
| I12 0–13 | I16 0–13 | 0.13 mm |
| I12 13–27 | I17 0–14 | 0.63 mm |
| I12 27–48 | I18 0–21 | 0.57 mm |
| I13 0–63 | I23 0–63 | 1.67 mm |
| I28 14–42 | I22 10–38 | 0.09 mm |
| I11 0–71 | I13 0–71 | 499.92 mm |

I11 and I13 are distinct from one another. Avoid immediately replaying the shorter cuts after their parent combination. I13 and I23 can share recency while retaining separate single-target and paired routes. I22 and I28 likewise share a closing performance.
