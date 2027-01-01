# Combat webs and walking implementation plan

**Goal** — Make suspension and swings read clearly and restore a planted walking gait.

**Architecture** — Training owns a reusable support strand, separate from strike, traversal and manual lines. Traversal owns ordinary walking. Combat keeps the faster reviewed strides and solo auditions.

**Tech stack** — Godot 4.7, GDScript, web export.

**Spec** — Player feedback on floating finishers, swings and walking. See [the combat guide](../../../AGENTS.md).

## Global constraints

Keep input, damage, movement speed, contact, hitstop, kits, existing attacks and display settings intact.

## Review focus

Cover both inverted holds, open sky, blocked sight, real traversal ropes and walk-to-attack transitions.

### 1. Visible support

- [x] In `tools/combat_support_test.gd`, check live rig endpoints, both holds, free wrists, clear paths and cleanup. Run against the previous implementation to confirm the missing line.
- [x] Add `draw(arena)` and `clear()` in `game/combat/combat_support.gd`. Drive intervals from fitted clip time and animated bones. Wire into the draw and finish paths in `game/combat/training.gd`. Keep gameplay tethers independent.
- [x] Verify a moving wrist, inverted feet, interruption, hitstop and normal traversal takeover at 60 and 120 Hz.

### 2. Walking

- [x] Exercise standard walking at 2.15 m/s, jogging, stopping, switching direction and attacks in `tools/gwen_context_test.gd` and `tools/mixed_review_test.gd`.
- [x] Adjust `game/combat/gwen_context.gd` to leave slow movement to the ordinary gait controller and match faster clips to measured foot travel. Use the planted toe speeds in `game/hero_pose.gd` and retain a continuous walking cycle in `game/traversal.gd`.
- [x] Run `python3 tools/build.py && python3 tools/check.py` and the project combat suites at both rates. Check the packed player and local game route.
