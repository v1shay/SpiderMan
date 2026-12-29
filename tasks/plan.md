# Implementation Plan: Henry, real hitboxes, R melee and T webs

**Current review** — [Rooftop combat extension](#rooftop-combat-extension) and [tasks 9–29](todo.md#rooftop-combat-extension). The original plan is preserved below.

Supersedes the strike, target, tag and Web Barrage parts of `COMBAT-PLAN.md`.

## Overview

The rooftop dummies become Henry, the mercenary. He gets a real hitbox: capsules
that follow his bones. Every R strike and every T web is tested against those
capsules, and the part that was hit decides the damage, the reaction and where the
web sticks. R picks its animation from where the player stands relative to Henry.

## What the files showed

- Henry has 14,093 triangles, 18 joints and 18 takes. The takes are stance, aim,
  crouch, eight runs, two turns, two jumps, kneel, stand up and one headshot death.
- He has no flinch, stagger, launch or stun. Those come from the Spot, Gwen and
  Homemade takes already in the repo, retargeted onto his skeleton.
- He is modelled about 1.6x too large and faces backwards. The bake corrects both.
- His rig has no Spine1 or shoulder joints, so the runtime retargeter would lose
  their rotation. His clips are combined and baked offline instead.
- The branch currently ships every raw GLB in `game/`, so each player downloads
  them at boot. The game only needs the baked clips.

## Architecture Decisions

- **Capsules, never mesh colliders.** Eleven per body: head, chest, hips, and upper
  and lower arms and legs.
- **One shared table.** Bones, radii and damage scales are stored once for all
  enemies. An enemy adds no physics nodes and no copied hitbox data.
- **Cheap check first.** A distance check rejects far targets. Capsules are read
  only while a strike or web is live, against bones the animation already posed.
- **Swept attacks.** The fist or foot is tested along its path since the last tick,
  so a fast hit cannot skip through a body.
- **No pool or grid yet.** With two enemies and at most one live attack there is
  nothing to pool. A grid is worth adding when enemies number in the dozens.
- **Easy helps the player reach, not cheat.** The lunge carries the limb to the body
  and the attack capsule is wider. A miss is still a miss.
- **One row per move.** A new animation is a line in `moves.gd` plus its name in a
  position pool. No controller change.

## Controls

| Input | Result |
| --- | --- |
| R | Strike chosen by distance, side, height, Henry's state and the last move |
| WASD + R | Directional strike |
| Tap T | One web shot. It sticks to the part it hits |
| Hold T | The web stays attached as a line |
| T again on the line | Light: Henry flies to you. Heavy: you fly to Henry |
| R on the line | The same pull, finished with a strike |
| U | Empty until the ultimate is chosen |

## Task List

See `todo.md`.

## Risks and Mitigations

| Risk | Impact | Mitigation |
| --- | --- | --- |
| A flashy take swings over Henry's head | High: looks like a whiff | Test every move against the real capsules at its authored reach |
| Borrowed reactions distort Henry | Medium | Render every baked clip on his mesh before wiring it |
| Freeze frames feel like lag | Medium | Keep them under 0.2 s and pause only the two fighters |
| Another chat edits the same files | High | Work in a separate worktree and merge once |
| Henry's licence | High for a public repo | See below |

## Open Questions

- Henry is under the Sketchfab Standard licence, not CC-BY. Check that it allows
  the raw model to sit in a public GitHub repo. It is already pushed there.
- Which web-hit animation replaces the current T take?
- Which animation is the ultimate?

---

## Rooftop combat extension

**Implementation approved · December 28, 2026 · baseline `5bffb5c` on `feature/rooftop-combat-redesign`.** This section extends the same Henry, R and T encounter. It supersedes the historical control table above for this pass. The [existing design](../docs/superpowers/specs/2026-12-28-rooftop-combat-redesign.md), [inventory](rooftop-animations.md) and [measured baseline](../docs/rooftop-verification.md) describe the starting point. Preserve the earlier checklist, old training branch and production. No merge, deployment, ultimate redesign or city-wide timing change is part of this pass.

### What the player should feel

An attacker commits to a kick. You double-tap sideways just before it reaches you. The kick passes through the space you vacated, time eases down and your character automatically answers with a dodge attack if the attacker is still close. The attacker plays the specific response when the counter connects. If another fighter hits you halfway through a throw, both participants break free and you react to that new blow. In the same fight you can hold T over a rifle, turn toward a second enemy and release T to send the rifle at them.

| Input | Decision |
| --- | --- |
| Double-tap W, A, S or D | Keep the 250 ms double tap and eight ordinary dodges. A perfect melee dodge earns a parry and automatically attempts a compatible counter within reach. No extra R press. |
| H | Remove it from combat completely, including held block, prompts, exhaustion, lockout and finisher checks. Keep enemy defense and structure. |
| Automatic finisher | After a clean final contact, check the same opponent at the end of the performance. Attempt once per opening. Q and mouse remain traversal. |
| Tap or hold R | Keep the charge tiers, kicks, arm hits and linked routes. Include new authored web performances on R alone. |
| Tap T, T again, T + R | Preserve the enemy shot, reconnect, reel and melee branches. Holding on an enemy body retains the existing tether. |
| Hold T on a highlighted loose object or weapon, then release | Pull it toward the player. Aim freely while holding. Release throws toward the reticle. Keep F carry separate. |
| Space and traversal | Preserve launch follow, Arm Dash, intentional escapes, safety webs, normal traversal and the vent-free deck. |

### Timing and complete performances

There are three different ways to lose motion. [The baker](../tools/combat/bake_extra.gd) saves selected source frames, [Moves.fit](../game/combat/moves.gd) fits a span to a duration, and [Links.ready](../game/combat/links.gd) originally let a Light link leave after 25% of recovery. Before this pass, Reel catch used frames 0–17 of a 1.333 s take and played the span in 0.40 s before charge scaling. Changing only the playback rate cannot bring the missing frames back.

- Inventory every playable span, including older banks, every multi-hit beat, enemy strike, reaction, dodge, arm pattern, web shot, grapple and finisher. Record source seconds, saved span, fitted seconds, actual visible exit and reason. Review the shortest retained spans first. Correct the source window before adjusting the speed. Preserve the windup, every intended contact, release, follow-through and return to balance. Treat a separate move, loop or menu idle in a long source as a separate segment. Document every exception to full source playback.
- **Proposed first tuning** is 0.90× existing combat playback for both fighters. Preserve relative tier speeds and Easy/Hard differences. Apply each rate once. Pair fitted pose, contact, grip, release, arm tip and reaction clocks. Preserve physical travel distance, clearances, hit budgets, aerial pursuit and response windows. Recheck all profiles against moving opponents. Keep out-of-combat animation and simulation at their current speeds.
- Without new input, play through the complete performance. For buffered R, T and automatic links, use a reviewed exit marker after the last meaningful motion. Default to the end. Cross-fade only the settling tail. Remember one accepted follow-up through that exit, including long recoveries. A deliberate evasive or traversal cancel, real interruption, broken hold or loss of support takes priority and cancels unplayed damage. Preserve R thresholds of 120/300/500 ms, 220 ms T hold and 250 ms double-tap in wall time.
- **Proposed cinematic tuning** is a 50 ms ease into 0.55×, 140 ms at that rate and a 110 ms return, with a shared 2.5 s real-time cooldown. Trigger on a confirmed perfect dodge, a damaging final Heavy or Full beat that launches, knocks down or breaks structure, a high-impact object hit or a confirmed finisher. One event per action. Skip misses, soft taps, rejected hits and repeated beats. Absorb existing finisher emphasis and hitstop into one sequence. Keep the camera steerable. Preserve the normal camera on reset, cancel, pause, death, suit change and exit.
- Slow the combatants, their reactions and linked movement together, including active strands, projectiles and collision sweeps. Keep input sampling and camera control responsive. Godot's animation players, manual advances and character movement have different time sources. Verify actual displacement at both physics rates, especially automatic enemy playback and `move_and_slide()`. No global engine time change. Keep combat timers aligned with the action they govern and avoid slowing a timer twice.

### Defense and earned finishes

- **Proposed timing** uses dodge age 50–150 ms inclusive for a perfect melee evade within the existing 50–320 ms avoidance window. Keep the exposed startup and recovery. Test the attacker's actual swept joint against the current player capsule and the short-lived capsule at dodge departure. The latter is evidence for a near miss only. Require a live committed melee strike, valid approach, sight and the original contact window. A bullet, distant swing, wall, already-spent strike or empty dodge awards nothing. Detect before the early return in `training.hurt`. A clean sidestep can avoid that function entirely.
- Spend each attack event and each dodge reward at most once. Keep the existing 20 Focus and 25 structure reward for a successful defensive read. At the first safe dodge transition, check the original attacker against the fitted counter's reach, height and clear path again. Continue into a dedicated attack automatically if valid. Otherwise finish the evade. No target swap, teleport, free hit, extra charge or recursive counter. A fresh movement cancel or incoming hit can stop it. Keep the separate get-up R sweep.
- Use one fading threat cue at the attacker, then a quick confirmation on success. Remove the duplicate header and counter countdown. No finisher prompt or dedicated input. Require 50 Focus, broken structure, a clear target within 2.5 m and the existing contextual conditions. Heavy finishes still need both hits. Spend Focus on confirmation only. Q always goes to traversal. Invalid attempts never swallow the next legitimate strike.

### Paired reactions in both directions

The [Studio catalog](https://smv2-motion-studio.v1shay.chatgpt.site/?suit=homecoming#N1923) lists 146 paired victim records across 109 families. Its family ID groups related motion. It supplies no explicit attacker-to-victim key. Before this pass Henry picked mostly by hit strength and zone, and the player alternated light flinches. Neither path carried the exact attack and beat through every damage call.

1. **Find the matches.** Audit all 146 entries against the complete playable move inventory in both directions. Include special damage paths, seven enemy melee strikes, gunfire, all 17 existing multi-contact moves, equipped arms, dash, webs, counters, throws, finishers and new objects. Track exact partner, unpaired, incompatible and unresolved separately. Record why a candidate was rejected. Unresolved candidates stay visible in the coverage report.
2. **Verify a pair.** Key it by attacker and defender rig roles, source, move or cut, contact index and supported state. Store both clips, mirror relationship, contact points, offsets, approach, grip, release, landing and exit markers. Check contact and trajectory on the fitted rigs. Require matching physical events within one physics tick and visible grip separation within a proposed 10 cm during a locked hold. Distinct durations can have different lead-ins and exits. Align event markers without stretching a whole clip to match a name.
3. **Resolve each real hit.** Carry the actual strike identity and beat through damage resolution before either actor clears its move. A verified pair always wins over random flinches, generic weight or zone reactions and repeat suppression on an accepted hit. Preserve HP, resistance and repeat damage rules. Include lethal hits and knockdowns, then hand off to the correct terminal state. Play one continuous victim track across scripted multi-hits where appropriate. Never restart it on each contact. A miss or immune hit cannot start a victim performance. For an unpaired strike use the best compatible directional, height and zone response and record the fallback.
4. **Protect synchronization.** For constrained throws, confirm the catch before binding the two bodies. Let the paired animation own the grip until release. Check space and support before commit and on each sweep. If the exact choreography cannot fit, select another valid action before commitment. Never force a body through a wall or off a support to rescue a clip. On an outside hit to either participant, stop both tracks, release any constraint and play the new hit's matching reaction on its recipient. The other participant recovers or falls safely. Cancel all unplayed damage and unearned costs. Handle death, rescue, reset and lost targets through the same cleanup.
5. **Prove coverage.** Replay every verified pairing on the appropriate recipient, including reversed roles where authored. Gate on 100% of eligible confirmed pair events playing the correct response, zero silent fallbacks, zero duplicated hits and a separate count of genuinely unpaired moves. Never count an empty mapping as success. Require demonstrated synchronized reactions in each direction.

### Motion Studio shortlist

I checked the Controller, Gameplay, Micro motion and Source rig metadata in [Motion Studio](https://smv2-motion-studio.v1shay.chatgpt.site/?suit=homecoming#N1950). These are leads for audition. None has been newly imported or certified as a synchronized performance. For each addition, select in Studio first. Match project-provided or authorized source material by rig, take and duration, then check the matching spiderCDN path and SHA-256. Check bind poses and retargeting on both skeletons. Compare normalized limb paths including mirrored motions against the current bank. Count one distinct performance per source family after checking actual paths.

| Studio ID | Rig | Take and seconds | What to audition |
| --- | --- | --- | --- |
| N1950, N1993 | S | DodgeAttack2 1.300, SuperDodgeAttack 0.967 | Forward and diagonal evasive counters. Check whether each includes its own dodge before splicing. |
| N1934, N1923 | S | AirThrow 3.333, SpiderAirThrwVictim 2.267 | Candidate grip and release pairing. Verify the shared interval. |
| N1985, N1922 | S | SuperAirThrow 2.000, SpiSprAirThrwVictim 1.133 | Second candidate pairing. No new ultimate binding. |
| N2003, N1924 | S | ThrowMale 2.000, SpiderThrowVictim2 1.033 | Ground throw and landing test. |
| N2001, N2002 | S | SwingAttack2 1.733, SwingSuperAttack 1.000 | Two possible swing-assisted attacks. N2002 carries a related-motion flag. |
| N0947, N1597 | HZ, P | WireSwingAttack2 0.833, SwingAttack 2.000 | Returning swing and lateral aerial strike candidates. |
| N2011, N6252 | S, V | WebZip 2.000, WireExtend 2.000 | Zip and extension transitions. N2011 carries a caution flag. N6252 has no verified independent hit. |
| N1971, N1932, N6170 | S, S, VM | RangedPickup 1.667, WieldThrow 1.500, WieldThrow 1.216 | Pull, gather and aimed release. Check prop size and both grips. |

Rig keys are S = `spider-man-marvel-nemesis-psp-animated`, HZ = `hazmat-marvel-nemesis-psp-animated`, P = `paragon-marvel-nemesis-psp-animated`, V = `venom_gameplay` and VM = `venom_moves`. The current GLBs do not cover every candidate rig. Prove the source skeleton and binding before committing a move to a route. Use additional compatible Studio candidates if a lead fails. N6146 shares F6143 with installed N6241, N6150 shares F6150 with N6251, and N2837 shares F2837 with N6253. Exclude those duplicates.

### Web combat and throwable objects

- Aim for at least **three new distinct web attack performances** across a close R exchange, a swing or aerial R attack and a deliberate T-to-R route. This is a proposed minimum, subject to validation. The close option must work on the open rooftop without an overhead anchor. Each needs a distinct body action and real web interaction, with the correct reaction on confirmed contact. Preserve the existing ten physical techniques and the 60% automatic R-web floor on each established route. Continue reporting visibility duration, misses and unique body sources separately.
- Start with visible loose rocks on supported rooftop positions, a throwable rifle and nearby movable props such as loose crates. Use individually owned objects, existing carry metadata where available and a small arena registry. Fixed scenery, batched city meshes and ordinary climbable rocks stay in place. The existing F carry and streamed tile owner must never both own the object. Preserve original transforms, layers, visibility and stream lifetime on cleanup.
- **Proposed selection** uses the closest unobstructed hit along the reticle within 12 m, checked from the wrist too. Only an explicitly highlighted object or exposed rifle takes the object route. A normal enemy body retains its T behavior. Keep the initial target stable during the hold. Preserve a pending enemy reel, combo input, owned swing hand and manual web cooldown. Do not let a provisional tap damage an enemy and also steal a gun. A quick T stays a shot. Once the 220 ms hold commits, release during reel stores the release aim and throws at the first legal release frame after the catch. A broken line or invalid catch cancels safely.
- A successful disarm takes the rifle from its live hand transform, stops firing and reload, and hands off exactly one physical object. A blocked shot leaves the weapon with its owner. Do not manufacture guns when the crew initializes unarmed. Aimed release uses the current reticle in 3D, an arc from the actual held object, swept cover and moving hitboxes. Apply one impact with weight-appropriate stagger and impulse, including paired feedback when available. Misses can land on a safe surface. Interruption, pause, suit swap, rematch, exit, object loss and edge falls must leave no ghost collider, duplicate prop, active throw or stuck strand.

### Delivery order

The [extension checklist](todo.md#rooftop-combat-extension) owns the implementation tasks. Work from the current redesign branch. Keep the previous checklist and its historical merge instruction outside this pass.

- [x] Tasks 9–11 establish the playback baseline, partner inventory and first fitted assets.
- [x] Tasks 12–14 restore motion, synchronize tempo and protect combo exits.
- [x] Tasks 15–17 enforce matching reactions for both roles and interruptible holds.
- [x] Tasks 18–20 fit dodge attacks, recognize perfect timing and replace the H controls.
- [x] Tasks 21–23 add automatic counters, cinematic timing and validated web performances.
- [x] Tasks 24–26 make the new web attacks playable and add rock and rifle throws.
- [x] Tasks 27–29 integrate movable props, check special reactions and run the packed rooftop scenarios. See the [verification limits](../docs/rooftop-verification.md#scope-and-limits) for outstanding visual checks.

Asset research and playback measurement can start together. Once the contact record is fixed, the two recipient integrations can proceed separately. Keep one integration owner for `training.gd`. Review the playable result after each group. Implementation approved. Record verification at each checkpoint.

### Risks and review decisions

| Risk | Mitigation |
| --- | --- |
| Longer actions lose inputs or miss moving targets | Preserve a deliberate queued input and retest launch, counter, attack and landing events at 60 and 120 Hz. |
| Studio tags overstate coverage | Audit all pair candidates and distinguish playable, unavailable, rejected and unpaired entries. Keep full-source provenance. |
| Slow motion creates free hits or stutter | Use one owner for impact timing and test the entire crowd, effects and camera through interruptions. |
| Object pulls steal T or F | Preview the selected target and resolve one owner before damage, disarm or grab. Test both input orders. |
| Visual scope drifts into city changes | Keep this inside rooftop combat, measure rendering and pack cost, and preserve the existing display and streaming settings. |

**Approved implementation** — The player selected removal of H, automatic in-range dodge counters, shared cinematic cooldown, aimed release throws and third-party interruptions. Finishers are automatic. The 0.90× pace, timing windows, impact thresholds, prop range and minimum new move count are proposed starting values. The source review must establish which specific pairings are usable.
