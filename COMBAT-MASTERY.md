# Combat timing, aerial attacks and ultimates

Make rooftop fights reward aim, timing and movement. A skilled player should be able to swing in, land a short combo and escape. Repeatedly tapping R should leave openings an opponent can punish.

## Rooftop playtest

Open the fall route, press Enter at the locker and follow the Combat Training marker. Use 1 for Easy or Hard, 2 to swap light and heavy targets, 3 to reset, 4 to view contact capsules and AI decisions, and 5 to cycle the crew size from one to four.

Double-tap **W, A, S or D** within 250 ms while grounded to dodge in that direction relative to the camera. Each direction alternates between two [CDN moves](tasks/rooftop-animations.md). A Spider-Sense warning helps you time the dodge. You can also dodge before the warning. A single press still moves or sets up a directional strike.

The dodge protects against combat hits from 50 ms until 320 ms after the move starts. The start and recovery are vulnerable. Dodging breaks a held web line and costs no stamina. It cannot interrupt a charged windup, a web pull, Web Barrage or a hit reaction.

See the [complete fighting system](FIGHTING-SYSTEM.md) for hero and henchman controls, timings, damage, animation lists and verification steps.

| R release | Stamina | Neutral ground sources |
| --- | ---: | ---: |
| Light, under 120 ms | 5 | 20 |
| Medium, 120–299 ms | 10 | 24 |
| Heavy, 300–499 ms | 18 | 28 |
| Full, 500 ms or more | 18 | 32 |

Tap a direction just before R for a [directional combo](FIGHTING-SYSTEM.md#combos-and-position). A medium press opens with Body one-two on neutral ground. A heavy S + R opens with Triple wheel. Rotations continue after pauses. Henry still recognizes repeated inputs, so vary the direction, power class or line use.

Aim until the dot turns aqua and tap T. The web remembers the selected target through the cast. Hold T for 220 ms or more to keep the line, then press T again to reel or release R to reel and strike. See [moving shots](FIGHTING-SYSTEM.md#t-while-moving) for targeting and cooldowns.

## Ultimate options

U activates Web Barrage. The other five options below remain proposals. Reuse starts on activation. Damage assumes every hit connects with one target.

| Move and source | How to land it and how to escape | Duration | Damage | Reuse |
| --- | --- | --- | --- | --- |
| Web Barrage · `Spin_In_Place` | Spin through six pulses within 8 m. Stay exposed through the end and get wrapped for 2 seconds. Leave the radius or get behind cover. | 1.75 s | 6 × 8 = 48 per target | 30 s |
| Meteor Drop · `spot_skill01` | Dive from height. Aim the kick and commit to a landing point for the slam. Sidestep before impact. | 1.35 s | 18 + 36 = 54 | 25 s |
| Web Reversal · `WirePull` and `homemade_atk_02` | Land a line, then time the intercept as the gap closes. Break sight or dodge the final kick. | 0.9–1.3 s | 12 + 40 = 52 | 22 s |
| Cyclone Sweep · `gwen_skill03_02` | Catch nearby feet with a sweep, then finish with a windmill kick. Jump the opener or back away. | 1.65 s | 12 + 14 + 24 = 50 | 25 s |
| Acrobat Rush · `Basic_SideHandSpring_RM` | Aim a handspring through two kick contacts and finish beyond the target. Step sideways to evade. | 1.25 s | 22 + 30 = 52 | 24 s |
| Rapid Strikes · `spot_skill02` | Stay close for four short punches and time the final blow. Backstep before the finisher. | 1.4 s | 4 × 8 + 20 = 52 | 22 s |

## Fighting the crew

Henry can shoot, chase and strike. Move after he locks his aim to dodge. A first bullet halves your maximum health until the roof is clear. A second ends the run. If a shot knocks you off the roof, catch yourself before landing. A fresh crew arrives seven seconds after you clear the roof.

Run `tools/combat_test.gd` for timing, stamina, hitbox, animation and restraint checks and `tools/henchman_test.gd` for enemy behavior, learning and balance. Validate moving contacts in the running game as well.
