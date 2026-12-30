# Rooftop combat review, charges and quick throws

Review baseline `final-fighting-system-fully-updated` at `fa4a896`. The three plans can land independently. The numbers below are proposed playtest settings.

## Shared constraints

- Godot 4.7, GDScript, WebGL 2, Python 3.10+ and Node 20+. No new runtime dependencies.
- Preserve R melee, T enemy webs and reels, automatic finishers, ordinary city movement and the roof's updraft exclusion.
- Use existing or user-supplied motion only. Preserve follow-through except on a real interruption. No new poses, impact rings, gadget wheel or ultimates.
- Verify at 60 and 120 physics ticks per second and in the rebuilt browser game. Keep display resolution and population unchanged.

## Current selection

[Move index and Studio shortlist](2026-12-29-move-index.md) maps the review IDs to this exact bank. There are 30 light, 22 medium and 21 heavy entries from 65 sources. Full charge links existing performances. The sheet identifies 13 distinct authored sequences across 15 route entries. It separates an individual cut from the exchange using it, so a complaint about a shoulder pull need not remove every reel catch. Its 169 previews include alternate uses, responses and nine rooftop examples recorded in native Godot.

The 14 flagged cuts have been removed. Keep existing IDs stable on future passes. Resolve the IDs against fa4a896 before changing any order. Delete the selected mapping from the catalog, rotations, links, counters, exchanges, contacts, finishers and reaction paths that use it. Replace required route steps with compatible retained clips. Remove a source from the active bank only when no retained motion uses it. Add a regression check against reintroducing the exact retired cuts, including through fallback routes. Check each full rotation and affected chain before clearing the corresponding flags. Do not infer flags from a shared source name.

## First jet and Y

Use the first accepted airborne Space jet per active rooftop crew as the charge. The ordinary jump stays the first press. Grounding or reattaching a swing can recharge the ability but cannot grant another protected opener. Crew reset grants a fresh one. Two softened swings remain independent. The decision occurs at takeoff, including when the jet initiates the fight.

Prefer a living, exposed opponent in the forward half of the view within 12 m. Launch along the chosen line with no further steering assistance. The jet can whiff safely toward the player's heading. Limit it to 8 m over 0.32 s. Keep the body low enough to connect from a normal jump. Do not snap down from above, pass through a roof lip or permit stored acceleration to carry the player off the deck after the charge. Use the rotated roof footprint plus real clearance and support. Stop with 0.75 m of edge margin where available. A player starting closer can move inward. Free traversal resumes after normal rearm.

Keep grounded Y hold and release, the 0.24 s minimum and 1.58 s full charge. With a clear enemy lane, convert release to a low rush of 6–12 m over 0.36 s according to charge. Use actual web pins, including visible roof anchors when skyline acquisition fails. With no eligible opponent, retain normal slingshot behavior. A combat-only anchor that loses its target retracts safely. Do not spend the arm jet, invent a web anchor or redirect a launch after release.

Both moves use the real traveled path from its first powered displacement. Each crossed opponent can take one hit per launch. Apply the current arm hit rules with base 42. Y has base 30–50 by charge. Keep zone, stale move, knockdown, knockback, scoring and impact feedback. No damage for proximity alone, blocked travel or canceled motion.

## One-tap F

When free to act in rooftop combat, show a high-contrast F over the best visible eligible object within 12 m of a free wrist. Include rocks, loose crates, supported movable planters, dropped guns and exposed enemy rifles. Keep selection stable as the camera moves between candidates. Highlight only the object that F will take. A stale highlight must never turn into a different interaction. With no combat affordance, F keeps city inspect and carry. T retains enemy web shots, tethers, reels and combos. Retire only the old hold-T object interaction.

Press F once. Start the line immediately, catch the object at the moving hand and throw in one continuous performance. No hold, release input, second press or exact crosshair required. Target release within 0.45 s of accepted input at normal simulation speed. Across short and long performances, preserve the visible wrist release and recovery. Do not play the old idle hold. The current pull, hold and release are S06–S08 in the sheet. The old minimum before flight is 0.22 + (12 + 8) / 30 / 0.78 ≈ 1.075 s.

Prioritize a visible living enemy near aim within 24 m. Predict modest movement until the release frame. With no legal target, throw along the camera ray. After release, gravity and swept collisions decide what happens. No homing, remote damage or shots through cover. For each weight class and tick rate, require 20/20 stationary hits and at least 18/20 lateral hits on clear lanes. Test cover, sudden evasion and interruptions separately. A disarmed gun must not duplicate or vanish on cancellation. Restoring borrowed world props must release their streaming pins.

## Choosing the replacement throws

Use the [Wield shortlist](2026-12-29-move-index.md#throw-candidates-from-motion-studio) from Motion Studio → Weapon attacks. The shortlist has ten different motion families. Five are WieldThrow releases. The other five are weapon strikes for review only. Preserve R and its current push behavior. Keep all non-Wield motion out of the replacement pool.

For F, test N6170 first for a planted level throw, N2833 for a stepping throw, N0717 for a dipping release, N1932 for a high grip and N1459 for a low target. The index also lists five alternate WieldThrow takes. Use at most one verified take per family. Do not turn swings or jump attacks into fake throws. Never add a duplicate to fill a quota.

The Studio metadata is a shortlist. N6170 previously lacked a continuous two-hand hold, which the one-tap input no longer needs. N1932 still needs a verified bind rig. Check each source on its supplied matching skeleton. Measure both wrists, the prop grip, the release frame and the recovery on the player rig. Reject foot sliding, grip drift, body clipping, unsuitable release direction or truncation. Keep a fast handoff and full follow-through. Report any family that lacks a usable source or misses the timing target.

## Playtest

Rebuild and check, then enter the locker and follow Combat Training. Capture the F prompt and catch in one continuous shot. Repeat against a moving fighter, with a gun and with a wall blocking the target. Run the jet facing an opponent and facing an edge, then deliberately depart after rearm. Record short and full Y releases and an ordinary city launch. Review the gameplay and slow playback for contact, recovery and control return. Report the actual results separately from these targets.

## Full R crowd movement

Keep the current 500 ms Full charge threshold and one release. With several reachable fighters, Full R should routinely move the player from one opponent to another on its own. No direction, extra R, T or Space required. Favor compatible standing chains with two or three separate attacks when a group is available. Rotate among them. Keep the single-opponent rotation and lighter R presses intact. An explicit direction can favor a legal opponent. A launch, throw, slam, tether, staged arm attack or finisher requiring the same partner stays together. Resume automatic switching at the next flexible transition.

Switch only after a real, clean hit and the end of that attack's performance. Keep multi-contact attacks whole. Prefer an untouched opponent within 8 m and 2.6 m of vertical separation, then a prior opponent other than the last one, then the current one. Skip blocked paths, broken footing, dead or held targets and incompatible poses. When a normal strike step cannot cover the gap, use a visible, short web-assisted hop with an existing fitted motion. No teleport, forced camera cut or bonus damage in transit. Recheck on arrival. Enemies can hit the player during travel. A new input or interruption takes priority. Charge and damage budgets stay unchanged.

Demonstrate a single neutral Full R reaching two and three fighters in the open. Verify a single opponent, an airborne route, a lethal first contact, a wall between opponents and a dodge midway through travel. A clean lethal hit may continue to a different living opponent on a flexible step. A miss or block cannot.
