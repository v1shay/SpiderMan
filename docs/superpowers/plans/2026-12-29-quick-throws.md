# One-Tap Object Throws Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the displayed F prompt catch and throw one object at a plausible target in a single press.

**Architecture:** Throwables owns selection, possession, throw phases and projectile collision. The HUD draws its choice, playtest routes F and a verified take table supplies wrist events.

**Tech Stack:** Godot 4.7, GDScript, WebGL 2, Python 3.10+, Node 20+.

**Spec:** [Rooftop combat review, charges and quick throws](../specs/2026-12-29-rooftop-charges-and-throws.md)

## Global Constraints

- Godot 4.7, GDScript, WebGL 2, Python 3.10+ and Node 20+. No new runtime dependencies.
- Preserve R melee, T enemy webs and reels, automatic finishers, ordinary city movement and the roof's updraft exclusion.
- Use existing or user-supplied motion only. Preserve follow-through except on a real interruption. No new poses, impact rings, gadget wheel or ultimates.
- Verify at 60 and 120 physics ticks per second and in the rebuilt browser game. Keep display resolution and population unchanged.

## Review Focus

1. Two overlapping candidates cannot change ownership between display and press.
2. An object seen by the camera but blocked from both hands cannot be selected.
3. Repeated F, held T and city carry must never start a second action.
4. An interrupted gun pull or unloaded prop must not lose or duplicate the item.
5. A moving target should usually be hit but a wall must always win.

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

- `game/combat/throwables.gd` owns selection, object lifetime, aim and collision. `game/combat/display.gd` renders the selected badge.
- `game/playtest.gd` routes F. `game/combat/training.gd` preserves enemy T behavior and owns player playback.
- New `tools/combat/fit_throws.gd`, `tools/combat/throws.json`, `game/combat/throw_takes.res` and `game/combat/throw_bank.gd` isolate verified motion and events from the old special bank. Document provenance in `game/combat/SOURCES.txt`.
- Extend `tools/throwable_test.gd`, `tools/special_moves_test.gd` and `tools/combat_timing_test.gd`. Update `COMBAT-MASTERY.md`, `FIGHTING-SYSTEM.md` and `AGENTS.md` for the actual bindings.

### Task 1 · Verify releases on the supplied rig

**Files:** Create the four motion files above. Modify `game/combat/SOURCES.txt` and `tools/special_moves_test.gd`.

**Interfaces:** Produce `ThrowBank.entries() -> Array[Dictionary]` with keys `id`, `family`, `rig`, `take`, `sha256`, `bind_sha256`, `kinds`, `hand`, `grip`, `catch_s`, `release_s`, `end_s`. Times are measured playback seconds at normal combat speed. `ThrowBank.choose(kind: String, airborne: bool, delta: Vector3) -> Dictionary` returns a compatible entry or an empty dictionary.

- [ ] **1.** Add `_quick_bank()` to the special moves suite. Check every take on the existing striker fixture and both mirrored grips.

```gdscript
var bank = preload("res://combat/throw_bank.gd").new()
var rows: Array = bank.entries()
var allowed_families := ["F6170","F0069","F0717","F0350","F1459"]
var seen := {}
check(rows.size() == 5,"five distinct WieldThrow families")
for row in rows:
    check(row.take == "WieldThrow" and row.family in allowed_families,"Wield releases only")
    check(not seen.has(row.family),"no family duplicates")
    seen[row.family] = true
    check(row.catch_s > 0. and row.catch_s < row.release_s,"hand receives first")
    check(row.release_s <= .45 and row.end_s > row.release_s,"fast release with recovery")
    check(row.sha256.length() == 64 and row.bind_sha256.length() == 64,"recorded provenance")
for kind in ["Rock","Crate","Planter","Rifle"]:
    check(not bank.choose(kind,false,Vector3.BACK*5.).is_empty(),"supported "+kind)
```

- [ ] **2.** Run `run_checks special_moves`. Expect missing throw bank.
- [ ] **3.** Inspect the [five WieldThrow releases and their five alternate rig takes](../specs/2026-12-29-move-index.md#throw-candidates-from-motion-studio) in controller, gameplay, micro and rig views. Compare each with S06–S08. Require group Weapon attacks, kind Toss and exact take WieldThrow. Exclude all other takes even if the actor appears to wind up for a throw. Review the five other Wield attacks separately with no gameplay binding. Log exact take, rig, family, duration and rejection reason or measured contact events. Use only supplied source clips with matching bind poses. If fewer than five pass, report the verified count and missing sources. Continue the independent selection and aiming work in Task 2. Keep the old playable path until replacements pass.
- [ ] **4.** Implement the fitter with `-- <source-directory>` after the Godot script path. Verify source and bind digests against `throws.json`. Fit full spans using the existing neutral skeleton convention. Measure the moving grip relative to the appropriate wrist or both wrists. Reject sustained grip error over 0.08 m, torso intersections, mismatched trajectories, sliding feet, clipped recovery and any take requiring accelerated cuts to meet 0.45 s. Save accepted takes separately with metadata. Choose by object, movement state and direction, cycling unseen compatible families first. Do not author substitute keys.
- [ ] **5.** Run `"${GODOT:-godot}" --headless --path game --script "$PWD/tools/combat/fit_throws.gd" -- "$THROW_SOURCES"` with the supplied directory, then `run_checks special_moves`. Require green and review each passing clip with the actual prop from front and side.
- [ ] **6.** Commit with `git add tools/combat/{fit_throws.gd,throws.json} game/combat/{throw_takes.res,throw_bank.gd,SOURCES.txt} tools/special_moves_test.gd && git commit -m "Fit verified prop releases and wrist events"`.

### Task 2 · Select what F will take and predict the aim

**Files:** Modify `game/combat/throwables.gd` and `tools/throwable_test.gd`.

**Interfaces:** Consume `_prop(body: StaticBody3D) -> Item`, `_linked(item: Item) -> bool`, `_aim_point() -> Vector3` and `_flight(dt: float) -> void`. Produce `refresh_choice() -> void`, `chosen_mesh() -> MeshInstance3D`, `badge_position() -> Vector3` and `assisted_aim(origin: Vector3, speed: float) -> Vector3`. Return null mesh and Vector3.INF position when none.

- [ ] **1.** Add `_visible_choice()` in the existing supported roof fixture. Test a rock off reticle, two nearly tied objects, an exposed rifle, a partially hidden rifle, camera-only visibility with both wrists blocked and an out-of-range item. Assert retention under 0.02 normalized screen jitter and no selection through cover.

```gdscript
var rock := items.loose[0]
_aim(rock.center() + Vector3.RIGHT*.55)
items.refresh_choice()
check(items.chosen_mesh() == rock.mesh,"near aim without a direct hit")
check(items.badge_position().y > rock.center().y,"prompt above item")
rock.mesh.hide()
items.refresh_choice()
check(items.chosen_mesh() != rock.mesh,"hide invalidates promptly")
rock.mesh.show()
```

- [ ] **2.** Run `run_checks throwable`. Expect missing `refresh_choice`.
- [ ] **3.** Gather loose items, visible enemy gun meshes and nearby eligible semantic bodies via a bounded physics shape query. Dedupe by mesh instance. Check viewport bounds, camera and wrist paths, available hand, size clearance and the existing 12 m reach. Score normalized distance to reticle plus `0.15 * distance / 12`. Keep the prior winner within 0.04 of best. Keep the hand paired with that candidate. Revalidate on press. Do not pin, disarm or disable a collider during selection.
- [ ] **4.** Add `_aim_matrix()` using `_henry` for targets at 4, 8, 12, 16 and 20 m and four horizontal offsets of −1.5, −0.5, 0.5 and 1.5 m. Run stationary and lateral ±3 m/s cases for bulky and light props at each rate. Move targets every tick. Feed the predicted point into the real release and sweep. Count physical hits once per attempt. Initialize all four hit counters to zero. For the empty-view assertion remove all targets and set `origin` to the release position.

```gdscript
check(stationary_hits == 20 and lateral_hits >= 18,"assisted clear lanes")
check(covered_hits == 0 and late_evasion_hits == 0,"physical misses")
check(items.assisted_aim(origin,29.).is_equal_approx(items._aim_point()),"empty view follows aim")
```

- [ ] **5.** Run `run_checks throwable`. Expect missing `assisted_aim`.
- [ ] **6.** At release choose the closest to reticle among visible living targets within 24 m, using range for ties. Require sight from camera and release point. Predict core position using measured movement over the last physics step, capped to 0.65 s and 2.5 m of lead. Use the existing gravity compensation, 21 m/s bulky and 29 m/s light speeds, moving hitboxes and swept world collisions. Never correct in flight. Fall back to the camera ray.
- [ ] **7.** Run `run_checks throwable`. Expect green at both rates, including misses across a newly introduced wall and a target that dodges after release.
- [ ] **8.** Commit with `git add game/combat/throwables.gd tools/throwable_test.gd && git commit -m "Select visible throwable props and lead exposed targets"`.

### Task 3 · Ship a single F press from badge through follow-through

**Files:** Modify `game/playtest.gd`, `game/combat/{display,training,throwables}.gd`, `tools/{throwable,combat_timing}_test.gd` and the three guides in the file map.

**Interfaces:** Consume Tasks 1–2. Produce `Training.try_quick_throw() -> bool`, `Throwables.quick_throw() -> bool` and `Training.play_throw(entry: Dictionary, left: bool) -> void`. Return true when the F event belongs to an active or displayed throw, including a stale press canceled during revalidation.

- [ ] **1.** Replace old hold-T object expectations with `_one_press()` in the Objects fixture. Use the real training fixture for F dispatch and T regression tests. Preserve existing gun, collision, borrowing, damage, suit change and enemy web coverage. Add assertions for refused auto-repeat, city fallback, stale identity, canceled pull and interrupted follow-through.

```gdscript
_aim(items.loose[0].center())
items.refresh_choice()
check(items.quick_throw() and items.active,"one F starts now")
var selected = items._item.mesh
items.quick_throw()
check(items._item.mesh == selected,"same input cannot recast")
_step(.45+dt)
check(items.phase in [Objects.Phase.FLIGHT,Objects.Phase.FOLLOW],"no hold or release input")
check("hold" not in roof.poses,"no idle pose")
check(roof.hits.size() <= 1,"single impact")
```

  For pre-release interruption, assert the original collider layer and transform, zero stream pins and exactly one weapon either equipped or dropped. For early impact, assert the pose remains active through the recorded end. For input integration count `_interact()` calls, expecting zero under a visible or stale badge and one in the city. Require an ordinary T shot and T reel over a prop, and F eligibility after RR recovery.
- [ ] **2.** Run `run_checks throwable combat_timing`. Expect missing quick throw dispatch.
- [ ] **3.** In `display.gd` draw one filled contrasting 32 px F keycap with 18 px text above the chosen object's projected top, scaled with the HUD. Clamp to viewport and separate from the reticle. Keep the selected outline. Hide during blocked states, carrying, pending input, incompatible poses and when no verified take fits. Replace the old T prompt and footer with `F  Throw`.
- [ ] **4.** In `playtest.gd` handle the existing non-echo inspect press after modal gates. If active training consumes it, mark handled and return before `_interact()`. Otherwise preserve inspection and carry. Remove the provisional object press, hold, release and RR exclusion from T handling. Preserve T line timing and manual web cooldown independently.
- [ ] **5.** On accepted F launch the strand immediately. Pull toward the recorded hand contact, not a camera offset. Advance one clip clock across cast, reel, catch, release, flight and recovery. Do not restart it on phase changes. Use Task 2 aim at release. Apply damage only through `_flight`. Preserve separate pose and projectile lifetimes. On interruption release visuals and restore borrowed props or safely drop an already disarmed rifle exactly once. Update fixture playback and all guides.
- [ ] **6.** Run `run_checks throwable special_moves combat_timing combat rooftop melee_web impact paired_reaction`. Expect green. With the server stopped run `python3 tools/build.py && python3 tools/check.py && node tools/serve.mjs`. Require passing checks and port 8898. Record F with a crate, rock and gun, overlapping badges, light and heavy targets, an interruption, T over a prop and city inspection. Verify release within 0.45 s excluding hitstop, full recovery and no visible hand snap.
- [ ] **7.** Commit with `git add game/playtest.gd game/combat/{display,training,throwables}.gd tools/{throwable,combat_timing}_test.gd COMBAT-MASTERY.md FIGHTING-SYSTEM.md AGENTS.md && git commit -m "Catch and throw the highlighted object on one F press"`.
