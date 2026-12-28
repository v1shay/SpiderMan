# Rooftop Combat and Animation Variety Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Keep the opening exchange on the roof, make arm launches and close webs connect, and give the player fluid, varied attack sequences.

**Architecture:** Traversal owns motion and reports actual dash travel. Training owns encounter state, contacts and damage, with small helpers for opening movement, attack links and source selection. Bake approved body and accessory clips offline and use the same animation clock for visible strikes and hit detection.

**Tech Stack:** Godot 4.7 GDScript, AnimationLibrary, FBXDocument, Python 3.10+, Node 20+, Chrome and WebGL 2.

**Spec:** [Rooftop combat feel, tuning proposals and measured CDN shortlist](../specs/2026-12-27-rooftop-combat.md)

## Global Constraints

- Keep the streamlined inputs, camera sensitivity, population, reflection coverage, display resolution and frame cadence. No combat toggle, boundary wall, forced return or new key.
- Keep 120/300/500 ms R thresholds, 5/10/18/18 stamina, 250 ms direction freshness, 220 ms T hold, 650 ms shot cooldown and the 1.15 s combo window.
- Keep collision, enemy learning, hit zones, web marking, single-use bonuses and heavy resistance. Preserve every existing playable move.
- Edit checked-in sources. Keep raw archives, diagnostics and temporary fixtures outside the build. Do not deploy, publish assets or change production branches.
- Treat the spec's tuning and the coverage targets below as proposed acceptance criteria. Report measured results and shortfalls.

## Review Focus

1. A flyover, missed cast or brief loss of sight must neither slow normal traversal nor grant another two assisted swings.
2. A fast dash that crosses two enemies and lands within a tick must hit each once and never strike through cover.
3. A close T shot can arrive before the tap or hold decision, and must never deliver a second hit or break a reel.
4. A buffered strike during hitstop must preserve the last beat, cost stamina once and disappear on interruption.
5. A suit swap, missing kit or tiny move pool must leave a playable attack and no invisible hit or false variety count.

---

## File ownership and verification

| Responsibility | Files |
|---|---|
| Encounter and motion | `game/combat/training.gd`, new `game/combat/opening.gd`, `game/traversal.gd`, `game/charge_jump.gd` |
| Physical impacts and webs | new `game/combat/dash_contact.gd`, `game/combat/rhythm.gd`, existing `game/combat/hitbox.gd`, `game/combat/henchman.gd` and `game/combat/target.gd` as consumers of physical data |
| Body animation, links and selection | `game/combat/moves.gd`, new `game/combat/rotation.gd`, `game/combat/links.gd`, `game/combat/strikes_extra.res` |
| Equipped arms | `game/arm_harness.gd`, new `game/combat/arm_strikes.gd`, `game/combat/arm_strikes.res` |
| Offline authoring and credits | new `tools/combat/bake_extra.gd`, `tools/combat/extra_takes.json`, `tools/combat/bake_arm_strikes.gd`, existing `game/combat/SOURCES.txt` and `tasks/rooftop-animations.md` |
| Verification and player guide | `tools/combat_test.gd`, `tools/henchman_test.gd`, new `tools/arm_strike_test.gd`, `FIGHTING-SYSTEM.md`, `COMBAT-MASTERY.md` |

Use one plan because movement, attack selection and animation share the same physics tick and input stream. Each task leaves a playable checkpoint. Run from the repository root. Set `GODOT` to the Godot 4.7 editor binary. The local baseline used `/tmp/nyc-combat-lab/Godot.app/Contents/MacOS/Godot`. These shell functions define the test commands below.

```sh
export GODOT=/tmp/nyc-combat-lab/Godot.app/Contents/MacOS/Godot
run_roof_test() { "$GODOT" --headless --fixed-fps 60 --path game --script "$PWD/tools/${1}_test.gd"; }
run_roof_checks() { run_roof_test combat && run_roof_test henchman; }
```

Both baseline suites must print `0 failures` and exit 0. Register each named test in its suite's `run()`. Use its existing `check(bool, String)` helper. For input and contact integration tests, extend the existing bare-roof Arena and Player doubles in `tools/henchman_test.gd` or the Striker fixture in `tools/combat_test.gd` to exercise production methods. In test snippets, local observations come from the fixture described in the step. Where the full web player needs exported dependencies, exercise the pure rule headlessly and the actual input path on the roof.

- [ ] **Before changing gameplay, record the baseline.** Stop the local server, run `python3 tools/build.py && python3 tools/check.py`, start `node tools/serve.mjs` and open [the fall route](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall). On the fall route use Enter, approach the Combat Training marker and use 5 for one opponent and 4 for contacts. Record matched 0.45 s swing holds, identical anchor and initial velocity, 1 s horizontal travel from each catch, jump apex, close T displacement, a direct Space pass, repeat intervals, boot size and locker time. Expect zero dash damage, no heavy accessory contact and an early repeat on down-light. Keep the capture for comparison.
### Task 1. Shorten the opening swings and jumps

**Files** — Create `game/combat/opening.gd`. Modify `game/combat/training.gd`, `game/traversal.gd`, `game/charge_jump.gd`. Test in `tools/combat_test.gd`.

**Interfaces** — Training updates `body.combat_opening`, a traversal-owned RefCounted. Expose `update(dt: float, engaged: bool, nearest: float) -> void`, `catch_scale() -> float`, `release() -> void`, `reset() -> void` and `assisted() -> bool`. Extend `ChargeJump.launch(charge: float, tag: String, incoming: Vector3, wish: Vector3, facing: Vector3, assisted := false) -> Vector3`.

- [ ] **1. Write `_opening()`** with a new Opening instance (`o`), a stationary jump and a running jump (8 m/s forward with full charge, wish and facing forward). Simulate a missed cast by advancing time without a catch.

```gdscript
o.update(.1, false, 8.)
check(o.catch_scale() == 1., "flyover")
o.update(.1, true, 15.)
o.update(.1, false, 16.)
check(o.catch_scale() == .5, "first real catch")
o.release()
check(o.catch_scale() == .75, "second catch")
o.release()
o.update(.1, true, 8.)
check(not o.assisted() and o.catch_scale() == 1., "escape")
check(is_equal_approx(tap.y, 8.4) and is_equal_approx(full.y, 23.1), "jump lift")
check(running.slide(Vector3.UP).is_equal_approx(incoming + .6 * (normal.slide(Vector3.UP) - incoming)), "added drive")
```

- [ ] **2. Run** `run_roof_test combat`. Expect a missing Opening preload or launch argument failure.
- [ ] **3. Implement Opening** as idle, assisting and spent. Start once per crew. Count only successful catches. Hold the scale through release. Expire at 8 s, second release, no living targets or distance over 22 m. Test 7.99/8.00 s and 22/22.01 m with `check(before and not after, "opening expiry")`. Reset on crew replacement, leave and respawn. A combo break or menu must not replenish it.
- [ ] **4. Wire training** through `_update_opening(dt: float) -> void` before the attack eligibility check. Require a living enemy within 15 m in CHASE, ATTACK, SHOOT or COVER with clear sight and recent awareness, or a landed hit within 15 m. For alert-only entry require a grounded player or 0.25 s inside 15 m below 12 m/s. Test `check(not fast_pass.assisted() and grounded_alert.assisted(), "flight versus encounter")`. Use `unseen <= 1.0` for awareness. Ignore PATROL, SEARCH and mere arena activation. Suspend assist while blocked. Keep the nearest living distance independent of line of sight.
- [ ] **5. Apply propulsion changes** in `catch_web`, `_swing_forces` and `detach`. Scale only added ground entry speed above incoming speed, entry lift, low-speed impulse, pump drive, sprint reel gain and release push. Store the catch scale per attachment and restore 1.0 on timeout or disengagement. Scale once per contribution, with release applied before exit prediction. Leave gravity, floor safety, steering, rope constraints, existing momentum, poles and an already attached line unchanged. Pass assistance through `_update_jump` to launch and compute vertical turn timing from reduced rise. Leave airborne Space alone.
- [ ] **6. Run** `run_roof_checks`. Expect both suites green. Replay identical standing, running and fully charged starts in Task 7, including third swing and clear.
- [ ] **7. Commit** `git add game/combat/{opening,training}.gd game/{traversal,charge_jump}.gd tools/combat_test.gd && git commit -m "Soften propulsion during the first two combat swings"`.

### Task 2. Turn an airborne Space collision into an impact

**Files** — Create `game/combat/dash_contact.gd`. Modify `game/traversal.gd`, `game/combat/training.gd`. Test in `tools/henchman_test.gd`.

**Interfaces** — Traversal emits `dash_segment(id: int, start: Vector3, end: Vector3, from_age: float, to_age: float)` for actual motion. Training connects `_on_dash_segment(id: int, start: Vector3, end: Vector3, from_age: float, to_age: float) -> void`. DashContact exposes `collect(id: int, start: Vector3, end: Vector3, targets: Array, ray: Callable) -> Array[Dictionary]` returning ordered `target, part, point` records and `reset() -> void`.

- [ ] **1. Write `_dash_contacts()`** on the bare roof. Cross two standing bodies in one 6 m segment, reverse the target list, repeat the segment and then try a fresh ID. Use the fixture wall, a 1.5 m lateral miss, a moving target and a floor-ending pass. Check the resulting hit records and fresh body hit.

```gdscript
check(first.size() == 2 and first[0].target == near and again.is_empty(), "one per body in travel order")
check(next.size() == 2 and covered.is_empty() and miss.is_empty(), "rearmed with cover")
check(moving.size() == 1 and landing.size() == 1, "physical crossing")
check(near.health == 118. and is_equal_approx(near.velocity.y, 3.), "fresh 42 damage")
check(is_equal_approx(heavy.velocity.slide(Vector3.UP).length(), 6.), "heavy resistance")
```

- [ ] **2. Run** `run_roof_test henchman`. Expect missing DashContact.
- [ ] **3. Emit clipped segments** using a monotonic ID on successful `_step_dash` launch. Bracket each actual `_slide` substep before landing can clear `dash_age`. Interpolate only the overlap with powered travel from 0.085 to 0.79 s using `_dash_clock`. Exclude wings, wall redirects, teleports, corrections, air flips and interrupted travel. Retain forward, rise and dive crossings.
- [ ] **4. Implement collection** with the player capsule from `Squad.BODY_LOW`, `BODY_HIGH` and `BODY_RADIUS`. Sweep overlapping height samples in moving-target space via `Hitbox.sweep`, compensating only the matching share of target motion per substep. Copy `Hitbox.point` immediately. Reject dead, occluded and previously struck bodies. Deduplicate by instance ID within the launch. Reset on crew cleanup. Do not depend on rendered tips or kit loading.
- [ ] **5. Resolve the batch** in `_apply_dash_hits(hits: Array[Dictionary], travel: Vector3) -> void` in training. Handle independently of ordinary R eligibility, including the dash-specific cancel path. On dash start cancel prior incompatible actions once, then preserve hit feedback and the hit ledger. Skip blocked, inactive or incapacitated players. Use `watch("arm_dash")` once per victim, existing stale and zone scales, 42 base, no extra speed bonus, marked bonus once, down reaction and 12 horizontal plus 3 upward speed before resistance. Use travel direction with an outward fallback. Credit every hit, apply one 0.09 s impact stop per batch and never overwrite a paused target without resuming it. Leave dash physics and recharge intact.
- [ ] **6. Run** `run_roof_checks`. Expect zero failures. Repeat the segment fixture split at 30, 60 and 120 Hz with `check(ids == baseline_ids, "same victims at each rate")`.
- [ ] **7. Commit** `git add game/traversal.gd game/combat/{training,dash_contact}.gd tools/henchman_test.gd && git commit -m "Resolve arm dash impacts along actual swept travel"`.

### Task 3. Give close Twip taps a readable shove

**Files** — Modify `game/combat/training.gd`, `game/combat/rhythm.gd`. Test in `tools/henchman_test.gd`.

**Interfaces** — Add `Rhythm.web_push(shot: Vector3, offset: Vector3, tap: bool) -> Vector3`. Training records the hero position at wrist release and T press/release timestamps. Offset runs from that origin to the actual intercepted body at impact.

- [ ] **1. Write `_twip_push()`** with a stationary light and heavy on the test floor. Use a nearly vertical shot at 2 m, a diagonal offset, a shot at 3.01 m and T releases at 219/220 ms. Record travel 0.25 s after hitstop, before AI recovery. Use the diagonal case to check direction only. Use axis-aligned travel for the displacement ranges because drag is per axis.

```gdscript
check(short_push.is_equal_approx(Vector3.FORWARD * 6.), "body-relative close shove")
check(is_equal_approx(far_push.length(), 5.) and is_equal_approx(hold_push.length(), 5.), "unchanged shot")
check(light_m > .65 and light_m <= 1.1 and heavy_m > .12 and heavy_m < light_m, "visible step")
check(hits == 1 and damage == 5 and primed and not tap_line and hold_line, "one mark, one hit")
```

- [ ] **2. Run** `run_roof_test henchman`. Expect missing `web_push`. Also record the current 5 m/s displacement on the same floor.
- [ ] **3. Implement the push** within 3 m inclusive, using the flat outward offset and a flat shot fallback. Preserve existing 5 m/s and direction beyond 3 m and on holds. Let `Target.hit` halve heavy impulse once. Never move a bound target.
- [ ] **4. Integrate in `_strike_web` and `_step_web`**. A tap released before impact gets the close impulse once. For impact while T is still down, retain the current provisional line and store the difference from the normal impulse. Apply only that velocity difference on early release to the same live unbound target, then drop the provisional line. Discard it at 220 ms, reel, death, new shot or cancellation. Keep press timing across queued casts. Preserve cover checks, 5 base damage, mark, cooldown and both reel paths.
- [ ] **5. Run** `run_roof_checks`. Expect green, including `check(early_hits == 1 and is_equal_approx(early_speed, 6.), "release during hitstop")` and `check(bound_speed == 0. and no_pending_push, "cancelled or bound")` on the matching fixtures.
- [ ] **6. Commit** `git add game/combat/{training,rhythm}.gd tools/henchman_test.gd && git commit -m "Make close Twip taps push away from the player"`.

### Task 4. Link confirmed hits without losing inputs

**Files** — Create `game/combat/links.gd`. Modify `game/combat/training.gd`, `game/combat/moves.gd`. Test in `tools/combat_test.gd`.

**Interfaces** — `Links.ready(age: float, impact: float, duration: float, level: int, final_hit: bool, landed: bool, spent: bool) -> bool` and `Links.preferred(previous: String, group: String, level: int) -> Array` return eligibility and ordered legal successors. Extend `Moves.play(hero, move: String, mirror: bool, heading: Vector3, linked := false) -> void`.

- [ ] **1. Write `_links()`** with a 0.12 s impact and 0.40 s duration. Queue R 0.34 s before the link, including 0.10 s of freeze, then simulate interruption, exhaustion and a multi-hit whiff.

```gdscript
check(not Links.ready(.18,.12,.40,0,true,true,false) and Links.ready(.20,.12,.40,0,true,true,false), "light link")
check(not Links.ready(.30,.12,.40,0,false,true,false) and not Links.ready(.30,.12,.40,0,true,false,false), "respect remaining beats and misses")
check(not Links.ready(.30,.12,.40,0,true,true,true), "stale hit")
check(starts == 1 and stamina == 95. and not idle_between, "one buffered light")
check(interrupted_starts == 0 and exhausted_starts == 0, "no ghost attacks")
```

- [ ] **2. Run** `run_roof_test combat`. Expect missing Links.
- [ ] **3. Implement the timing rule** for a damaging final contact at 25/30/40/45% of remaining recovery by tier, after hitstop. Keep full miss recovery, dodge, Barrage and web gating. Count the 300 ms pending R lifetime in unfrozen combat time. Preserve physical key hold time, the original direction and target snapshot, and existing line wait. Spend only in `_request`. Never pay twice or auto-attack.
- [ ] **4. Add four routes** by preferring legal successors in the current pool. Test `check(next in Links.preferred(prev, group, tier), "route "+next)` for each arrow below. Use the actual last damaging contact and same living, visible target within LINK_TIME. Clear preference on interruption, miss, target change or expiry. Let position and fresh direction choose the family first. Until Task 5, choose the first eligible preference different from the last move, otherwise retain the current cursor.

| Input path | Preferred continuation |
|---|---|
| light → medium → heavy | Cross → Body one-two → Power hook |
| light → W light → rising target light | Straight → Uppercut → Flip kick |
| A/D light → S medium → down heavy | Body one-two → Side kick → Palm slam |
| pulled light → A/D medium → heavy | Cross jab → Double hook → Turning heel |

- [ ] **5. Wire transitions** through `_ready_for_next` and `_request`. Start the next clip directly with a 0.07 s blend bounded by half its first impact time at playback speed. Seed the next sweep from its own posed limb. Keep existing lunge budgets and the original 11 multi-contact sequences. Test `check(beat_count == 3 and spent == 18., "Triple wheel completes before link")`.
- [ ] **6. Run** `run_roof_checks`. Expect zero failures. Check actual transitions at normal speed and quarter-speed replay in Task 7.
- [ ] **7. Commit** `git add game/combat/{links,training,moves}.gd tools/combat_test.gd && git commit -m "Link confirmed melee beats and preserve buffered strikes through hitstop"`.

### Task 5. Expand the attack bank and rotate by visible motion

**Files** — Create `tools/combat/bake_extra.gd`, `tools/combat/extra_takes.json`, `game/combat/strikes_extra.res`, `game/combat/rotation.gd`. Modify `game/combat/moves.gd`, `game/combat/training.gd`, `game/combat/SOURCES.txt`, `tasks/rooftop-animations.md`. Test in `tools/combat_test.gd`.

**Interfaces** — `Moves.source_id(move: String) -> String` uses audited canonical motion IDs. One session-owned `Rotation.pick(group: String, level: int, eligible: Array, preferred: Array) -> String` consumes the legal candidates and Task 4 preferences. `Moves.source(take: Array) -> Animation` resolves the extra library. Keep `Moves.pool` and its tier fallback.

- [ ] **1. Extend `_pools()` and add `_rotation_session()`**. Feed the actual selector repeated inputs per pool and a deterministic 1,800-choice mixed simulation. Cycle close, hook, up, juggle, catch, back, down, pull, zip, swing, above, below, side and behind. Increment tier every cycle modulo four. Seed the selector with 7 for this test. Track source IDs and contiguous four-source sequences across crew resets. For the singleton test use one legal move, then test reset continuity separately with two sources.

```gdscript
check(new_sources >= 16 and all_sources >= 69 and Moves.FOLLOW_UPS.size() >= 15, "playable expansion")
check(min_context_sources >= 3 and min_direction_sources >= 6, "small pools")
check(unique_before_repeat == eligible_source_count, "exhaust repeated input")
check(Moves.source_id("Cross") == Moves.source_id("Cross jab"), "one take")
check(immediate_repeats == 0 and four_gram_ratio >= .95, "mixed session")
check(singleton_result == only_option and after_reset != before_reset, "bounded fallback and continuity")
```

- [ ] **2. Run** `run_roof_test combat`. Expect missing rotation helper, then insufficient coverage on the original tables. Keep the existing per-tier minima, mirror tests and fresh directional multi-hit openers.
- [ ] **3. Recover and verify source inputs** from the pinned release in the spec. Use the verified cache when present. Extract only shortlisted FBXs into scratch storage. Set `ANIMATIONS` to the absolute extracted `Animations` directory. Record each approved row's `source`, full `mixamo_source_sha256`, `motion_id`, `first`, `last`, `seconds`, `beats` as ordered frame/limb pairs, and `groups` as family/tier pairs in the manifest. Reject altered bytes, the 6210/6229 duplicate, non-strikes, visible prop grips, unsuitable posture and unsupported rights. Compare 61 phase samples and inspect close matches against existing clips. Use the spec's peaks to find contacts, then inspect adjacent frames and both mirrors. Expand the search to further authorized takes if any acceptance floor is missed.
- [ ] **4. Implement the offline bake** with `bake_take(path: String, row: Dictionary) -> Animation` using `bake_dodges.gd::sample`. Save only approved spans with source path, digest, motion ID and original frame offsets. Convert beat times to cut-local frames exactly once. Run `"$GODOT" --headless --path game --script "$PWD/tools/combat/bake_extra.gd" -- "$ANIMATIONS"` with `ANIMATIONS` pointing to extracted `Animations/`. Expect the approved count, no hash failures and a compressed library. Keep the original banks intact.
- [ ] **5. Register approved moves** in TAKES, FOLLOW_UPS and SETS. Prioritize down, above, below, juggle, swing, pull, zip and direction pools. Target at least three distinct sources per contextual tier and six per directional tier. Give four new multi-hit moves one shared damage budget each. Require ordered impacts, first impact under 0.27 s, and existing Easy/Hard reach and miss tests without inflating hitboxes. Record accepted and rejected rows, cuts and credit terms.
- [ ] **6. Replace the runtime cursor** in `_request` with Rotation. Share neutral progress across distance bands and the existing shared heavy/full context buckets. Within a bucket exhaust unused source IDs before recycling. Among them prefer avoiding the last eight sources, then unused four-move sequences, legal link choices and least-recently played moves. Break ties by authored order on first use and seeded shuffle on subsequent cycles. Track variants within a source so every move remains reachable. If the sole unused option repeats the preceding source from a different pool, defer it one turn and take the least recent alternative. Bound sequence memory at 1,800 entries. Advance only on actual starts. Crew changes keep history. Leave `Rhythm.key` independent of visuals.
- [ ] **7. Run** `run_roof_checks`. Expect green. Print first repeat index per pool, first repeated sequence, distinct moves and unique four-move windows divided by total windows. Also verify `check(seen_moves.size() == legal_moves.size(), "no starved cuts")` over repeated full cycles. Report elapsed real time separately in Task 7.
- [ ] **8. Commit** `git add tools/combat/{bake_extra.gd,extra_takes.json} game/combat/{strikes_extra.res,rotation.gd,moves.gd,training.gd,SOURCES.txt} tasks/rooftop-animations.md tools/combat_test.gd && git commit -m "Expand contextual attacks and rotate distinct motion sources"`.

### Task 6. Add two equipped-arm heavy attacks

**Files** — Create `tools/combat/bake_arm_strikes.gd`, `game/combat/arm_strikes.res`, `game/combat/arm_strikes.gd`, `tools/arm_strike_test.gd`. Modify `game/arm_harness.gd`, `game/combat/training.gd`, `game/combat/moves.gd`, `game/combat/SOURCES.txt`. Extend `tools/combat_test.gd`.

**Interfaces** — `ArmStrikes.eligible(group: String, level: int, gap: float, loaded: bool, grounded: bool) -> bool`. Harness methods `sample_strike(move: String, phase: float) -> PackedVector3Array` and `end_strike() -> void` sample and release the equipped accessory. The normal dash retains visual ownership on interruption.

- [ ] **1. Write `_arm_heavies()` and the six-kit fixture**. Load the gzip scenes from `dist/arm_kits` into temporary storage with the same decompression used in the harness. Test both moves against a standing Henry, a blocked line, a lateral miss, a loading kit and a swap during recovery.

```gdscript
check(ArmStrikes.eligible("close",2,1.75,true,true) and ArmStrikes.eligible("close",3,1.,true,true), "heavy and full")
check(not ArmStrikes.eligible("close",1,1.,true,true) and not ArmStrikes.eligible("close",2,1.,false,true), "ordinary fallback")
check(kit_count == 6 and pattern_count == 2 and tip_error < .03, "visible tip agrees with physics")
check(damage_events == 1 and miss_events == 0 and blocked_events == 0, "one budget")
check(not visible_after_swap and stale_contacts == 0, "generation cancelled")
```

- [ ] **2. Run** `run_roof_test arm_strike`. Expect missing ArmStrikes. If `dist` is absent, build once before loading scenes.
- [ ] **3. Author the accessory library** with `bake_pattern(kit: Node3D, move: String) -> Animation` offline. Use the equipped kit's Guard and Reach as source poses. Fit a paired lateral cross and a high-to-low slam with distinct authored anticipation, extension and folding tracks. Align in the actual back frame. Bake explicit tracks for socket kits and the 00–20 tendril chains. Pair with approved body cuts from rows 6527/6528, falling back to existing Power hook/Palm slam if grips fail. Record actual sources. Run `"$GODOT" --headless --path game --script "$PWD/tools/combat/bake_arm_strikes.gd" -- "$PWD/dist/arm_kits"`. Expect all six styles × two patterns to resolve.
- [ ] **4. Sample the accessory** on the physics clock from normalized attack age, with maximum extension aligned to each body contact. Return four world tips after updating the skeleton. Prevent render-time dash cleanup from hiding a valid heavy. Clear stale scale overrides, trails and previous tip history on finish, cancel, hurt, dash, swap or generation mismatch. Do not load additional kit meshes.
- [ ] **5. Integrate Arm cross and Arm smash** on grounded neutral close R at 300 ms or longer and within 1.75 m. Alternate the two patterns on eligible starts 2, 5, 8 and so on. Keep the first ordinary opener. Preserve directional, aerial and line priority. Defer the pattern when the kit is unavailable. Keep ordinary pool progress separate and record arm history by underlying source through `Rotation.record_external(move: String) -> void`. Defer a pattern that would immediately repeat its body motion. Report the two-pattern cadence separately from Task 5’s pool coverage. In `_pools` explicitly count both special moves as reachable via the heavy selector. In `_contacts` route only these moves to the dedicated tip fixture instead of checking a fist.
- [ ] **6. Resolve each pattern** via previous-to-current active tip sweeps with 0.12 m radius, occlusion and moving-target compensation in the existing melee window. Use the tip for approach calibration. Bypass hand contact for these two moves. Call `_land` once for the first valid hit across all tips. Use weight 30, heavy reaction and 9 m/s push for cross, weight 32, down reaction and 11 m/s push for smash. Retain charge scaling, learning, stamina, hitstop and recovery.
- [ ] **7. Run** `run_roof_checks && run_roof_test arm_strike`. Expect all suites green and both patterns to connect on all six kits without an invisible fallback.
- [ ] **8. Commit** `git add tools/combat/bake_arm_strikes.gd game/arm_harness.gd game/combat/{arm_strikes.gd,arm_strikes.res,training.gd,moves.gd,SOURCES.txt} tools/{arm_strike,combat}_test.gd && git commit -m "Add fitted arm cross and smash to close heavy attacks"`.

### Task 7. Verify the playable route and document measured results

**Files** — Modify `FIGHTING-SYSTEM.md`, `COMBAT-MASTERY.md`, `tasks/rooftop-animations.md`. Reuse all three test suites. Keep session captures and temporary instrumentation out of source and deployed packs.

**Interfaces** — Use the actual input paths and the same motion IDs as Task 5. Record attack starts, confirmed beats, elapsed play time, travel, charge tier, source, combo and cancellation reason locally.

- [ ] **1. Rebuild after Task 6** with the server stopped. Run `python3 tools/build.py && python3 tools/check.py && run_roof_checks && run_roof_test arm_strike`. Expect all exit codes zero, all new resources present and no script errors. Start `node tools/serve.mjs` and load [the fall route](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall) in fresh Chrome.
- [ ] **2. Repeat the matched route** at 60 and 120 Hz where available. Verify first and second travel fall below baseline, third and unengaged travel match within 2% from matched starting states, jump apex drops, and the player can escape. Check misses, held swings, jump release, clear, death, rematch, menu, suit change, pole, rail and portal transitions. Log landing distance to the nearest enemy. Confirm no accidental slowdowns on a fast flyover.
- [ ] **3. Exercise the fight** on Easy and Hard with one and four opponents, both weights, all six kits and a delayed kit. Verify direct and grazing launches, a wall miss, multi-target pass, tap T into R, held T into pull/zip, all four routes and interrupted heavy attacks. Review slow playback for tip alignment, omitted final beats, foot sliding and idle flashes. Recheck stamina, dodges, Barrage and enemy counters.
- [ ] **4. Play a timed 30-minute session** including repeated neutral, directional, aerial and web follow-ups, resets and crew changes. Record the first repeated source and four-attack sequence in seconds, dominant moves by context, and coverage versus baseline. Separate actual play from simulated selections. If the literal 30-minute ambition is missed, report where and why. Do not pass off sequence variety as unique animation time.
- [ ] **5. Measure web cost** at native resolution with the same route, including locker warm-up frames, compressed pack delta, first-use stalls, worst rolling frame times, presentation gaps, GPU time and input latency. Watch `training.warm`, which currently awaits a frame per take. If regressed, batch extra preparation within measured frame headroom and rerun the route. Keep 16.67 ms at 60 Hz and 8.33 ms at 120 Hz as budgets. Identify unavailable measurements.
- [ ] **6. Update the three guides** with verified controls, damage, movement, exact cuts, accepted sources, results and remaining limits. Run `git diff --check` and expect no output. Confirm no debug code or archives are staged.
- [ ] **7. Commit** `git add FIGHTING-SYSTEM.md COMBAT-MASTERY.md tasks/rooftop-animations.md && git commit -m "Document measured rooftop movement, contact and variety"`.

### Amendment for Motion Studio and new playable abilities

This supersedes the source selection in Tasks 5 and 6. Use the updated spec. Start in Motion Studio's controller, gameplay, micro motion and source rig views. Resolve chosen N IDs by rig, normalized name and duration in the CDN catalog, verify the matched bytes against SHA-256 and store provenance with every approved take. Use the library already in the project where its tracks match. Do not add an ultimate.

- [ ] **Task 5** keeps its coverage goals and tests. Use Motion Studio's N3866–N4002 project rigs, N6224, N6241, N6251–N6254 and compatible motions from the same search in place of the earlier FBX list. Record the Studio ID, source file, digest, fitted take, cuts, impact beats and groups. Preserve the neutral retargeting contract. Keep source data out of the web pack.
- [ ] **Task 5b** adds playable aerial attacks and web grapples. Create `game/combat/air_combat.gd`, integrate in `game/combat/training.gd` and `game/combat/moves.gd`, and test in `tools/combat_test.gd` and `tools/henchman_test.gd`. Use existing directional input, with a fresh W or S before airborne R for rise or descent, and A/D or S before R on a held line for side throw or slam. Implement `AirCombat.family(place: String, direction: int, airborne: bool, on_line: bool, heavy: bool) -> String` returning an empty string for the old path. Test `check(AirCombat.family("pull", KEY_A, false, true, false) == "throw", "side throw")` and `check(AirCombat.family("zip", KEY_S, true, true, true) == "", "heavy resists")`. Keep the grapple on a valid tether only. Check contact, cover, no damage from windup, cancel and one stamina debit. Add a wire-assisted strike on airborne heavy zip. Confirm recoil or lift only on valid contact. Run `run_roof_checks` red then green. Commit the tested changes.
- [ ] **Task 6** pairs the two heavy patterns with Studio-first body takes. Use N5539–N5550 for the six pairs of Guard and Reach. Add visible raised, hold and control phases during the eligible charge and the selected grapple, with a clean return and no idle damage. Test `check(raised and held and controlled and clean_exit and pre_release_hits == 0, "arm phases")` alongside the six-kit and interrupt fixtures.
- [ ] **Task 7** includes real inputs for every added ability and logs which actions visibly play, damage, throw direction, hold cancellations and the actual source repeat interval.
