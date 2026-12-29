# Rooftop combat study and playable goals

Branch `feature/web-choreography` starts at `9b8bcb3` on `feature/nyc-combat-training`. The approved scope below supersedes the first draft. The timings, frequencies and distances below are proposed tuning values. The existing branch stays playable as the comparison build.

## What makes a web feel like a move?

The player should be able to tell where the line caught, which fighter put it under tension, and what new position that created. A good test is to hide the silk in a replay. Could you still identify the pull, the pass underneath and the throw from the two bodies alone?

I reviewed the narration across the [11:20 video](https://www.youtube.com/watch?v=D9xHicWET3I), sampled the footage throughout and stepped through key exchanges at shorter intervals. These observations describe the footage, not the game's internal timing or input code.

| Time | Observation | Decision for this branch |
|---|---|---|
| [1:39–2:09](https://www.youtube.com/watch?v=D9xHicWET3I&t=99s) | The launch comparison contrasts a compact rise with a low coil into an inverted kick. The web strike also changes the balance of the entire body. | Keep one launch input. Rotate compatible silhouettes. Following the victim automatically is our control choice. The comparison also shows the attacker returning to the ground. |
| [2:15–2:20](https://www.youtube.com/watch?v=D9xHicWET3I&t=135s) | Look at the hips after the first hit. They drop almost to the pavement, pass the opponent's feet and rise on the far side. The camera turns to reveal the opening behind them. | Make the crossing a playable attack. Use the existing pull and throw clips as an optional continuation. The two actions are our combination. |
| [2:37–3:25](https://www.youtube.com/watch?v=D9xHicWET3I&t=157s) | A downward action can return an opponent to reach, or create time to move to another opponent. | Keep the first airborne R buffered. Offer a pull back into reach and a one-bounce slam. Allow steering away. |
| [3:25–3:50](https://www.youtube.com/watch?v=D9xHicWET3I&t=205s) | A long rotating throw changes the space occupied by the whole group. The narration also describes the line itself catching bystanders. | Sweep the taut segment and the thrown body against actual opponents. A missed line does nothing. |
| [4:08–4:13](https://www.youtube.com/watch?v=D9xHicWET3I&t=248s), [4:28–4:33](https://www.youtube.com/watch?v=D9xHicWET3I&t=268s) | A wider separation makes the direction of travel clear. The shot closes around the two bodies, holds the extended pose, then returns to play. | Slow the readable pose, frame both bodies and restore control immediately on interruption. Never infer a game's exact time scale from edited footage. |
| [4:43–6:18](https://www.youtube.com/watch?v=D9xHicWET3I&t=283s), [6:36–7:15](https://www.youtube.com/watch?v=D9xHicWET3I&t=396s) | Single-target force, crowd movement and lift serve different jobs. The mass pull has a visible stretch before the slam and a distinct low impact sound. | Give the ordinary R moves different jobs. Separate the cast, tension and landing beats. Reserve the strongest accent for landing. |
| [8:34–10:13](https://www.youtube.com/watch?v=D9xHicWET3I&t=514s) | The older radial selector pauses the decision. The sequel gives direct access to four gadgets via a modifier and separates them from equipped abilities. | Later, prototype four swappable utility slots for lift, grouping, restraint and repulsion. Compare a radial menu with shortcuts before choosing controls. Never overload held T. |

## Baseline at 9b8bcb3

I recounted the eight native replays behind the [verification report](../../rooftop-verification.md) using the first automatic wrist event per melee start. The pack hash matches the report. There were 847 starts. Of 622 with visible automatic webs, **372 used Chest zip punch, 102 Double pull, 89 Reel kick, 25 Web trip, 23 Wrist interrupt, 10 Twin-line drive and one Launch and drag**. No Orbit strike, Pendulum kick or Wall restraint appeared. This sample includes misses and uses staged approaches against moving enemies. It cannot predict every open-world fight.

- Even within 2.5 m, 206 of 433 automatic starts used the chest zip and 80 used the reel kick. In [melee_web.gd](../../../game/combat/melee_web.gd), close versions cap travel at 0.20 and 0.36 m. The long zip can travel farther. Orbit requires a side action and a clear arc. Pendulum needs a swing or overhead support, scarce on an open roof.
- [Training](../../../game/combat/training.gd) usually selects the body animation before the web technique. Its 1.1 s web lifetime and impact-based release cannot carry a longer pair. A new route must select a body performance, a receiving performance and a path together.
- The current [rooftop test](../../../tools/rooftop_test.gd) explicitly requires a grounded player after an uppercut. The existing Space helper interrupts the attack and clears sequence state. Calling it inside contact would risk losing recovery, the next R and the enemy reaction.
- The [clock](../../../game/combat/impact_time.gd) reaches 0.32× for 380 ms in a 620 ms effect. A Heavy, launch or dodge can consume the same 2.5 s cooldown just before a finish. The finish camera moves only 0.15 m. A stronger effect needs a clear moment to show and a priority rule.

## What we can use

The [Motion Studio catalog](https://smv2-motion-studio.v1shay.chatgpt.site/?suit=homecoming#N6253) has 6,256 records, including 148 poses. The explicit web tag covers 39 records in 32 families, including traversal and support. Other motions can also be useful. I checked controller, gameplay, micro motion and rig metadata against the [local inventory](../../../tasks/rooftop-animations.md), [source records](../../../game/combat/SOURCES.txt) and [pair audit](../../../tools/combat/reaction_pairs.json). The catalog preview centers travel and omits the second performer. It cannot prove contact.

| Studio ID | Rig and take | Source seconds | Decision |
|---|---|---:|---|
| N6241 | venom_gameplay · SuperWireAttack | 1.000 | Already Wire drive. N6146 shares its family. |
| N6251 | venom_gameplay · WireAttack | 0.778 | Already Wire boots. N6150 shares its family. |
| N6253 | venom_gameplay · WirePull | 1.333 | Already Reel catch. Use its reach to check incoming height. N2837 is related. |
| N6254 | venom_gameplay · WireSwing | 0.892 | Already Swinging fist and part of Arm cross. Useful inverted transition reference. |
| N6252, N6255 | venom_gameplay · WireExtend, WireSwingJump | 2.000, 1.600 | Extension and release candidates only. Neither proves a new hit. |
| N2001, N2012 | spider-man-marvel-nemesis-psp-animated · SwingAttack2, WireSwing | 1.733, 1.100 | Catalog leads only. No verified matching bind skeleton here. |
| N1934, N1923 | same PSP rig · AirThrow, SpiderAirThrwVictim | 3.333, 2.267 | Existing audit cannot establish synchronization. Do not force them together. |

I found no verified Insomniac gameplay animation set in this catalog. A similarly named rig, flair-spiderman-2, contains a CMU side flip. The four already fitted entries match the [manifest](../../../tools/combat/extra_takes.json) by ID, rig, take and duration. No new binary was imported or verified. Use only existing performances. Do not create, bake or import any new animation. Direct adaptation of game clips requires the corresponding user-supplied source material.

## Proposed first encounter

Preserve R charge tiers, T shots, reels, prop throws, manual web strings, Q swing, Space jump and Arm Dash, directional dodges, automatic counters and earned finishers. Keep the roof free of updraft. No wheel, new buttons, ultimates or character-specific styles in this pass.

1. **Lift together.** Every clean uppercut takes both fighters up, including W + R. W followed by W + R should also work. Plain W twice still dodges. Quick R continues without Space, including a tap during ascent. Keep the uppercut's full follow-through. Blocked clearance leaves the existing optional follow available while legal.
2. **Pass and throw.** A second close quick R after a clean opener can web a standing opponent, slide between their planted feet and strike from behind. Stop there to change targets. Tap R again to pull them up and over the shoulder. Against a heavy or narrow stance, travel around the outside and kick off instead.
3. **Turn a crowd.** Ordinary R can swing a light opponent around the player. The moving line and carried body can damage multiple opponents once each. Two separate lines can slam two enemies together. Webs stretch, tighten and occasionally bind opponents to real floors, walls and props. Retain the existing roof rescue.
4. **Stay airborne.** Keep both in reach on each clean hit for five to eight hits or longer. Zip to another grounded or airborne enemy when switching targets. S + R in pursuit can drive them down into a single rebound and leave another R available. Preserve directional catches outside pursuit.
5. **Make contact readable.** Try 0.18× for major impacts and 0.10× for earned finishers. Keep quick strikes responsive and the normal camera steady. Give powerful hits heavier sound, shake, shockwaves and stronger framing. See the plan for proposed real-time durations, interruption rules and camera limits.

Judge success from real inputs on the exported roof. Count completed side changes, carries, sweeps, airborne hits and rebounds separately from visible strands. Include player-controlled interruptions and bad geometry. Review at normal playback speed before approving the feel.
