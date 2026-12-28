# Rooftop combat quick guide

Open the [fall route](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall), press Enter at the locker and follow the aqua Combat Training marker. Start with one opponent on Easy. Use **1** for difficulty, **2** to swap weights, **3** to reset the fight and meters, **4** for contact capsules and AI decisions, and **5** to cycle one to four opponents.

## Rooftop playtest

**Swing in and jump.** Hold Q or left mouse to swing, then release. Once you engage within 15 m, the first two web catches add less propulsion and ground jumps stay lower. You can still escape. The [opening](FIGHTING-SYSTEM.md#opening-movement-and-arm-dash) ends after two assisted releases, eight seconds, a clear or separation beyond 22 m.

**Aim a dash.** Tap Space to jump, then press Space again in free flight. Aim through the opponent's chest. Too early and you can sail overhead. A fresh Arm Dash body hit deals 42. The powered path can hit several opponents once each. Land or swing for at least 120 ms to recharge.

**Time your strikes.** Hold R and release at the desired tier. A miss costs stamina. Watch the charge ring and wait for the last impact before changing direction. You can buffer the next release during the brief freeze.

| R release | Stamina | First neutral ground move in a fresh session | Ordinary sources |
|---|---:|---|---:|
| Light, under 120 ms | 5 | Cross | 24 |
| Medium, 120–299 ms | 10 | Body one-two | 26 |
| Heavy, 300–499 ms | 18 | Drive hook | 30 |
| Full, 500 ms or more | 18 | Flurry | 34 |

Try light → medium → heavy on the same opponent. Cross can lead to Body one-two and Power hook for 33 stamina. The [four routes](FIGHTING-SYSTEM.md#linking-three-attacks) depend on landing the last blow, position and recent moves. Henry learns repeated inputs even as the animation changes. Vary direction, charge class and line use. Heavy and full share a learning class.

## Direction and height

Press the direction within **250 ms before R**. It stays selected through a long hold. Grounded directions need a standing opponent in front of you.

| Situation | What to try |
|---|---|
| Facing an opponent | W then tap R for the forward group. A or D selects hooks. S then a 350 ms R hold opens with Triple wheel on a fresh rotation. |
| In the air without a line | W then R to rise or S then R to dive. A solid finishing hit lets you rebound. A miss gives no boost. |
| Within 1.75 m on level ground | With a loaded kit, hold neutral R for at least 300 ms. The arms rise and hold. The second eligible start normally gives Arm cross and the fifth gives Arm smash. Only a tip hitting the opponent can deal damage on these two moves. |
| Kit still loading | Ordinary R remains available. The [arm patterns](FIGHTING-SYSTEM.md#equipped-arms) wait until ready and avoid immediately repeating a motion. |

## Web shots and grapples

Aim until the dot turns aqua. **Tap T** for a web shot. Within 3 m a short tap pushes a light opponent about a metre on level ground. A heavy moves less. Gold WEBBED gives +18 once on a damaging R or Arm Dash hit before repeat penalties. Try a tap followed by medium R. The shot cooldown lasts 650 ms from wrist release.

**Hold T for at least 220 ms**, then release. Wait for **WEB LINE** before pressing T again for a plain reel. A second tap in flight is ignored. You can also charge and release R to reel and attack. You have up to 1.6 seconds once the shot has attached and you have released T. A light opponent comes to you. A heavy brings you to them.

- On a light line, A or D then R throws left or right. S then R slams. Neutral R or W then R keeps the pull.
- On a heavy line, release neutral R while airborne for a wire strike and rebound. A directional request keeps the ordinary zip.
- Keep the original target in sight through impact. If an obstacle keeps you out of reach until the reel times out, the queued strike clears without costing stamina. The grip itself does no damage.

## Dodging and Web Barrage

Double-tap **W, A, S or D** within 250 ms while grounded to dodge relative to the camera. Each direction alternates between two [moves](tasks/rooftop-animations.md#eight-playable-dodges). A Spider-Sense warning helps with timing. You can also dodge before the warning.

You evade combat hits from 50 ms until 320 ms after the dodge starts. The start and recovery are vulnerable. Dodging costs no stamina and cuts a held line. It cannot interrupt a charge, flying shot, reel, Barrage or hit reaction.

**U activates Web Barrage**, the only playable ultimate. Over 1.75 seconds it fires six pulses within 8 m for up to 48 damage per opponent. Keep a surviving target you hit visible and in range at the finish to wrap them for two seconds. Cooldown starts on activation and lasts 30 seconds.

## Fighting the crew

Henry can shoot, chase and strike. Move after he locks his aim to dodge. A first bullet halves your maximum health until the roof is clear. A second ends the run. If a shot knocks you off the roof, catch yourself before landing. A fresh crew arrives seven seconds after you clear the roof.

See the [fighting system](FIGHTING-SYSTEM.md) for contact rules, damage and enemy behavior. The [verification notes](FIGHTING-SYSTEM.md#verification) cover all three test suites and measured rooftop results.

<details>
<summary>Archived design proposals only</summary>

These earlier concepts have no playable inputs. The estimates assume every contact hits one target.

| Move and source | Proposed action and counter | Duration | Damage | Reuse |
|---|---|---|---|---|
| Meteor Drop · `spot_skill01` | Dive from height. Aim the kick and commit to a landing point for the slam. Sidestep before impact. | 1.35 s | 18 + 36 = 54 | 25 s |
| Web Reversal · `WirePull` and `homemade_atk_02` | Land a line, then time the intercept as the gap closes. Break sight or dodge the final kick. | 0.9–1.3 s | 12 + 40 = 52 | 22 s |
| Cyclone Sweep · `gwen_skill03_02` | Catch nearby feet with a sweep, then finish with a windmill kick. Jump the opener or back away. | 1.65 s | 12 + 14 + 24 = 50 | 25 s |
| Acrobat Rush · `Basic_SideHandSpring_RM` | Aim a handspring through two kick contacts and finish beyond the target. Step sideways to evade. | 1.25 s | 22 + 30 = 52 | 24 s |
| Rapid Strikes · `spot_skill02` | Stay close for four short punches and time the final blow. Backstep before the finisher. | 1.4 s | 4 × 8 + 20 = 52 | 22 s |

</details>
