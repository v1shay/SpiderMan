# Implementation Plan: Henry, real hitboxes, R melee and T webs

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
