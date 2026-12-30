# Rooftop Charges Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the first arm jet a safe attack and let charged Y hit enemies.

**Architecture:** Opening owns the once-per-crew state. Traversal drives each collision-tested step and training resolves the accepted segments against moving bodies.

**Tech Stack:** Godot 4.7, GDScript, WebGL 2, Python 3.10+, Node 20+.

**Spec:** [Rooftop combat review, charges and quick throws](../specs/2026-12-29-rooftop-charges-and-throws.md)

## Global Constraints

- Godot 4.7, GDScript, WebGL 2, Python 3.10+ and Node 20+. No new runtime dependencies.
- Preserve R melee, T enemy webs and reels, automatic finishers, ordinary city movement and the roof's updraft exclusion.
- Use existing or user-supplied motion only. Preserve follow-through except on a real interruption. No new poses, impact rings, gadget wheel or ultimates.
- Verify at 60 and 120 physics ticks per second and in the rebuilt browser game. Keep display resolution and population unchanged.

## Review Focus

1. A high-speed whiff near an angled edge stops on the roof even after thrust ends.
2. A failed launch, landing or web catch must not spend or refresh the wrong assist.
3. A point-blank target can be hit in the first 85 ms, once only.
4. A wall or canceled move stops both travel and damage.
5. Losing a target while braced on combat-only pins cancels safely.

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

- `game/combat/opening.gd` owns the independent jet latch. New `game/combat/roof_charge.gd` owns heading, safe travel and power limits.
- `game/traversal.gd` and `game/slingshot.gd` drive real body motion and bracing. `game/combat/training.gd` offers targets and resolves contacts through `game/combat/dash_contact.gd`.
- New `tools/roof_charge_test.gd` extends `tools/combat_test.gd`. Use its `_link_roof()`, `_add_partner` and `_box` helpers. Update the fixture in `tools/combat_test.gd` for the new callbacks. Document controls in `COMBAT-MASTERY.md`.

### Task 1 · Protect the first powered jet

**Files:** Create `game/combat/roof_charge.gd` and `tools/roof_charge_test.gd`. Modify `game/combat/opening.gd`, `game/combat/training.gd`, `game/traversal.gd` and `tools/combat_test.gd`.

**Interfaces:** Consume `TrainingRoof.over_deck(at: Vector3) -> bool` and `Opening.reset() -> void`. Produce `Opening.jet_used: bool`, `consume_jet(powered: bool) -> bool`, `Training._charge_target() -> Target`, `RoofCharge.begin(kind: String, heading: Vector3, power: float) -> void`, `limit(at: Vector3, motion: Vector3, supported: Callable) -> Vector3` and `clear() -> void`. Expose `body.combat_target: Callable` returning a target or null and `body.combat_crew: Callable` returning bool. Bind both during training setup.

- [ ] **1.** Implement `run()` at 60 and 120 Hz with the existing failure counter and nonzero failure exit. Assert the following plus an inward step from 0.4 m inside each rotated edge, missing floor and a blocked menu. Mirror the new callbacks on LinkPlayer.

```gdscript
var o := Opening.new()
o.update(0.,true,4.)
check(not o.consume_jet(false) and not o.jet_used,"blocked start")
o.release()
o.release()
check(o.consume_jet(true) and not o.assisted(),"independent jet")
o.suspend()
check(not o.consume_jet(true),"landing and resume cannot refresh")
o.reset()
check(o.consume_jet(true),"new crew")
var charge = preload("res://combat/roof_charge.gd").new()
charge.begin("arm",Vector3.RIGHT,1.)
var at := Vector3(-3174.,57.8,-3344.)
var bounded: Vector3 = charge.limit(at,Vector3.RIGHT*8.,func(p): return p.x < at.x+3.)
check(bounded.x > 2.1 and bounded.x <= 2.25,"brake before gap")
```

- [ ] **2.** Run `run_checks roof_charge`. Expect missing charge module.
- [ ] **3.** Implement the latch in `opening.gd`. Reset only on crew reset. The crew callback requires active, unblocked training over the supported roof with a living opponent. The target callback filters to clear, living opponents within 12 m in front and favors heading alignment then distance.
- [ ] **4.** In `_step_dash`, after input acceptance and before dive or wall selection, start the first protected jet using the target direction or flat look. Use the existing forward harness. Replace additive thrust with bounded movement for 0.32 s and at most 8 m, steering height toward target chest while respecting vertical collision and floor. Limit each physics slice before `_slide`. Check the rotated footprint, actual floor support and capsule clearance at intervals ≤0.25 m along the path, refining the first unsafe boundary to 0.01 m. Keep 0.75 m margin in the unsafe direction. Permit inward recovery from inside the margin. Clear outgoing stored push and residual thrust when braking. A zero safe path brakes without spending the latch. Consume on first accepted powered displacement only. Keep grounding and the 0.12 s swing rearm separate.
- [ ] **5.** Run `run_checks roof_charge combat rooftop roof_vent`. Expect green. Verify the body remains on support through landing after a high-speed outward whiff with no additional input.
- [ ] **6.** Commit with `git add game/combat/{opening,roof_charge,training}.gd game/traversal.gd tools/{combat,roof_charge}_test.gd && git commit -m "Keep the opening jet on the training roof"`.

### Task 2 · Resolve close and moving contacts once

**Files:** Modify `game/traversal.gd`, `game/combat/dash_contact.gd`, `game/combat/training.gd`, `tools/combat_test.gd` and `tools/roof_charge_test.gd`.

**Interfaces:** Consume Task 1. Extend `DashContact.clip(start: Vector3, end: Vector3, motion: Vector3, contact: KinematicCollision3D, from_age: float, to_age: float, first_age := DASH_START, last_age := DASH_END) -> Dictionary`. Extend `strike(dummy: Henchman, part: int, travel: Vector3, origin: Vector3, kind := "arm", power := 1.) -> int`. Add `body.charge_kind: String` and `body.charge_power: float` to traversal and LinkPlayer. Preserve the dash signal signature.

- [ ] **1.** Add `_close_contact()` with the fixture below. Repeat against a moving body, a wall and two targets in line. Assert one hit per exposed victim, zero behind cover, no hit after `_discard_dash()` and zero replay after hitstop.

```gdscript
var dc = preload("res://combat/dash_contact.gd")
var a := Vector3.ZERO
var b := Vector3.BACK
check(dc.clip(a,b,b,null,0.,.04).is_empty(),"free jet retains delay")
check(dc.clip(a,b,b,null,0.,.04,0.,.32).end == b,"close charge covers frame one")
var roof = _link_roof()
var sweep = dc.new()
var origin: Vector3 = roof.body.position
var end := origin + Vector3.BACK*2.
check(sweep.collect(1,origin,end,roof.targets,roof._ray).size() == 1,"first crossing")
check(sweep.collect(1,origin,end,roof.targets,roof._ray).is_empty(),"same launch")
roof.free()
```

- [ ] **2.** Run `run_checks roof_charge`. Expect the old clip signature to reject the extra arguments.
- [ ] **3.** Capture only pre-slide travel accepted by the building guard. Give protected launches their own elapsed time from 0 through 0.32 s or 0.36 s and a unique launch ID from the existing counter. Snapshot kind and power into the pending segment at emission before resetting the charge. Preserve normal 0.085–0.79 s dash windows. Resolve after target movement via `collect`, respecting the fractional tick. Clear pending segments on interruption. Keep 42 base for arm and use rounded 30–50 by power for sling, separate stale keys and captions. Preserve existing Arm Dash reaction and hitstop.
- [ ] **4.** Run `run_checks roof_charge combat arm_strike rooftop`. Expect green at both rates.
- [ ] **5.** Commit with `git add game/traversal.gd game/combat/{dash_contact,training}.gd tools/{combat,roof_charge}_test.gd && git commit -m "Sweep actual powered travel from the first charge frame"`.

### Task 3 · Aim a grounded Y release through the group

**Files:** Modify `game/slingshot.gd`, `game/traversal.gd`, `game/combat/roof_charge.gd`, `tools/roof_charge_test.gd` and `COMBAT-MASTERY.md`.

**Interfaces:** Consume Tasks 1–2 and `Slingshot.acquire(player) -> bool`. Produce `Slingshot.acquire_roof(player: Node, target: Node) -> bool`, `combat_only: bool` and `RoofCharge.sling_distance(power: float) -> float` (static).

- [ ] **1.** Add `_sling_release()`. Use `var roof = _link_roof()` and load the production sling as `sling` in the roof fixture with actual collision boxes. Stub only the exported WebRig3D type as in `_link_roof()`. Assert a 0.23 s tap cancels, 0.24 s and 1.58 s use the distances below, two real pins or one valid pin suffice, a lost combat-only target retracts, a blocked path cannot hit and a free launch keeps its old velocity.

```gdscript
var charge = preload("res://combat/roof_charge.gd")
check(charge.sling_distance(0.) == 6. and charge.sling_distance(1.) == 12.,"powered range")
check(not roof.body.combat_opening.jet_used,"Y leaves the first jet available")
check(sling.launch_velocity(Vector3.BACK,1.) == Vector3(0,27,66),"city unchanged")
```

- [ ] **2.** Run `run_checks roof_charge`. Expect missing sling distance.
- [ ] **3.** Preserve natural acquisition. If that fails with a legal rooftop target, raycast for visible solid pins on either side of its lane, 2 m laterally and up to 5 m ahead, allowing the supported roof itself. Store actual hit positions. Clear `combat_only` on reset. Revalidate pins and target before releasing. If a combat-only lane fails, retract. If ordinary acquisition has no target use the existing launch and clearance checks.
- [ ] **4.** For a legal combat release, replace the upward launch and delayed `_push` with low swept travel for 0.36 s, capped at `lerpf(6.,12.,sling.power)`. Preserve Y charge visuals, clear residual velocity and release strands on the existing timer. Pass kind `sling` to Task 2. Keep jet readiness untouched. Update the control guide.
- [ ] **5.** Run `run_checks roof_charge combat rooftop arm_strike roof_vent impact`. Expect green. With the server stopped run `python3 tools/build.py && python3 tools/check.py && node tools/serve.mjs`. Expect successful checks and port 8898. Record short and full Y, a clear jet, a whiff at the edge, normal departure after rearm and a city launch. Inspect contact, landing and post-charge drift.
- [ ] **6.** Commit with `git add game/{slingshot,traversal}.gd game/combat/roof_charge.gd tools/roof_charge_test.gd COMBAT-MASTERY.md && git commit -m "Convert aimed rooftop slingshots into combat rushes"`.
