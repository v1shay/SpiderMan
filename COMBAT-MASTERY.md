# Combat timing, aerial attacks and ultimates

Make rooftop fights reward aim, timing and movement. A skilled player should be able to swing in, land a short combo and escape. Repeatedly tapping R should leave openings an opponent can punish.

## Rooftop playtest

Open the fall route, press Enter at the locker and follow the Combat Training marker. Use 1 for Easy or Hard, 2 to swap light and heavy targets, 3 to reset, 4 to view contact capsules and AI decisions, and 5 to cycle the crew size from one to four.

Double-tap **W, A, S or D** within 250 ms while grounded to dodge in that direction relative to the camera. Each direction alternates between two [CDN moves](tasks/rooftop-animations.md). A Spider-Sense warning helps you time the dodge. You can also dodge before the warning. A single press still moves or sets up a directional strike.

The dodge protects against combat hits from 50 ms until 320 ms after the move starts. The start and recovery are vulnerable. Dodging breaks a held web line and costs no stamina. It cannot interrupt a charged windup, a web pull, Web Barrage or a hit reaction.

| Hold R, then release | Stamina | Base damage | Minimum recovery after impact on a miss |
| --- | ---: | ---: | ---: |
| Light, under 150 ms | 5 | 9–12 | 190 ms |
| Medium, 150–399 ms | 15 | 16–24 | 330 ms |
| Heavy, 400–649 ms | 30 | 30–49 | 500 ms |
| Full, 650 ms or more | 30 | 44–49 | 650 ms |

Full power locks the camera heading at release. Run into the strike to carry momentum through it. A sidestep can make the whole attack miss. There is no random drift. Easy can help turn at the start of an ordinary strike and step up to 55 cm, or 28 cm for a heavy. Hard leaves ordinary positioning to the player. A connected web line has its own approach.

Press W, A, D or S within 250 ms before pressing R while facing the target for rising strikes, left or right hooks, or kicks and sweeps. Holding a movement key longer lets the approach determine the attack. Aerial, grounded-target and web follow-ups take priority. Close neutral has five light and five medium choices. Some directions share clips and have fewer options. The restored takes come from the previous training bank. See `game/combat/SOURCES.txt`.

Each henchman learns independently. Repeating an attack against him scales damage to 100%, 80%, 60%, 40%, 20% and then zero. He can recognize the windup even if you miss. Change direction, power class or line use to give him something different to defend against. Heavy and full count together. Each different attack or two seconds of rest lowers his memory of earlier attacks by one step. Misses cost stamina. The 100-point meter recovers 25 per second after 0.8 seconds of rest. Traversal, including evasive movement and ordinary flips, remains free.

The aim dot sits at 45% of screen height. Tap T to shoot from the ground or during a jump. New shots recharge in one second, even on a miss. A hit primes the next melee strike for 18 extra damage before repeat scaling. Hold T for a line. Press T again to pull a light target or zip to a heavy one. Release R on the line to follow with a strike. The rising cast uses the existing WireAttack excerpt, descent uses a mirrored Twip and elevated shots use the overhead cast.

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
