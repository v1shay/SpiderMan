# Rooftop Web Choreography Implementation Plan

The [verification report](../../rooftop-verification.md) records the implemented behavior, staged scenarios and limits of the browser check. The tasks landed together on the feature branch.

**Goal:** Make the two fighters rise together, let ordinary melee move them around each other on a live web and give decisive impacts room to read.

**Architecture:** Select the two performances and their travel path before starting a contextual R move. Reuse the existing strike, damage, web attachment, input and interruption logic. Give the camera and local combat clock a common real-time impact event.

**Tech Stack:** Godot 4.7, GDScript, AnimationLibrary, Python 3.10+, Node 20+, desktop and compact WebGL 2 exports.

**Spec:** [Rooftop combat study and playable goals](../specs/2026-12-29-web-choreography.md)

## Global Constraints

- Work on `feature/web-choreography` from `9b8bcb3`. Leave the comparison branch, production and deployment alone.
- Preserve R thresholds of 120/300/500 ms, costs 5/10/18/18, Full routes, 46 m T range, 35% aim boost, T–T, T–R, R–R–T, R–T–R, held T at 220 ms, Space, Q, double-tap dodge, earned finishes and roof safety. No gadget bindings or ultimates.
- Only play existing project animations. No new keyframes or authored clips. Keep full authored follow-through unless interrupted. Count unique paths separately from mirrors. Do not rebake the banks.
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

Paths below are relative to the repo root. `game/combat/training.gd` remains the owner of input, action selection and contact. `air_combat.gd` owns pursuit. New `game/combat/web_exchange.gd` owns paired motion and phase boundaries. `melee_web.gd` keeps strand ownership. The existing special and paired banks supply poses. `impact_time.gd` supplies timing to traversal's existing camera. The tasks share this one encounter and can land separately.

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

The user's review changes the initial approach. Use existing fitted clips for every exchange. Never key or bake new poses. Retain ordinary R access without requiring exact steering. Every clean launcher follows, automatic web throws can damage multiple bystanders, and double pulls, wall, floor and prop restraints are available without a separate gadget. Preserve the original camera for ordinary strings. Add impact sound, shake and shockwave effects to the stronger events. The gadget wheel is deferred.

### 1. Launch and aerial pursuit

- [x] Preserve W + R and allow R within 80 ms of a second W. Keep the plain double-tap dodge.
- [x] Lift both fighters on a legal grounded launch, retain recovery and keep the queued follow-up. Preserve Space as a fallback if clearance returns.
- [x] Cover interruption, resistance, blocked paths, held movement and different input rates in `tools/rooftop_test.gd`.

### 2. Neutral web exchanges

- [x] Use supported travel, a clear path and existing slide or cartwheel clips before a rear strike. Retain the opponent after changing sides.
- [x] Link a rear catch into a shoulder release and a crowd catch into a circular throw. Allow incoming hits to interrupt either actor.
- [x] Sweep the moving body and line. Credit each bystander once, including on the combo display.

### 3. Environmental contacts

- [x] Pull two enemies with separate wrists, damaging both only on collision.
- [x] Use floor, wall and nearby prop anchors with line tension, obstruction checks and independent release. Preserve the rooftop rescue and updraft exclusion.

### 4. Sustained attacks and playback

- [x] Fit reduced gravity to recovery, reel a drifting opponent and zip between elevations. Allow one floor rebound per pursuit.
- [x] Keep airborne follow-ups within reach even when the automatic continuation uses a heavier clip. Clear queued attacks after the last knockout.
- [x] Restore recoveries and slow the fastest cuts. Record frame bounds in [the inventory](../../../tasks/rooftop-animations.md). Reuse existing poses throughout.

### 5. Impact and camera

- [x] Use real-time envelopes and a 2.5 s cooldown with priority for a finish. Keep input timers and the city on normal clocks.
- [x] Check camera clearance and both fighters before reframing. Let manual aim, interruption and pause restore control. Add sound, shake and expanding impact rings.

| Event | Minimum rate | Ramp in / hold / ramp out in ms |
|---|---:|---:|
| Perfect dodge or launch | 0.25× | 50 / 420 / 180 |
| Major impact | 0.18× | 50 / 600 / 250 |
| Finisher | 0.10× | 60 / 800 / 340 |

### 6. Verification

- [x] Require at least eight crossings and six shoulder releases per 20 solo trials, five multi-target sweeps per ten group trials and 60% visible automatic webs in each mixed replay.
- [x] Rebuild both packs. Run the following suites, inspect the staged captures independently and repeat after corrections.
- [x] Check Chrome startup, the locker handoff and Web Audio playback. See the verification report for browser coverage.

```sh
run_combat_checks combat henchman arm_strike rooftop melee_web roof_vent combat_timing special_moves paired_reaction throwable web_exchange impact
```
