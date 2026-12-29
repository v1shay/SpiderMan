# Rooftop combat feedback implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal** — Make a quick H parry reliable and make automatic R webs visible from behind the player.

**Architecture** — Keep guard timing and strike contact in combat physics. Drive prompts and silk from those same events. Reuse the existing strand renderer and web patch.

**Tech Stack** — Godot 4 GDScript and the desktop export.

**Spec** — [Rooftop combat redesign](../specs/2026-12-28-rooftop-combat-redesign.md)

## Global constraints

Keep the 150 ms parry, two blocks or 900 ms guard, 450 ms lockout and 600 ms counter. Preserve R charge tiers, reach, damage, manual T ownership, traversal and the 60% web target. Use installed assets.

## Review focus

- A 50 ms H tap must protect against a frontal kick at 100 ms.
- A second press during a tap cannot move the deadline.
- Releasing H must leave Q and U available.
- A very close jab must show silk across hitstop, with no extra pull.
- A cancel, occlusion or miss must never leave a live web or free T mark.

### Task 1 — Tap parries

- [x] In `tools/rooftop_test.gd`, test H keydown, release, contact, expiry, repeat presses, frontal direction and Q ownership. Run the rooftop test and confirm the quick tap fails.
- [x] Separate physical key-up from cancellation in `game/combat/guard.gd` and `training.gd`. Use the same heading for the stance, cue and hit check. Show the incoming melee windup, result and counter time in `display.gd`.
- [ ] Run `"$GODOT" --headless --path game --script "$PWD/tools/rooftop_test.gd"` and commit once green.

### Task 2 — R web visibility

- [ ] In `tools/melee_web_test.gd` assert a short R keeps visible silk past contact, then retracts and clears on cancel. Confirm the current strand disappears on contact. Extend the test strand in `tools/combat_test.gd` to sample the curve.
- [ ] In `game/combat/melee_web.gd` give an attached cast an outward arc and a visual release with no force. In `training.gd` name confirmed assists. In `target.gd` share the existing web surface placement with an independent short-lived patch.
- [ ] Run the melee web and combat tests as above, then commit. Run `python3 tools/build.py && python3 tools/check.py`, replay the close jab and kick with real rigs and verify both mixed routes. Record results in `docs/rooftop-verification.md` and controls in `COMBAT-MASTERY.md`.
