# Rooftop combat redesign

**Status** — Implemented locally on `feature/rooftop-combat-redesign` on December 28, 2026. The original `feature/nyc-combat-training` branch at `64abee0` remains the playable comparison. See the [quick guide](../../../COMBAT-MASTERY.md) and [verification report](../../rooftop-verification.md).

## The fight to build

Tap R to step through a punch, use a wrist line to pull a guard aside and kick through the opening. Land the next strike on time and the hero starts a short sequence. Steer toward a second opponent to change the next attack. Jump to leave the sequence or press H as a kick reaches you, then counter with R. Launch an opponent, choose whether to follow with Space, redirect the falling opponent into a rifleman, and catch a fighter who goes over the edge with a safety web. Two players should be able to solve this encounter differently without learning separate punch, kick and grab buttons.

**Decisions from the player.** Keep strong old Light attacks, move the other tiers down, make Full a sequence, keep current charge thresholds, allow mirrors, cycle through applicable performances, put meaningful webs in at least 60% of melee attacks, keep manual T combinations, let defense and movement interrupt, and protect the first swing. Make arms 25–30% more frequent relative to today. Bosses, kit-specific fighting styles, a new animation hunt, a separate review studio and new ultimates can wait.

**Proposed tuning.** Values and bindings below that were not supplied by the player are first-playtest defaults. The [combat reference](../../../FIGHTING-SYSTEM.md) records the final controls, including the replacement for R–T–F, the two-tap T window, how Full spends stamina, how a guard fails, and the finisher input.

## Attack language

| Intent | Input and result |
|---|---|
| Strike | R includes punches, kicks, acrobatics and web-assisted attacks. Under 120 ms is Light, 120–299 ms Medium, 300–499 ms Heavy. Release at 500 ms or later for Full. Keep the existing charge ring, attack speeds and stamina costs of 5, 10, 18 and 18. |
| Steer | Keep the 250 ms direction memory. W favors launch, A/D choose a side, S favors displacement. Direction at a new link can switch opponents. Turning the camera alone cannot retarget a committed contact. |
| Manual web | Tap T for the current prompt shot and close push. Tap T again on the hit opponent to reel. Holding T for at least 220 ms keeps the visible line and the existing 1.6 s window. T on an established line reels. A light comes to you, a heavy pulls you in. |
| Web branches | T–R closes with a web strike. R–R–T sweeps, R–T–tap R pulls into an uppercut, R–T–hold R delivers the swinging kick originally described as R–T–F. For this branch hold means at least 120 ms. At 500 ms the kick begins a Full sequence. T–T–R adds a strike to the reel. Keep A/D throws and S slam on a held light line, and neutral airborne R on a heavy line. |
| Air | An uppercut launches the opponent alone. Space follows by choice. Keep a second airborne Space for Arm Dash. W then R rises, S then R dives. A falling opponent can be intercepted. |
| Defense | Hold H briefly to guard. A fresh press just before a frontal melee contact parries and offers a counter. Double-tap movement to evade as today. |
| Swing and finish | Q or left mouse swings. Proposed deliberate finisher input is **hold H and press Q** when an earned prompt is visible. Otherwise Q keeps swinging. F retains city interaction, E retains dive, U retains the existing Barrage. No blanket combat remap. |

### Motion ownership and continuity

The old reel has 220 ordinary move/charge entries, 84 names and 75 underlying sources. Sixty-two sources span more than one level. The old Double spin occurs at 5:31 and 8:54. A better measure of variety is what changes between two attacks in a fight.

Give each ordinary source one standalone home, including its alternate cuts. Seed Light from former Medium, Medium from former Heavy, Heavy from former Full. Where the old sets overlap, use the move's readable weight and useful contact to decide. Keep the good former Light clips in Light and as openers. Full draws a route, never a fourth list of single strikes. Existing moves can appear as parts of a route, an explicit situational technique or an equipped attack. Label those exceptions separately in the inventory. No standalone cross-tier fallback.

Proposed first allocation of neutral moves, listed in initial order. Each row under a heading is one cycle. Also keep the current positional, directional and aerial techniques. The allocation covers ordinary standing R only.

| Level | Standing choices |
|---|---|
| Light | Body one-two, Cross jab, Front thrust, Straight, Snap kick, Short hook, High snap, Long cross, Rolling chop, Turning palm, Inside crescent, Flash punch, Gut hook, Quick lead, Lead snap, Low jab, Toe strike, Outside crescent, Body check, Skimming hook, Reel catch |
| Medium | Drive hook, Armada, Power hook, Side kick, Roundhouse, High hammer, Split kicks, Turning crescent, High kick, Cartwheel kick, Compass kick, Heel thrust, Kick and palm, Scissor pair, Push kick, Drop kick, Wire drive |
| Heavy | Flurry, Double spin, Triple wheel, Palm slam, Turning heel, Overhead heel, Drop hammer, Ground hammer, Wheel pair, Reverse compass, Power roundhouse, Intercept, Flying kick, Floor wheel, Descending cross, Inverted pair |

Cross and Jab are also quick openers. Rotate their cuts inside the Cross jab family. Keep Drive and Haymaker with Drive hook, Hook and Body hook with Double hook, Rising blow with Flip kick, and Sweep and Windmill with Wheel pair. The [complete allocation](../plans/2026-12-28-rooftop-combat-redesign.md#task-1-separate-standing-tiers-and-restore-readable-motion-cycles) includes ten additional names per level for openers, alternate cuts and situational attacks. A named move that fails a contact test in one position stays available in compatible positions.

The proposed assignment was checked against the existing move table. Light owns 31 names from 27 underlying motions, Medium 27 from 24, Heavy 26 from 24. All 84 ordinary moves appear once, covering 75 sources without overlap between standalone tiers. The [verification report](../../rooftop-verification.md) separates selector coverage from observed contacts and web frequency in the encounter.

Filter by target, height, surface, available hand, reach, momentum, clearance and legal exit first. Then match the requested action and the previous pose. Cycle compatible choices without replacement, reshuffle on exhaustion, avoid repeating across the boundary when an alternative exists. Left and right versions are legitimate variations. Track their shared source too. A newly eligible move must rejoin the cycle. Never make an attack miss deliberately to complete a cycle. A natural ordinary action or recovery wins over an invalid special. Pause, changing suits and crew reset preserve history.

Use the installed takes first. Preserve meaningful windup, all contacts, follow-through and recovery. A short opening cut of a long throw cannot stand in for the whole throw. Reuse existing casts, grabs, falls, recoveries, web geometry and kit tracks. For missing choreography compose original transitions with those assets. Record any action needing new material as an explicit gap. No blanket per-clip sign-off or mass import. If new sourcing is later approved, begin in [Motion Studio](https://smv2-motion-studio.v1shay.chatgpt.site/?suit=homecoming#N1286), record ID, rig, take and duration across its views, then verify the matching CDN bytes. The pasted audit is design input. Its local HTML was unavailable here.

### Sequences the player can reach

- **Full** starts an appropriate linked route on release, even from neutral with no streak. Play the first two or three attacks automatically, varying by route. Offer a player-directed continuation. Preserve Cross → Body one-two → Power hook, Straight → Uppercut → Flip kick, Body one-two → Side kick → Palm slam and Cross jab → Double hook → Turning heel. Add web and air routes. Never teleport to make the suffix work.
- **Ordinary R** counts one clean final contact per player-requested attack within the existing 1.15 s link window. A clean contact deals damage, is unblocked and retains at least 80% effectiveness. Count two if the second is well timed, follows a parry or changes intent. Otherwise require three clean contacts. A new sequence starts automatically at the first legal transition. A miss, block, stale hit, interruption or timeout breaks the streak. One Flurry cannot trigger its own reward.
- **Timing** uses a proposed window from 90 ms before to 120 ms after the final confirmed beat, excluding hitstop. Earlier buffered releases keep the ordinary action. A late input can change direction or branch while the link remains open. Existing 300 ms input buffering remains. A manual action takes priority over an automatic continuation. When an explicit R continues a streak, it replaces the next scheduled move and keeps the earned opportunity if compatible. Rapid attacks should feel connected without taking control away.
- **Cost and safety** charge once per accepted input. Automatic steps incur no second debit and cannot start another automatic sequence. Split one Full base damage budget across its automatic attacks with a 25% sequence premium, then divide each attack across its authored beats. An earned ordinary extension gets one additional Light damage budget across its automatic steps. Apply zone, speed, learning, resistance and a single available web bonus on genuine contacts. No invulnerability during combos. A visible threat can interrupt them.
- Jump, swing, evade, guard, an explicit T or R branch, a player hit, loss of the target or a menu cancels or replaces uncommitted actions. Do not replay inputs, refund committed damage or leave invisible hits running. Aim changes apply at the next link. Keep a grapple on its original opponent until it ends.

## Webs as part of melee

**R alone can weave a web into a strike.** Even a single Light tap can tug an opponent into a punch or a kick. Medium, Heavy and Full sequences also draw from web-assisted moves. These attacks need no prior hit, T press or active tether. T stays available when the player wants to choose a web action directly.

Count a melee attack when one distinct striking animation starts, including automatic steps, arm attacks, misses and all levels. Count a multi-contact animation once. An automatic web counts only if a strand visibly leaves an appropriate wrist as part of that action and attempts a real attachment, interruption or force. A valid attempt can miss. Exclude manual T casts, T-directed follow-ups, Barrage, traversal, safety catches, decorative threads and unrelated background webs from the numerator. Keep T-directed **strikes** in the denominator. Also report successful attachments and impossible attempts. Test at least 60% of all starts on the representative R-led route and on the mixed route in the plan. Never invent an anchor or steal a held line to satisfy the percentage.

The following are all in scope. A trick is a physical action integrated with a suitable move. It has a cast, flight, attach or miss, a force/release point and recovery. The melee strand uses its own lifetime. It never drains the manual T cooldown, grants a free mark, spends a manual mark before damage or detaches a swing.

| Action | Required situation and consequence |
|---|---|
| Chest zip punch | Clear opponent beyond ordinary reach, out to 12 m. Cast from the free wrist, close by swept movement and punch on contact. |
| Reel kick | Exposed light opponent. A short tug brings them into the kick. A resistant target can draw the player in instead. |
| Web trip | Moving opponent with exposed feet. Catch the feet, interrupt the stride and sweep. |
| Pendulum kick | Clear overhead geometry or a real swing line. Travel on an arc, retain momentum, strike along the swept path. |
| Wrist interrupt | Catch the attacking forearm before impact. Interrupt that windup. A rifle disarm also removes the weapon from play. |
| Double pull | Two clear opponents. Pull toward the midpoint, stop at cover and check actual body collision once. |
| Launch and drag | Catch a launched enemy, web them downward, allow a follow-up on a genuine floor bounce. |
| Orbit strike | A clear side path around a target. Curve past the shoulder and strike from behind. |
| Wall restraint | A real wall behind the victim. Apply restraint only upon wall impact while the web is attached. |
| Twin-line drive | Two usable wrists and clear paths. Tension both lines and commit to one accelerated heavy contact. |

For a tap, preserve the 5 base damage and close push immediately. Keep the hit target as a short-lived grapple opportunity for 1.6 s. Give an in-flight second T one queued reel attempt. A blocked or missed shot cannot reel. On a tap a second T reconnects to the valid mark even during the 650 ms shot cooldown. A held line retains its own current expiry. Respect original reach, sight, weight, interruption and stalled-reel checks. No accidental punch at a bystander if a line breaks.

## Position, defense and payoff

- **No updraft on the Combat Training roof.** The entire deck, including its edges and the air above it, stays free of vent launches, airborne boosts and wind columns from arrival through combat, crew clear and rematches. A neighboring vent cannot lift the player over this roof. On entry, stop any continuing draft force and its cues while preserving incoming momentum. Keep jumps, launch pursuit, Arm Dash, web attacks, wings and updrafts elsewhere working normally.
- **Stay on the roof.** Keep the existing 15 m engagement and fast flyover checks. Start with 20% and 40% added swing propulsion and 60% jump lift with 45% added horizontal drive. Use actual support ahead to ease outward travel near the lip on the first catch. Give the second deliberate outward swing a way out. Count successful catches and releases only. An eight-second clock alone must not remove protection in an ongoing fight. Preserve incoming speed for attack damage. No invisible wall, forced teleport, camera sensitivity change or global traversal nerf.
- **Air.** On a launch allow a voluntary Space follow within 550 ms. A confirmed aerial hit can ease gravity for 180 ms. Success renews it, misses and landing end it. Let players catch, turn and throw a falling target, redirect into a second opponent, slam into a real floor or continue a juggle. Respect ceilings, walls, existing Arm Dash recharge and resistance.
- **Arms.** One shared combat style on all six kits. Move from roughly one in three eligible starts to five in twelve, a 25% relative increase. Include the arms in Heavy attacks and Full routes. Keep Raise, Hold, Control, Arm cross, Arm smash and fold, with visible tip contact required. No kit-specific moves or new input.
- **Guard.** H parries one frontal melee attack in the first 150 ms, then guards up to 900 ms total or two blocks. A parry opens a 600 ms counter on that attacker. Exhaustion opens a 450 ms punish window and requires release before rearming. A third blow, a flank or a bullet can get through. No automatic counters. Use R to punish. A timed R in the last 200 ms of a surviving get-up can counter an approaching attacker.
- **Encounter.** Keep the existing one-to-four crew control and default two. In a three-person test, field a brawler, a resistant enforcer and a rifleman. Retain coordinated pressure and enemy learning. A disarmed rifleman can brawl and cannot fire, reload or use the stock again that encounter.
- **Environment.** Dodge into a suitable wall to rebound. Prioritize the pendulum, disarm, collision throw, aerial interception, recovery counter and edge attack. For a ring-out, let the opponent fall, fire a visible safety web, arrest them below a real roof lip, leave them dangling for five seconds and then remove them. Award one defeat. Clear targeting, firing and collision immediately on rescue. Multiple opponents may fall. Never block the player, reset or rematch waiting for a rescue.
- **Finishers.** Proposed small prototype separate from U. Earn Focus by timing, defense and varied movement into hits. Break the chosen enemy's structure before the prompt appears. Use existing attack and reaction material for wall, air, disarm, reversal, collision, grounded and heavy outcomes. Brief camera emphasis and modest slow motion only on confirmed impact. No attack-count trigger, compulsory cutscene, new ultimate or boss phase.

## Approval and proof

The [implementation plan](../plans/2026-12-28-rooftop-combat-redesign.md) records the checkpoints. Validate on the real roof with active enemies as well as controlled targets. Report distinct sources, variants, visible automatic webs, successful attachments, link success, misses, first-swing safety, intended escape, regrouping, clean-up and native rendering. Report any motion or mechanic that remains unproven. A reel of selected cuts alone cannot establish how the fight feels.
