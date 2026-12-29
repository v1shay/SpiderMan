# Rooftop Web Choreography Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the two fighters rise together, let ordinary melee move them around each other on a live web and give decisive impacts room to read.

**Architecture:** Select the two performances and their travel path before starting a contextual R move. Reuse the existing strike, damage, web attachment, input and interruption logic. Give the camera and local combat clock a common real-time impact event.

**Tech Stack:** Godot 4.7, GDScript, AnimationLibrary, Python 3.10+, Node 20+, desktop and compact WebGL 2 exports.

**Spec:** [Rooftop combat study and playable goals](../specs/2026-12-29-web-choreography.md)

## Global Constraints

- Work on `feature/web-choreography` from `9b8bcb3`. Leave the comparison branch, production and deployment alone.
- Preserve R thresholds of 120/300/500 ms, costs 5/10/18/18, Full routes, 46 m T range, 35% aim boost, T–T, T–R, R–R–T, R–T–R, held T at 220 ms, Space, Q, double-tap dodge, earned finishes and roof safety. No gadget bindings or ultimates.
- Use original keyed tracks and existing project assets. Keep full authored follow-through unless interrupted. Count unique paths separately from mirrors. The pair audit uses Studio catalog metadata only.
- Validate at 60 and 120 Hz. Keep animation, movement and reaction on one combat clock. Measure key holds, camera recovery and impact envelopes in real time. Keep city speed, resolution and population unchanged.
- Proposed tuning below is for the first playtest. No new damage or Focus for attaching a strand. Award each confirmed beat once through the current strike rules.

## Review Focus

1. A second W and R arrive on opposite sides of a physics tick. The intended launch still works and a plain forward dodge remains immediate.
2. A ceiling, lethal hit or interrupted uppercut prevents pursuit. The player stays grounded and the buffered strike cannot follow a stale target.
3. Another fighter hits either actor halfway through a throw. The new reaction takes over with no phantom release.
4. A web crosses a bystander on the way to a wall. Only the unobstructed segment can stagger, once per action.
5. A finisher follows a slowed hit beside a wall. Both actors remain visible and leaving the fight restores the camera and clock.

---

## File map and verification commands

Paths below are relative to the repo root. `game/combat/training.gd` remains the owner of input, action selection and contact. `air_combat.gd` owns pursuit. New `game/combat/web_exchange.gd` owns paired motion and phase boundaries. `melee_web.gd` keeps strand ownership. The special and pair bakers own authored poses. `impact_time.gd` supplies timing to traversal's existing camera. The tasks share this one encounter and can land separately.

Run the following shell setup once. Set GODOT to the local 4.7 executable if it is outside PATH. Each suite must exit zero with zero failures and no script errors. A fixed render rate alone does not change physics. Set `Engine.physics_ticks_per_second` in each new fixture to the tested rate, advance by `1.0 / hz` and restore it afterward.

```sh
export GODOT="${GODOT:-godot}"
run_combat_checks() {
  for suite in "$@"; do
    for hz in 60 120; do
      "$GODOT" --headless --fixed-fps "$hz" --path game --script "$PWD/tools/${suite}_test.gd" || return 1
    done
  done
}
```

After any key edit in Tasks 2–4, run the following from the root. Reuse one Studio metadata snapshot for all three tasks. Expect both banks to save, the contact map to include the new beats and the 146 source victim records to retain their reviewed status. Inspect unexpected catalog changes before updating the audit.

```sh
export STUDIO_CATALOG="$(mktemp)"
curl -fsSL 'https://smv2-motion-studio.v1shay.chatgpt.site/catalog.json?v=sp1' -o "$STUDIO_CATALOG"
rebuild_exchange_banks() {
  for bank in special pairs; do
    "$GODOT" --headless --path game --script "$PWD/tools/combat/bake_${bank}.gd" || return 1
  done
  "$GODOT" --headless --path game --script "$PWD/tools/combat/audit_pairs.gd" -- "$STUDIO_CATALOG"
}
```

### Task 1: A directed launcher takes both fighters up

**Files:** Modify `game/combat/{training,air_combat,dodge,display}.gd`, `tools/{combat,rooftop}_test.gd` and `COMBAT-MASTERY.md`.

**Interfaces:** Consume `body.combat_follow(point: Vector3) -> bool` and `air.pursue(who: Node, body: Node) -> void`. Add `Dodge.launch_chord(now_ms: int) -> bool` and `Training._follow_hit(who: Target) -> bool`. Preserve `try_follow_launch() -> bool` for manual fallback.

- [ ] **1.** Replace the opponent-only expectation in `_air_exchange()` with `check(not roof.body.grounded and who.velocity.y > 0. and roof.body.velocity.y > 0. and roof.air.partner == who, "rise together")` after a 60 ms W + R hit. In `_launch_chord()`, test R on the second W and 16, 80 and 81 ms later, across a physics tick and in reverse key order while R is held. Through 80 ms expect one launch and one debit. At 81 ms or without R expect the ordinary dodge. A/D/S dodge timing stays unchanged.
- [ ] **2.** Add `_pursuit_failure()` for a miss, defeated or resisting opponent, an incoming interruption and failed clearance. Give LinkPlayer a controllable `follow_clear` flag defaulting true. Assert grounded player and null partner in each failure. Restore clearance on a surviving launch and retain the existing 720/721 ms Space boundary. Verify a queued R survives a legal ascent and cannot retarget a dead opponent automatically.
- [ ] **3.** Run `run_combat_checks rooftop`. Expect the current uppercut to leave the player grounded.
- [ ] **4.** Record the second W on the real input clock. Let a valid R chord convert a pending or just-started forward dodge before a perfect evade has been claimed. Stop remaining roll travel without undoing completed travel. Check this before the pending-dodge rejection in `handle`. Keep the original R timestamp and resolve direction on release. Never consume an active manual T route.
- [ ] **5.** At the final clean launch contact of a grounded directed W strike below Full, check live target, clear path, no tether and no competing grab. Use the existing capsule sweep in `combat_follow`. On success set the partner, consume optional pursuit and retain queued R, clip age and reaction. Avoid the manual helper's sequence cancellation. For simultaneous takeoff match vertical velocity to the launched body instead of clamping both to the late Space catch speed. Keep the pair within 1.2 m vertically through the next contact. Show the air prompt on success and Space only on legal fallback. Update the guide.
- [ ] **6.** Run `run_combat_checks rooftop combat henchman`. Expect at least two airborne contacts with repeated R and no Space against each weight on a clear fixture. Confirm a released W and a continuously held W both work. Add the held-key case with actual press and release events in the exported run since the link fixture does not update the global key state.
- [ ] **7.** Commit with `git add game/combat/{training,air_combat,dodge,display}.gd tools/{combat,rooftop}_test.gd COMBAT-MASTERY.md && git commit -m "Follow a confirmed forward launch without a jump input"`.

### Task 2: Make the second strike cross behind a standing opponent

**Files:** Create `game/combat/web_exchange.gd` and `tools/web_exchange_test.gd`. Modify `game/combat/{training,melee_web,moves,reactions,target}.gd`, `tools/combat/{bake_special_keys,bake_pairs}.gd`, `tools/combat/reaction_pairs.json`, `game/combat/{special_v1,paired_takes}.res`, `game/combat/SOURCES.txt` and `tools/special_moves_test.gd`.

**Interfaces:** Use `_link_roof()`, `_press_r(roof, ms, direction)`, `MeleeWeb.begin(technique: String, arena: Node, who: Node, other: Node = null) -> bool`. Training owns `exchange` with `select(arena: Node, who: Node) -> String`, `begin(arena: Node, who: Node, move: String) -> bool`, `step(arena: Node, dt: float) -> void`, `clear() -> void`, `active: bool` and `behind: Node`. Add `Target.end_exchange() -> void`.

- [ ] **1.** Extend `combat_test.gd` in the new suite. In `_pass_behind()` place a standing light 1.25 m away, tap R twice within the 1.15 s link window and require `check(before.dot(after) < 0. and after.length() >= .8 and roof.exchange.behind == who, "crossed behind")` using flat player offsets from the target. Check a live strand before crossing, a swept rear hit and the paired turn. Repeat with narrow feet, heavy weight, a blocked exit, a ledge and a manual T string. Require outside travel for the first two when clear and safe ordinary fallback otherwise.
- [ ] **2.** Run `run_combat_checks web_exchange`. Expect missing exchange state or no crossing.
- [ ] **3.** Author original Slide through and Outside kick tracks and receiving step/turn poses. Use 30 Hz keys. Slide casts at frame 3, lowers through the opened stance at 12, plants behind at 19, strikes with the right hand at 23 and settles at 32. Outside kick pivots around the free flank at 12, strikes with the right foot at 20 and settles at 29. Bake both sides using existing mirroring. Register contextual takes, reaction beats, digest and full durations. Include the new names in Moves.SPECIAL_ATTACKS via an EXCHANGE_ATTACKS list so ordinary inventory stays at 84. In the special bank test derive bank size from the attacks plus three gestures. Use moving-path assertions for EXCHANGE_ATTACKS and keep every stationary test for the old set.
- [ ] **4.** In `_request` select before ordinary playback for a second clean neutral Light within 1.0–1.9 m on the same standing target. Preserve manual strings, finishers, Full, arm reservations and dodges. Offer the pass on the first legal link, then alternate with ordinary eligible links. Recheck both ankle paths and head clearance using sampled poses. Preview the entire route with world sweeps, occupied-body checks and floor support. Sweep each step again during playback. Exclude only the participating body from the abstract occupancy test. Never disable world collision.
- [ ] **5.** Drive both clips from the same normalized source time. Attach at the actual wrist, wait for a confirmed catch before crossing and keep tension through the plant. Give the exchange sole travel ownership in `_advance` and defer the usual reel, lunge, timeout and automatic release while active. Resolve the strike via the normal limb sweep and `_land`. Save the rear opportunity on contact for 1.15 combat seconds. Clear it on switching target, interruption, departure or expiration. Restore control without snapping either actor.
- [ ] **6.** Run `rebuild_exchange_banks`. Run `run_combat_checks web_exchange special_moves paired_reaction melee_web`. Require complete receiving poses, rear contact and no damage through cover.
- [ ] **7.** Commit with `git add game/combat/{web_exchange,training,melee_web,moves,reactions,target}.gd game/combat/{special_v1,paired_takes}.res game/combat/SOURCES.txt tools/{web_exchange,special_moves}_test.gd tools/combat/{bake_special_keys,bake_pairs}.gd tools/combat/reaction_pairs.json && git commit -m "Cross behind a standing target on a tensioned web"`.

### Task 3: Add an over-shoulder throw and a rotating crowd throw

**Files:** Modify `game/combat/{web_exchange,training,melee_web,target,environment,moves,reactions}.gd`, `tools/combat/{bake_special_keys,bake_pairs}.gd`, `tools/combat/reaction_pairs.json`, `game/combat/{special_v1,paired_takes}.res`, `game/combat/SOURCES.txt` and `tools/web_exchange_test.gd`.

**Interfaces:** Consume Task 2's `behind` and `step`, `environment.throw_body(who: Node, defeated := false) -> void` and `sweep(rig: Skeleton3D, from: Vector3, to: Vector3, radius: float, skip := 0) -> int` on Hitbox. Add `WebExchange.release(arena: Node, velocity: Vector3) -> void` and `WebExchange.sweep_line(arena: Node, wrist: Vector3, end: Vector3) -> void`.

- [ ] **1.** Add `_shoulder()` for R–R–R against a light. Require `check(peak > shoulder_y and start_side.dot(end_side) < 0. and releases == 1, "over shoulder")` using the victim's hips and flat offsets from the player during the throw. In `_break_pair()` hit each participant separately before release. Require `check(not roof.exchange.active and not who.gripping and releases == 0, "interrupted")` and the incoming reaction after another two seconds. Include swing, dodge, jump, target loss and heavy resistance.
- [ ] **2.** In `_line_sweep()` exercise both lateral directions with a third body intersecting only the line, only the carried body, both, neither and behind cover. Require stagger counts `[1,1,1,0,0]` per bystander and no bonus damage. Require one rescue on a real knockoff.
- [ ] **3.** Run `run_combat_checks web_exchange`. Expect no shoulder release or crowd stagger.
- [ ] **4.** Author Shoulder pull and Circle throw with matched receiving tracks. Cast on frame 3, establish tension by 8. First route plants and rolls the victim above the shoulder at 19, releases forward at 25 and recovers by 36. Second carries the victim through a clear 135° arc with a 1.6 m radius, releases tangentially at 28 and recovers by 40. Use continuous swept travel, authored wrist anchors and one release impulse of 9 m/s horizontally and 3 m/s up. Register the new tracks and run `rebuild_exchange_banks`.
- [ ] **5.** Select Shoulder pull on the next same-target neutral Light after the pass. Select Circle throw on A/D + Light or Medium against an upright light with another opponent within 3.8 m and a safe arc. Allow other attacks when preflight fails. Preserve aimed T, R–R–T and ordinary target switching. Include the exchange partner in Training.interrupt_pair. Stop paired ownership on either incoming hit before applying its reaction. Never apply a deferred throw after cancellation.
- [ ] **6.** Sweep the taut line between successive wrist and attachment positions with a 0.06 m radius and subdivisions at most 0.06 m apart. Clip to world cover. Share per-action struck IDs with body collision and hand off released travel to the environment and rescue systems. A bystander staggers for 0.28 combat seconds. The primary throw receives one confirmed damage beat at release.
- [ ] **7.** Run `run_combat_checks web_exchange paired_reaction rooftop melee_web throwable`. Expect the five stagger outcomes at both rates, one debit per manual action and no retained grips or lines.
- [ ] **8.** Commit with `git add game/combat/{web_exchange,training,melee_web,target,environment,moves,reactions}.gd game/combat/{special_v1,paired_takes}.res game/combat/SOURCES.txt tools/combat/{bake_special_keys,bake_pairs}.gd tools/combat/reaction_pairs.json tools/web_exchange_test.gd && git commit -m "Carry and release webbed opponents through swept throw paths"`.

### Task 4: Let aerial R recover distance and continue after a bounce

**Files:** Modify `game/combat/{air_combat,web_exchange,training,target,moves,reactions,display}.gd`, `tools/combat/{bake_special_keys,bake_pairs}.gd`, `tools/combat/reaction_pairs.json`, `game/combat/{special_v1,paired_takes}.res`, `game/combat/SOURCES.txt` and `tools/{web_exchange,rooftop}_test.gd`.

**Interfaces:** Use `air.chasing(who: Node, body: Node) -> bool`, `air.lift(who: Node, body: Node) -> void` and Task 2's exchange. Add `AirCombat.air_route(who: Node, body: Node, direction: int, tier: int) -> String` and `AirCombat.bounce_used: bool`.

- [ ] **1.** In `_air_reel()` press W + R then neutral R with a 2.8 m drifting partner. Check `attached_before_travel and gap_at_contact <= 1.4 and airborne_hits >= 1`. Break the line behind a wall and require no pull or knee damage. In `_bounce_link()` use S + R, wait for real ground contact and tap R. Check `bounces == 1 and follow_hit and not who.ground_bounce`. Repeat the slam, interrupt before landing and try over a roof edge. Require zero additional bounces.
- [ ] **2.** Run `run_combat_checks web_exchange`. Expect no dedicated midair pull.
- [ ] **3.** Author and register Air reel knee and Downward yank with complementary receiving poses. Cast at frame 2. The knee pulls a light inward or pulls the hero to a heavy, contacts at frame 14 and recovers at 24. The yank pulls down at frame 13 and follows through to 25. Run `rebuild_exchange_banks`.
- [ ] **4.** Call `air_route` before the existing intercept selection only for a live pursuit. Choose the knee at 1.9–4 m on neutral Light, cap relative closing speed at 12 m/s and require a real contact to refresh lift. Choose the yank for S + Light on a light opponent. Use the existing downward impulse and floor bounce. Spend the rebound once per pursuit and keep the partner in range for a 0.45 combat-second follow-up. Reset on a fresh ground launch. Preserve ordinary short juggles, Medium catches, redirects, manual web lines and free-flight Arm Dash. Show the rebound prompt only while usable.
- [ ] **5.** Run `run_combat_checks web_exchange rooftop combat paired_reaction`. Expect two or more airborne hits without Space for both weights on an unobstructed route and no forced pursuit after changing targets.
- [ ] **6.** Commit with `git add game/combat/{air_combat,web_exchange,training,target,moves,reactions,display}.gd game/combat/{special_v1,paired_takes}.res game/combat/SOURCES.txt tools/combat/{bake_special_keys,bake_pairs}.gd tools/combat/reaction_pairs.json tools/{web_exchange,rooftop}_test.gd && git commit -m "Recover a drifting aerial target and link one grounded rebound"`.

### Task 5: Give the strongest hits distinct timing and framing

**Files:** Modify `game/combat/{impact_time,finish,training}.gd`, `game/traversal.gd` and `tools/{combat,rooftop}_test.gd`.

**Interfaces:** Extend the combat clock with `trigger(kind: String = "impact") -> bool`, preserving `tick(dt: float) -> float` and `reset() -> void`. Add `Traversal.frame_impact(point: Vector3, push: float) -> void` to the real body and LinkPlayer. Reuse `camera_clearance(from: Vector3, to: Vector3) -> Vector3`.

- [ ] **1.** Replace the single plateau in `_impact_clock()`. Sample at 100 ms with `check(is_equal_approx(clock.scale, expected), kind)` and at the end with `check(clock.scale == 1., "restored")` for every row below. Check a finish can supersede a launch at 300 ms, a second finish cannot restart it, and an ordinary trigger fails until 2.5 real seconds after the latest accepted trigger. Assert a miss and a routine Light start no effect.
- [ ] **2.** In `_framing()` stage a finishing blow near a wall. Check both chests project inside the viewport with 8% margin on an open lane, no camera penetration and `body.combat_push == 0. and body.combat_scale == 1.` after exit, pause, incoming interruption or restart. Add a real-time input fixture independent of the combat-time substitution in `_link_roof()`. Check a 120 ms R is Medium and a 220 ms T still holds during a finish.
- [ ] **3.** Run `run_combat_checks rooftop`. Expect the previous 0.32× plateau or a suppressed finish.
- [ ] **4.** Implement these envelopes on the real clock. Keep 0.78× base playback and existing tier adjustments. Use smooth ramps and no extra freeze on top of current hitstop.

| Trigger | Minimum scale | In / hold / out in ms | Forward camera limit |
|---|---:|---|---:|
| Perfect dodge, player launch | 0.25× | 50 / 420 / 180 | 0.20 m |
| Clean Heavy or Full final contact, structure break, major prop hit, confirmed throw release or slam landing | 0.18× | 50 / 600 / 250 | 0.45 m |
| Confirmed final finisher contact | 0.10× | 60 / 800 / 340 | 0.75 m |

- [ ] **5.** Give the finisher priority once per committed finish. Ramp from the current scale. Move camera push ownership out of Finish. After normal camera follow, bias toward the midpoint of the two chests, limiting yaw correction to 8° and checking clearance. Restore the normal camera if framing fails or the player aims, swings or moves the camera. Cancel on interruption or exit. Keep shot targeting and traversal responsive. Avoid global time scaling.
- [ ] **6.** Run `run_combat_checks rooftop combat_timing paired_reaction throwable web_exchange`. Require the plateau, recovery and priority assertions at both rates. Review a normal-speed capture with a launch immediately preceding a finisher.
- [ ] **7.** Commit with `git add game/combat/{impact_time,finish,training}.gd game/traversal.gd tools/{combat,rooftop}_test.gd && git commit -m "Frame both fighters and reserve the deepest slowdown for finishers"`.

### Task 6: Verify the encounter through ordinary inputs

**Files:** Modify `tools/melee_web_test.gd`, `COMBAT-MASTERY.md`, `FIGHTING-SYSTEM.md`, `tasks/rooftop-animations.md` and `docs/rooftop-verification.md`.

**Interfaces:** Use the Task 2 exchange, actual positions, contact events and wrist geometry. Keep counters in the test harness. No deployed telemetry.

- [ ] **1.** Add `_outcomes()` to the existing mixed replay. Run 20 repeated clear three-tap exchanges against a standing light at 1.25 m with the same target reset between attempts and rotation history preserved. Assert `passes >= 8 and shoulder_releases >= 6 and duplicate_debits == 0`. Count a pass only after the side changes, a carry only after the hips cross above a shoulder, and a sweep only with a bystander reaction. Add 10 unobstructed lateral group attempts and require at least five completed sweeps. Keep the existing 60% visible-web floor. Record fallback reasons on failure.
- [ ] **2.** Run `run_combat_checks melee_web` with the exchange selector disabled in the test fixture as a negative control. Expect the pass and release thresholds to fail. Remove the override and require all thresholds to pass. Keep current T and R regression checks.
- [ ] **3.** With the local game server stopped, run `python3 tools/build.py && python3 tools/check.py`. Require both packs and the city index to pass. Run `run_combat_checks combat henchman arm_strike rooftop melee_web roof_vent combat_timing special_moves paired_reaction throwable web_exchange` and require zero failures.
- [ ] **4.** Run `node tools/serve.mjs`. Open the [fall route](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall), Enter, Combat Training. Play a three-enemy fight on Easy and Hard using real taps. Review pass, outside kick, throw, crowd collision, launch without Space, aerial pull, slam and finisher from the normal camera. Confirm T still shoots, reels and throws props. Check incoming interruptions, updraft exclusion and a deliberate swing out. Record browser and native results separately, including incomplete attempts and one full-speed exchange for review.
- [ ] **5.** Update the four guides with the measured outcomes, final timings and clip provenance. Commit with `git add tools/melee_web_test.gd COMBAT-MASTERY.md FIGHTING-SYSTEM.md tasks/rooftop-animations.md docs/rooftop-verification.md && git commit -m "Measure completed web maneuvers and document the new rooftop route"`.
