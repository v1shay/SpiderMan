# Full R Crowd Movement Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let one Full R carry the player across a group without extra inputs.

**Architecture:** Sequence tracks clean contacts and keeps one route budget. Training picks reachable opponents and uses a short web-assisted transfer between complete performances.

**Tech Stack:** Godot 4.7, GDScript, WebGL 2, Python 3.10+, Node 20+.

**Spec:** [Rooftop combat review, charges and quick throws](../specs/2026-12-29-rooftop-charges-and-throws.md)

## Global Constraints

- Godot 4.7, GDScript, WebGL 2, Python 3.10+ and Node 20+. No new runtime dependencies.
- Preserve R melee, T enemy webs and reels, automatic finishers, ordinary city movement and the roof's updraft exclusion.
- Use existing or user-supplied motion only. Preserve follow-through except on a real interruption. No new poses, impact rings, gadget wheel or ultimates.
- Verify at 60 and 120 physics ticks per second and in the rebuilt browser game. Keep display resolution and population unchanged.

## Review Focus

1. A neutral Full R should switch even when the camera still centers the last target.
2. Multiple hits in one clip must stay on the same performance.
3. A lethal first hit can transfer, while blocked or missed openers stop.
4. A blocked, unsupported or suddenly invalid destination cannot receive a remote hit.
5. Interruptions and new inputs must clear travel without a delayed strike.

---

## Test commands

From the repository root on `final-fighting-system-fully-updated`, set GODOT to the Godot 4.7 executable if needed. Use this helper for each red and green run. Set the physics tick rate to each test rate inside new fixtures. Require zero failures, zero script errors and exit 0 for green.

```sh
run_checks() {
  for suite in "$@"; do
    for fps in 60 120; do
      "${GODOT:-godot}" --headless --fixed-fps "$fps" --path game \
        --script "$PWD/tools/${suite}_test.gd" || return 1
    done
  done
}
```

## File map

- `game/combat/sequence.gd` owns route eligibility, visit history and damage shares.
- `game/combat/training.gd` owns opener choice, destination, cancellation and strike playback.
- New `game/combat/crowd_step.gd` owns only the trip between fighters. Reuse the existing fitted quick cast and wrist strand.
- `tools/combat_test.gd` supplies the active rooftop fixture and input tests. `COMBAT-MASTERY.md` explains the control.

### Task 1 · Prefer another legal fighter on a clean Full link

**Files:** Modify `game/combat/sequence.gd`, `game/combat/training.gd` and `tools/combat_test.gd`.

**Interfaces:** Consume `Sequence.begin(level: int, family: String, who: Node, now: float) -> void`, `confirm(who: Node, clean: bool, precise: bool, varied: bool) -> void` and `Links.routes(group: String, opener: String) -> Array`. Produce `Sequence.visited: Dictionary`, `Sequence.flexible() -> bool` and `Training._crowd_target(current: Target) -> Target`.

- [ ] **1.** Add `_full_selection()` to `run()` using the fixture below. Repeat with a dead opener target, a blocked hit, a forced arm step, no second target, an incompatible downed target and tier 2. Assert only the clean lethal case can still select a replacement. Keep a forced air follow-up with its lifted partner.

```gdscript
var roof = _link_roof()
var a = roof.targets[0]
_add_partner(roof, roof.body.position + Vector3(2,0,4))
var b = roof.targets[1]
var s = roof.sequence
s.begin(3,"close",a,0.)
s.full("","",[Links.CHEST_ZIP])
var total: int = s.budget
s.confirm(a,true,false,false)
roof.focus = a
check(s.flexible() and roof._crowd_target(a) == b, "neutral Full changes opponent")
check(s.visited.has(a.get_instance_id()) and s.offset == 0, "preview spends no hit")
check(s.next_step("close",b) == "Body one-two", "whole follow-up")
check(s.budget == total and s.offset == Moves.hit_count("Cross"), "same budget")
s.clear()
check(s.visited.is_empty() and not s.flexible(), "no carryover")
roof.free()
```

- [ ] **2.** Run `run_checks combat`. Expect missing `flexible`.
- [ ] **3.** Record actual clean victims by instance ID in `confirm`, clear on route reset and allow a lethal confirmation to retain only a flexible Full continuation. Require tier 3, clean confirmation, a remaining stand or any step, no reserved arm and no partner-dependent continuation. Leave other tiers' death handling unchanged.
- [ ] **4.** In `_full_opener`, when a compatible second opponent exists, prefer legal ground routes with the most freely transferable steps, rotating ties with the existing bag. Keep explicit inputs, arm reservations, web and launch requirements. In `_continue_sequence` use `_crowd_target` only after `_ready_for_next()`. Exclude dead, restrained, gripping, pulled or incompatible targets, blocked lines, distances over 8 m horizontally and height differences over 2.6 m. Rank deliberate steering with dot ≥ 0.55 first, then untouched, then previously visited others, then current. Break ties by distance and stable target order. The passive camera alone cannot keep the previous fighter. For `_full_selection` add a supported floor with `_box` before testing the path and await the next physics frame. Until Task 2, restrict actual transfers to existing lunge reach. Keep existing fallback behavior on a single opponent.
- [ ] **5.** Run `run_checks combat rooftop arm_strike`. Expect green at both rates.
- [ ] **6.** Commit with `git add game/combat/{sequence,training}.gd tools/combat_test.gd && git commit -m "Prefer new opponents on flexible Full R links"`.

### Task 2 · Cross the gap without losing a hit or skipping a recovery

**Files:** Create `game/combat/crowd_step.gd`. Modify `game/combat/training.gd`, `tools/combat_test.gd` and `COMBAT-MASTERY.md`.

**Interfaces:** Consume Task 1 selection and `Training._carry(motion: Vector3) -> void`. Produce `CrowdStep.begin(arena: Node, who: Node) -> bool`, `step(dt: float) -> int` returning −1 canceled, 0 moving or 1 ready, `clear() -> void`, `destination: Node` and `Training.crowd`.

- [ ] **1.** Add `_full_transfer(hz: int)` at 60 and 120 Hz. Give the player a capsule, a supported deck and three stationary partners with the second and third at offsets (−3,0,4) and (3,0,4). Force the legal Chest Zip route for this test using the test-only training script substitution in `_link_roof()` to limit the legal list to `[Links.CHEST_ZIP]`. Run an additional unforced neutral test with two opponents. Initialize `var struck := {}`, `var shortest_played_ratio := 1.` and a test-only `var spend_count := 0` on the training fixture. Sample elapsed unfrozen combat time for each completed attack.

```gdscript
_press_r(roof,500)
for tick in 7*hz:
    roof._physics_process(1./hz)
    for who in roof.targets:
        if who.hits > 0: struck[who.get_instance_id()] = true
check(struck.size() == 3, "one Full reaches three partners")
check(roof.crowd.destination == null and roof.sequence.remaining.is_empty(), "travel ends")
check(Rhythm.COST[3] == 18. and roof.spend_count == 1, "one Full purchase")
check(shortest_played_ratio >= .999, "no contact cuts")
```

  In the test fixture count calls to `rhythm.spend(level)` using the same test-only script substitution as the clock. Derive `shortest_played_ratio` as the minimum completed attack elapsed time divided by its fitted duration over playback rate, allowing one tick for sampling. Assert both contacts of Body one-two precede travel. Repeat with an obstacle, missing floor, a removed destination, a buffered R, a jump, a dodge and a hit mid-flight. Require no stale hit or strand and prompt input return. A miss must leave `struck.is_empty()`.
- [ ] **2.** Run `run_checks combat`. Expect no `crowd` and no long transfer.
- [ ] **3.** Insert transfer before `Sequence.next_step` mutates the route. Validate supported landing, clear body path and usable wrist. Use a normal fitted step for close strikes. Otherwise finish the old move, play the existing quick cast, attach to the chosen opponent and carry the player toward 1.25 m separation at up to 24 m/s with a shallow physical arc capped at 0.45 m. Keep an existing airborne motion after cast recovery. Provide a test adapter on Striker for the traversal playback method and record the requested clip names. Preserve pursuit for legal airborne links. Test support and collisions along the path. End within 0.5 s of unfrozen time or cancel. No hitbox, enemy displacement, T charge or damage in transit.
- [ ] **4.** Tick travel before automatic continuation. Recheck target, grip, state, line and fitted reach on arrival. Call `next_step` exactly once and play the original linked attack through its last contact and follow-through. Before departure try the next legal candidate if blocked. After departure clear travel on failure, interruption, new input, target loss, menu or reset. Keep original hit accounting and one stamina spend. Document the unsteered 500 ms release.
- [ ] **5.** Run `run_checks combat rooftop web_exchange melee_web arm_strike combat_timing`. Expect green. With the local server stopped, run `python3 tools/build.py && python3 tools/check.py && node tools/serve.mjs`. Expect checks to pass and localhost port 8898. In the browser use 5 to select a crowd. Record neutral Full R, a steered override, a single opponent, an uppercut and an interruption. Review the footage for complete recovery, visible travel and unchanged camera behavior.
- [ ] **6.** Commit with `git add game/combat/{crowd_step,training}.gd tools/combat_test.gd COMBAT-MASTERY.md && git commit -m "Carry Full R between reachable fighters on a web"`.
