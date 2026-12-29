# Rooftop combat redesign implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make simple R and T inputs produce legible, varied, web-assisted fights that players can steer, interrupt and extend in the air.

**Architecture:** Keep one combat clock in `Training._physics_process`. Small per-encounter objects choose a legal motion, remember player intent, own a bounded sequence, track defense and run physical web actions. Training remains the only authority for attack starts, stamina, impact and interruptions. Traversal owns player movement, the squad owns enemies and the HUD reads their state.

**Tech Stack:** Godot 4.7 GDScript, existing exported animation libraries and rigs, Godot headless fixtures, Python 3.10+, Node 20+ and the WebGL 2 build.

**Spec:** [Rooftop combat redesign](../specs/2026-12-28-rooftop-combat-redesign.md). Approved and implemented on `feature/rooftop-combat-redesign`. The proposed numbers below were starting values. The [current controls](../../../COMBAT-MASTERY.md) and [measured results](../../rooftop-verification.md) describe the playable build.

## Execution record

Each check marks a delivered task. The original step descriptions below preserve the design intent, including proposed test names and commit boundaries. The implementation combined shared controller changes and split the tests into six suites.

- [x] 1. Separate standalone tiers and cycle compatible takes. Check fitted poses on links.
- [x] 2. Start sequences from Full or clean strikes.
- [x] 3. Allow steering and cancellation at a link.
- [x] 4. Reconnect T taps and preserve the target through a charged reel.
- [x] 5. Add physical wrist webs to R and verify the 60% threshold.
- [x] 6. Resolve guard, parry, punishment and recovery counters.
- [x] 7. Exclude roof vents and ease the first two swings and ground jumps.
- [x] 8. Follow a launch voluntarily and redirect a falling opponent.
- [x] 9. Reserve five equipped opportunities per twelve eligible starts.
- [x] 10. Add crew roles, wall rebounds, disarms and collision checks.
- [x] 11. Catch ring-outs and release suspended opponents.
- [x] 12. Earn and confirm contextual finishers while keeping Q available for swinging.
- [x] 13. Rebuild, test and document the encounter. Native Godot covered rooftop combat. Headless Chrome covered the game handoff after fullscreen testing stopped early.

The [report](../../rooftop-verification.md) distinguishes the checked-in fixtures from temporary packed replays and describes the limits of the visual review.

## Global Constraints

- Work only on `feature/rooftop-combat-redesign`, starting at `64abee0`. Keep `feature/nyc-combat-training` and production untouched. No publication.
- Use the installed takes first. Keep the 84 ordinary names, 75 underlying sources, 17 multi-contact moves, six kits, contact tests and attribution. Preserve natural phases, distinguish mirrors from new source material and document any incompatible pairing. No new asset hunt, boss, ultimate, kit-specific fighting style or permanent studio.
- R includes kicks. Keep the 120/300/500 ms thresholds, 5/10/18/18 stamina costs, direction memory of 250 ms, 300 ms buffer and 1.15 s link. Preserve F, E, unmodified Q, left mouse, Space, U, evade, menus and crew controls.
- At least 60% of all melee starts on each acceptance route must visibly use an automatic physical web. Manual shots, marks, lines and cooldowns retain independent ownership. Preserve all ten web actions in the spec.
- Keep native world scale, simulation density, reflection coverage, loading and city ownership. No debug capture in the shipped game. No blanket input override or forced movement through cover.

## Review Focus

1. T is tapped twice before the first shot lands. Exactly one shot and at most one valid reel should result. Test in Task 4.
2. A jump, dodge or hit coincides with hitstop and a queued link. The old action must not hit or debit again. Test in Task 3.
3. An automatic web loses its target to cover while T or a swing is already active. Only its own strand and force should disappear. Test in Task 5.
4. The first swing starts near an edge after eight seconds in combat. It should stay on the roof, and a second intentional swing should allow escape. Test in Task 7.
5. Two enemies fall together as the player resets or leaves. Each defeat, strand, HUD and crew slot must be released once. Test in Task 11.

## Work order and file ownership

**First playable checkpoint, Tasks 1–5.** Give R distinct standalone choices and automatic sequences, retain player control, then connect manual and automatic webs. **Complete encounter, Tasks 6–13.** Add defense, movement, arm cadence, physical interactions, rescue and earned finishes. Each task ends on a playable build. Keep the sequence in one plan because the same contact, input and cancellation contracts govern all these systems.

| Area | Sources and responsibility |
|---|---|
| Motion | `game/combat/moves.gd` keeps authored windows. New `catalog.gd` owns tier and purpose. `rotation.gd` owns cycles. `links.gd` owns route data. New `sequence.gd` owns execution state. |
| Input and contacts | `game/combat/training.gd` coordinates the existing player, strands and poses. New `intent.gd` records button history, `melee_web.gd` manages temporary lines, `guard.gd` handles defense. |
| Physical world | `game/traversal.gd`, `game/charge_jump.gd`, `game/combat/opening.gd`, `air_combat.gd` and `arm_strikes.gd` retain their respective solvers. New `environment.gd` tests surfaces and body pairs. New `rescue.gd` owns dangling enemies. |
| Roof vents | New `game/combat/training_roof.gd` identifies the deck and its vents for `game/thread_zip.gd` and `game/air_flow.gd`. The filtered outlet list feeds `game/air_effects.gd`. `game/web_wings.gd` clears thermal cues on entry. |
| Opponents and rewards | `game/combat/target.gd`, `henchman.gd`, `squad.gd`, `player_health.gd`, `display.gd` keep current responsibilities. New `finish.gd` owns Focus, structure, eligibility and short camera cues. |
| Verification | Extend `tools/combat_test.gd`, `tools/henchman_test.gd`, `tools/arm_strike_test.gd`. Update `COMBAT-MASTERY.md`, `FIGHTING-SYSTEM.md` and `tasks/rooftop-animations.md` with measured results. |

## Verification convention

Run from the repository root. The original labels **C**, **N** and **A** mean the first three commands in order. **All** now includes rooftop, melee web and vent tests. Set `GODOT` to the local Godot 4.7 executable and build first to supply the six kits.

```sh
"$GODOT" --headless --fixed-fps 60 --path game --script "$PWD/tools/combat_test.gd"
"$GODOT" --headless --fixed-fps 60 --path game --script "$PWD/tools/henchman_test.gd"
"$GODOT" --headless --fixed-fps 60 --path game --script "$PWD/tools/arm_strike_test.gd"
"$GODOT" --headless --fixed-fps 60 --path game --script "$PWD/tools/rooftop_test.gd"
"$GODOT" --headless --fixed-fps 60 --path game --script "$PWD/tools/melee_web_test.gd"
"$GODOT" --headless --fixed-fps 60 --path game --script "$PWD/tools/roof_vent_test.gd"
```

Each named test goes in its suite's `run()`. Use existing `check(condition, label)` with the assertions below. Names inside assertions refer to the observations from the described fixture. Use `_link_roof()`, `_press_r()`, `_held_line()`, `_box()` and actual key events for integration, not a second implementation of the rules. Advance physics explicitly. A red step must fail on the named behavior. A missing method can fail first, then verify the behavior after introducing its signature. Green means exit 0, “0 failures” and no script errors. Keep old regression cases. Rebase expectations only where the spec changes the behavior. Before each listed commit stage only the files in that task and run `git diff --cached --check`.

- **Baseline after approval.** Confirm `git branch --show-current` and `git rev-parse --short HEAD` against the design commits. Stop local serving before `python3 tools/build.py && python3 tools/check.py`. Expect both boot packs, 297 region indexes, 88,513 map files and six kits in `dist/arm_kits`. Run All, then `node tools/serve.mjs`. Use the [fall opening](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall), Enter, aqua Combat Training marker and key 4. Record the Task 13 routes and native resolution on the unchanged gameplay baseline. Keep diagnostics outside the checkout.

---

### Task 1. Separate standing tiers and restore readable motion cycles

**Files** — Create `game/combat/catalog.gd`. Modify `game/combat/{moves,rotation,training}.gd`. Test C.

**Interfaces** — Consume `Moves.TAKES`, `Moves.source_id(move: String) -> String`, `Moves.impact_time(move: String, beat := 0) -> float`. Produce `Catalog.home(move: String) -> int`, `Catalog.options(group: String, level: int) -> Array`, `Catalog.profile(hero: Node, move: String, mirrored: bool) -> Dictionary`. Keep `Rotation.pick(group: String, level: int, eligible: Array, preferred: Array) -> String`. Pass only legal candidates to pick. Catalog imports Moves. Training and Rotation call Catalog. Moves does not import Catalog.

- **1. Test C** in `_tier_ownership()` and `_motion_cycle()`. Enumerate names and their canonical sources. Assert `names.size() == 84 and sources.size() == 75 and multi == 17`, `overlap.is_empty()`, `home_cross_jab == 0 and home_double_spin == 2`, `neutral_counts == [21,17,16]` and `full_singles.is_empty()`. With seed 7, exhaust two rounds of a fixed pool. Assert `cycle.size() == eligible.size() and last != next` when alternatives exist. Alternate a low and a standing target, block the first choice, then restore it. Assert `invalid_picks == 0 and restored_seen`. A/D must show opposite contact limbs.
- **2. Run C** and confirm shared neutral sources and Full singles violate the assertions.
- **3. Allocate** the spec's three rows in order. Reuse each row across close, mid and far. Additional Light homes are Cross, Jab, Hook, Body hook, Double hook, Uppercut, Falling palm, Floor press, Vaulting fist and Diving fist. Additional Medium homes are Drive, Haymaker, Rising blow, Flip kick, Leg sweep, Plunge, Spring kick, Swing kick, Rake and return and Swinging fist. Additional Heavy homes are Sweep, Windmill, Rising kick, Leaping uppercut, Axe kick, Double palm, Somersault heel, Anvil, Dive and kick and Wire boots. Keep alternate cuts as openers or matching directional choices. Merge the old context rows by name and filter by home for ordinary selections. Keep explicitly requested airborne and tethered techniques in their own contextual tables. If a directional row is empty choose a matching limb and reaction at the same level, then legal neutral at that level. Full enters Task 2 routes. During this checkpoint map a Full request to a Heavy opener at Full timing and cost, with no Full singles stored.
- **4. Fit and cycle.** In the existing two-clips-per-frame preparation, cache fitted entry and exit limb positions, first/last velocities, planted foot, hip facing and angular velocity, displacement, contact times, projected reach, reaction, required surfaces and recovery boundaries. Use per-suit fitted clip metadata, mirrors on demand. Sample endpoints and 1/30 s inward using the fitted tracks. Reject missing limbs, incompatible heights and blocked paths. Prefer a matching plant and travel direction, then lowest summed squared limb displacement at the join within unused compatible choices. Use seeded ties, avoid recent source and sequence repeats, and retain deferred cuts. Key cycles by tier and intent rather than the old `SETS` length. Preserve learning by input. Do not slow every move or truncate multi-hit recoveries. Update old fixed pool, opener, 4-tier and arbitrary first-impact ceiling tests to cover the new assignments and physical windows.
- **5. Run All.** Verify mirrored and ordinary hits on the fitted striker, old dash/line cases and no unselectable source in the union of ordinary, contextual and opener paths.
- **6. Commit** `Separate standalone strike tiers and cycle compatible motions`.

### Task 2. Make Full and clean strikes start linked attacks

**Files** — Create `game/combat/sequence.gd`. Modify `game/combat/{links,rhythm,training}.gd`. Test C.

**Interfaces** — Consume Task 1 and `Links.ready(age: float, impact: float, duration: float, level: int, final_hit: bool, landed: bool, spent: bool) -> bool`. Produce `Links.routes(group: String, opener: String) -> Array` of ordered move names with required places, `Sequence.begin(level: int, group: String, target: Node, now: float) -> void`, `confirm(target: Node, clean: bool, timed: bool, changed: bool) -> void`, `next_step(group: String, target: Node) -> String` and `clear() -> void`. Use combat seconds for `now`.

- **1. Test C** in `_sequence_entry()`. Release at 119, 120, 299, 300, 499 and 500 ms. Assert `tiers == [0,1,1,2,2,3]`, `full_starts in [2,3] and full_cost == 18`, `flurry_credits == 1`, `clean_thresholds == [2,3]`, `blocked_auto == 0 and recursive_starts == 0`. Check inclusive −90/+120 ms, early buffering, 1.15 s expiry and a late direction. Require all four original sequences with suitable target state and a deterministic seed. An interrupted Full still costs 18.
- **2. Run C** and verify Full currently resolves as a single move.
- **3. Implement the sequence owner** in the unfrozen combat loop. Use the four spec routes and alternatives Front thrust → Turning heel, Rolling chop → Side kick, Spring kick → Flip kick and Wire boots → Descending cross. Use a compatible seeded cycle of routes. Preserve inherited contact counts and use the original tier speed per step's home after the opener. A legal Full opens even with zero streak. On an empty target swing once and recover. Recheck sight, distance, opponent state and the last damaging beat before every link. Stop after two or three automatic attacks. Offer continued control through the normal buffer. A clean second hit releases an extension if timed, after a parry or with changed R direction or charge class. Otherwise require three. Use actual hit time and deduplicate by attacking action, never by animation frame. Store the release time and compare it with the preceding final hit on the same combat clock. For a clean streak with no matching route prefix choose a compatible two-step extension from the same route table. Failure of a required launch, down or grip cancels the dependent step.
- **4. Budget** the Full sequence as `roundi(1.25 * Rhythm.power(opener_base,500))`. Divide by planned contact count, assign integer remainder to earliest beats, lose missed shares. Use `Rhythm.power(first_extension_base,0)` for an ordinary automatic extension. Apply existing zone, speed, mark and resistance once per confirmed beat. Bypass the ordinary multi-hit premium for pre-divided shares. Watch each player intent once per victim. Do not re-spend or re-prime on automatic steps.
- **5. Run All.** Verify full and partial routes, one stamina debit, zero self-triggered chains and unchanged damage on ordinary standalone strikes.
- **6. Commit** `Start bounded Full and rhythm sequences from confirmed contacts`.

### Task 3. Give an input priority over the next automatic step

**Files** — Create `game/combat/intent.gd`. Modify `game/combat/{training,sequence}.gd` and `game/traversal.gd`. Test C.

**Interfaces** — Consume Task 2. Produce `Intent.push(key: int, held_ms: int, combat_time: float) -> void`, `suffix(keys: Array) -> bool`, `clear() -> void`, `Training.interrupt_sequence(reason: String) -> void` and traversal signal `combat_departed(reason: String)`.

- **1. Test C** in `_steer_and_cancel()`. During hitstop queue a second R, then start a jump, swing, double-tap dodge or enemy hit. Assert `late_hits == 0 and second_debits == 0 and not frozen_target`. A manual R replacing automation starts exactly once. Aim at B after hitting A. Assert `first_victim == a and next_victim == b`. A committed throw still uses A. Test menu, locker, death and rematch with queued keys.
- **2. Run C** and confirm the previous buffered action survives or an accepted movement cannot cancel.
- **3. Implement** a last-three manual action history within 1.15 s between actions. Preserve the 300 ms release buffer through freeze. Process death/menu/hurt, actual jump/catch/dash/evade/guard, explicit player branch, then automatic continuation, in that order. Emit traversal departure only on an accepted change, never on a failed cast or an already attached swing. Permit dodge to cancel a sequence without waiting for the old 45% recovery rule. Drop outstanding attack windows, release frozen roles and clean up only owned effects. Retarget at link entry via movement intent, then camera aim, current target and distance. Ordinary walking steers without canceling. Keep explicit tether target identity.
- **4. Run All.** Confirm the old tests for hitstop, one paid action and physical dash contacts still pass.
- **5. Commit** `Let movement, defense and target changes redirect linked attacks`.

### Task 4. Make tap–tap grapples and explicit web combinations reliable

**Files** — Modify `game/combat/{intent,training,links,display}.gd`. Test C and N.

**Interfaces** — Consume Task 3. Produce `Intent.web_branch() -> String` returning empty, `strike`, `sweep`, `uppercut`, `swing_kick` or `reel_strike`. Produce `Training.try_reconnect() -> bool`. Use the existing Web states and `_valid_tether() -> bool`.

- **1. Test C and N** in `_two_taps()` and `_manual_branches()`. Assert `shots == 1 and reels == 1 and raw_body_damage == 5` with second T before first impact, during freeze and during cooldown. Check 219/220 ms, 1.6 s expiry, fresh marks, sight loss, stalled pulls and heavy/light swaps. Assert `branches == ["strike","sweep","uppercut","swing_kick","reel_strike"]` for the five spec inputs. Check 119/120 ms at the last R and a 500 ms kick-led Full.
- **2. Run C and N** and confirm the existing short tap drops its line and ignores the in-flight second press.
- **3. Implement** one expiring tap target, independent of the five-second damage mark. Start the 1.6 s timer at confirmed tap impact or key-up, whichever is later. Preserve the close impulse once, even when a second T was buffered. Show a small reel cue only when usable. On a second T validate the original live target, mark, range and clear path before restoring the strand. Never shoot twice. Expire at 1.6 s. A new deliberate aim at another opponent can start a new available shot. Match longer manual suffixes first. Give held-line directional throws, slam and air zip priority. A missed or invalid line loses the committed branch. Use the existing physical sweep for the sweep, uppercut and Swing kick. An explicit T action owns its cooldown. Resolve R–R–T only after the two R contacts and a successful short T. A held T still requests a line. That sweep consumes the earned continuation, never stacks another stamina charge on T and cannot also seed R–T–R.
- **4. Run All.** Assert unrequested tap remains a push, T–T remains a reel, T–T–R adds a single paid strike, and no F or E binding changed.
- **5. Commit** `Restore tap grapples and map explicit web branches onto R and T`.

### Task 5. Integrate physical wrist webs into ordinary melee

**Files** — Create `game/combat/melee_web.gd`. Modify `game/combat/{catalog,links,training}.gd`. Reuse `game/web_rig.gd`. Test C and N.

**Interfaces** — Consume Tasks 1–4. Produce `MeleeWeb.choose(move: String, options: Array) -> String`, `begin(kind: String, arena: Node, target: Node, other: Node = null) -> bool`, `step(dt: float) -> void`, `draw() -> void`, `clear() -> void`. Expose read-only `kind`, `attached` and `target`. Tasks 8–10 supply extra physical options through the same owner.

- **1. Test C** in `_web_melee()`. Run 100 straight, unobstructed R starts and 100 mixed starts. Assert `visible_auto >= 60 and auto_mark_grants == 0` per run. Cut the path after release while a swing or T line is active. Assert `lost_force == 0 and manual_id == original_id and shot_wait_unchanged`. Test an opponent stepping away, cover before release, two hands busy, 12.0 versus 12.1 m, and a close web kick with one impact.
- **2. Test C** in `_r_alone()`. Start from neutral with no mark, tether or streak and use only R. Cycle eligible close targets at 60, 180, 350 and 500 ms holds. Assert `web_levels == [true, true, true, true] and light_opener_tug_before_contact and manual_shots == 0`. Count a Light opener only if the first tap itself produces the wrist cast and moves the opponent before impact. Verify a plain Light still connects when a web has no clear path.
- **3. Run C** and verify no ordinary R currently emits a wrist strand.
- **4. Implement** up to two independently owned strands using the real free wrist, `Silk.prepare_surface`, existing `WEB_SPEED`, earliest hitbox versus cover and per-tick sight checks. Fit the release before the intended contact using the existing cast-to-strike blend or a wrist already pointing into the action. Never draw a thread from a planted hand. At normal melee distance include a short chest tug into a punch, reel kick, foot trip and moving wrist catch. Beyond normal range acquire only an aimed, visible target through 12 m. Sweep the approach toward 1.25 m separation at up to 27 m/s. Delay the strike for arrival, stop on obstruction, release on miss. A blocked or resisted attachment cannot drag through geometry. A twin-line Heavy uses one damage window. Keep automatic lines out of `Training.web`, `rhythm.shot` and manual marks.
- **5. Schedule** a shuffled four automatic opportunities per five R-led starts, repaying a skipped opportunity at the next compatible move. Include web variants in the initial Light, Medium and Heavy draws and in Full routes without requiring a previous input. Prefer physically compatible web versions before the draw. Do not force visible misses. Add chest zip → Body one-two → Power hook and web trip → Palm slam routes. Count each actual striking start and only one qualifying wrist release per action. Preserve a plain strike when no safe attachment exists.
- **6. Run All.** Verify both frequency thresholds, line ownership, actual wrist alignment, opponent movement and physical misses. Review the first checkpoint on the active roof before continuing.
- **7. Commit** `Weave automatic physical webs into melee without consuming T`.

### Task 6. Guard, parry and punish an opening

**Files** — Create `game/combat/guard.gd`. Modify `game/combat/{training,henchman,player_health,display}.gd`. Test C and N.

**Interfaces** — Consume Task 3. Produce `Guard.press() -> void`, `release() -> void`, `step(dt: float) -> void`, `resolve(kind: String, source: Node, front_dot: float) -> String` returning `hit`, `block` or `parry`, `counter_target() -> Node`, `reset() -> void` and `Health.try_recovery_counter(target: Node) -> bool`.

- **1. Test N and C** in `_guard_contact()` and `_recovery_counter()`. Assert `parries == 1 and counter_target == actual_attacker` at 150 ms and `blocks == 1` at 151 ms. Check 900 ms exhaustion, two blocks, a third hit, 450 ms lockout plus key-up, 600 ms counter expiry, a bullet, flank, double attacker, menu and unheld key. Assert `early_counter == false and last_200ms_hits == 1 and fatal_counter_hits == 0`.
- **2. Run N and C.** Verify a timed H cannot currently redirect a kick.
- **3. Implement** H press/release and poll for lost focus. Resolve the actual melee sweep in `Henchman._swing` by passing `self` to `Training.hurt`, after dodge and health immunity checks. Require forward dot at least 0.5. A valid parry consumes the window and stops that strike, opens the attacker for 600 ms and lets the next R choose a counter even without a streak. Guard blocks two frontal blows at most. Show the guard and impending break using existing stance, reaction and HUD cues. Require release after exhaustion. A new press cannot repeatedly parry the same swing. While getting up, accept R only in the final 200 ms against an approaching, visible melee opponent in reach. Transfer ownership out of `Health.busy()` once and use the existing get-up into a low strike. Reset all state on interruption or departure.
- **4. Run All.** Verify holding H indefinitely is punishable, bullets retain wound rules and a parry never spends R for the player.
- **5. Commit** `Add finite guard, contact-timed parry and recovery counters`.

### Task 7. Make leaving the roof deliberate

#### 7a. Remove updrafts from the Combat Training roof

**Files** — Create `game/combat/training_roof.gd`. Modify `game/thread_zip.gd`, `game/air_flow.gd` and `game/web_wings.gd`. Verify `game/air_effects.gd` and `game/traversal.gd`. Test C in `tools/combat_test.gd`.

**Interfaces** — Add static `TrainingRoof.owns_vent(top: Vector3) -> bool` and `TrainingRoof.over_deck(position: Vector3) -> bool`. Add `AirFlow.clear_draft() -> void` and `WebWings.clear_thermal() -> void`.

- **1. Test C** in `_training_roof_vents()`. Use one deck outlet and one neighboring outlet within 11 m of the lip. Walk across the deck vent, jump through it and enter over the lip with an active draft and wings. Assert `ground_launches == 0 and boost_cues == 0 and draft_time == 0 and lift == 0 and thermal == 0`. Compare velocity after `apply_draft()` with the same input on a vent-free deck. Check that the deck outlet never appears in `nearby` and the neighboring outlet still launches and lifts players on its own roof. Repeat before combat activates, during a combo, after crew clear and on rematch.
- **2. Run C** and confirm the current grounded and airborne paths both add velocity in the deck fixture.
- **3. Define the roof** from measured collision around `Training.SITE` at `(-3174, 56.82, -3344)`. Record the deck outline through the lip and equipment heights in the shared helper. Cover the full 34 m airborne influence above the outlets. Make both checks available before crew activation or navigation scanning. Keep the 54 m and 80 m encounter radii independent.
- **4. Filter vent sources** when indexing skyline vents in `build_skyline()` and when populating `AirFlow.nearby` from either source. Confirm the wind columns drawn by `air_effects.gd` omit deck vents even when viewed from another roof. Keep physical rooftop equipment and neighboring sources intact.
- **5. Prevent spillover** in grounded `updraft()` and airborne `air_step()` on every tick over the deck, including short crossings within the cached outlet list. Use `clear_draft()` to clear the active outlet, draft timer, forced speed and rise and lift before wing trim or `apply_draft()` can add force. Call `clear_thermal()` to restore the inactive thermal age of 2 s and zero thermal weight and draft pitch. Preserve velocity, wing control, non-vent effects and ordinary movement. Keep the rest of the air simulation running.
- **6. Run All** and replay both roofs. Check for zero forced takeoffs, continued lift, wind columns, Updraft captions or draft camera tilt on the training roof. Verify a normal jump, Arm Dash and web-assisted kick, then confirm normal vent behavior on the other roof.
- **7. Commit** `Exclude Combat Training roof vents and stop residual draft lift on entry`.

#### 7b. Soften the first swings and jumps in combat

**Files** — Modify `game/combat/{opening,training}.gd`, `game/traversal.gd` and `game/charge_jump.gd`. Test C.

**Interfaces** — Keep `Opening.update_alert(dt: float, alert: bool, nearest: float, grounded: bool, speed: float) -> void`, `attach(pole: bool) -> void`, `line_scale() -> float` and `detach() -> void`. Add `Opening.edge_factor(supported_m: float, outward: bool) -> float` and `Traversal.combat_support(course: Vector3) -> float` in metres. Reuse current floor queries and charge solver.

- **1. Test C** in `_opening()` and `_roof_departure()`. Assert `scales == [0.20,0.40,1.0]`, `still_assisted_after_8s`, `absf(tap_lift-7.2) < 0.01`, `absf(charged_lift-19.8) < 0.01`, `first_landed_on_roof and second_can_escape`. Cover missed casts, poles, pre-existing lines, fast flyover, incoming 8 m/s, loss of focus and crew clear. Check world Y and release impulse as well as a returned multiplier.
- **2. Run C.** Confirm the eight-second expiration, old 38%/50% propulsion and old lift fail.
- **3. Implement** the new ratios at catch, pump and release via the same latched scale. Keep the 15 m alert logic. End assistance on two assisted releases, clear or actual separation beyond 22 m. Suspend through menus. While on the first assisted catch, probe actual roof support in the intended horizontal course at 1, 2 and 4 m from the projected near-term landing point. Use the last grounded roof height and a floor normal above 0.7. Ease outward added drive toward zero over the final four supported metres. If the predicted landing still clears the lip, shorten the first arc and guide the release tangent along the supported edge. Never cancel a fast incoming traversal pass, pull a player back across an edge or scale floor safety support. On a second intentional outward catch restore full outward release if the player holds away past the lip for 200 ms. Otherwise keep the second reduced scale. Clear on a deliberate alternate exit.
- **4. Run All** plus the Task 13 matched swing replay. Sample the center and 2 m inside each real edge with 0.45 s holds, standing and jogging. Check a deliberate second exit and a normal third swing. Record unsafe exceptions and retune before accepting.
- **5. Commit** `Ease first combat swing near actual roof edges and preserve escape`.

### Task 8. Let Space follow a launch and extend an aerial exchange

**Files** — Modify `game/combat/{air_combat,training,melee_web,links,target}.gd` and `game/traversal.gd`. Test C and N.

**Interfaces** — Consume Tasks 2, 3, 5 and 7. Produce `Training.try_follow_launch() -> bool`, `Traversal.combat_follow(point: Vector3) -> bool`, `Traversal.combat_air_hit() -> void`, `AirCombat.redirect(heading: Vector3, slam: bool) -> Vector3`. Retain `Traversal.combat_rebound(launch: Vector3) -> void`.

- **1. Test C and N** in `_air_exchange()`. Assert `uppercut_player_lift == 0 and target_launch_y > 0`, `follow_at_550 and not follow_at_551`, `dash_starts == 1` on the next airborne Space and `gravity_normal_at_180` after the final hit. Check a ceiling, interrupted catch, airborne miss, moving target, wall, two-target redirect, down strike and single genuine floor bounce. Assert `fast_hit > standing_hit` at identical zone and learning.
- **2. Run C and N.** Confirm no voluntary launch-follow window or sustained aerial contact assistance exists.
- **3. Implement** a 550 ms opportunity on a successful launch. Consume a fresh grounded jump only if the target remains visible, ascending or within reach, the capsule fits and no competing traversal owns Space. Use a bounded jump toward the predicted target, then leave Space to Arm Dash. Preserve momentum and the contact-limited damage multiplier. Reduce gravity to 45% for 180 ms after an airborne damaging beat. Renew without stacking, clear on miss, landing, dash, departure and interruption. Preserve late rebound after landing during windup.
- **4. Link** an airborne catch into a forward redirect or A/D lateral throw and S downward web drag. Use the current catch, throw, slam and reaction clips with separate reach, grip, turn and release phases. Catch only a descending target in the physical hand window. Keep a visible grip while both bodies move, sweep both capsules and let geometry release a broken grip. Use existing throw impulse or a downward 10 m/s drive. One floor contact can return the victim upward at 4 m/s once per slam. Do not award damage for release alone. Allow launch → voluntary Space → catch → throw without requiring a new button or a new pair of clips.
- **5. Run All** at 60 Hz and the existing 30/60/120 Hz swept cases. Verify a miss falls naturally, a launch without Space leaves the hero grounded and the original Arm Dash still hits once per crossed target.
- **6. Commit** `Link voluntary launch pursuit, aerial catches and physical redirects`.

### Task 9. Increase mechanical arm participation without stealing Full

**Files** — Modify `game/combat/{arm_strikes,training,links}.gd`. Test C and A.

**Interfaces** — Consume Tasks 1–3. Keep `ArmStrikes.eligible(group: String, level: int, gap: float, loaded: bool, grounded: bool) -> bool`. Add `reserve() -> String` and `commit_pattern(bank: Rotation) -> void` to separate choosing a possible step from actually deploying it.

- **1. Test C and A** in `_arm_heavies()` and `_arm_routes()`. Assert `accepted_slots == [2,5,7,10,12]` per uninterrupted 12 eligible inputs, `patterns_in_120 == 50`, `full_steps >= 2`, `stray_hits == 0` and `tip_error < 0.03` for each kit. Test interruption before a reserved step, suit swap, delayed loading, frozen jump and manual T.
- **2. Run C and A.** Confirm the previous every-third cadence yields 40 of 120.
- **3. Implement** the five slots with alternating cross and smash. Count one accepted, loaded, neutral, grounded Heavy or Full within 1.75 m. Keep a due slot when blocked or interrupted before deployment. On Full place it on a compatible linked step, recheck eligibility at start and continue with an ordinary valid link if unavailable. Reuse `ArmHarness.sample_strike`, Raise and Control across all kits. A kit tip alone can land the equipped blow. Respect occupied hands and the independent manual web. Update the old fixed cadence tests without discarding their contact checks.
- **4. Run All.** Verify a relative 25% increase under like-for-like eligibility and report the actual share across an unscripted fight separately.
- **5. Commit** `Increase equipped arm opportunities within Heavy and Full attacks`.

### Task 10. Make physical surroundings and the crew matter

**Files** — Create `game/combat/environment.gd`. Modify `game/combat/{training,melee_web,henchman,squad,target}.gd` and `game/traversal.gd`. Test C and N.

**Interfaces** — Consume Tasks 5–8. Use script alias `CombatEnvironment`. Produce `candidates(arena: Node, target: Node) -> Array`, `wall_at(feet: Vector3, direction: Vector3) -> Dictionary`, `pair_contact(a: Node, b: Node, action_id: int) -> bool`, `Henchman.disarm() -> void`. Use `Squad.sight(from: Vector3, to: Vector3) -> bool` for visibility and actual shape sweeps for displacement.

- **1. Test C and N** in `_environment_actions()` and `_crew_roles()`. Assert `kinds_seen.size() == 10` against the ten spec names across forced eligible fixtures, `missing_anchor_pulls == 0`, `covered_impulses == 0`, `collision_events == 1`, `post_disarm_shots == 0 and stock_attacks == 0`. Repeat each with its support removed, cover inserted or opponent out of range. Assert `initial_crew == 2 and three_roles.size() == 3`.
- **2. Run C and N.** Confirm a disarmed shooter can currently resume shooting and environmental cases lack physical checks.
- **3. Implement surfaces** using a short side dodge sweep toward a wall within 1.25 m with absolute normal Y below 0.3. Plant only on contact and rebound toward a clear target, otherwise finish the normal evade. Use a real overhead point within 12 m or the current anchor for a pendulum, preserving tangential speed. Never count a melee strand as a traversal catch. Require an unobstructed shoulder path for an orbit, actual backing-wall collision for the existing two-second restraint and two clear wrists for a twin drive. Check continuing visibility at every transfer.
- **4. Implement opponent interactions.** Give a three-person crew a brawler, heavy enforcer and rifleman in spawn order. Keep key 2 weight swaps, four-person support, one melee reservation and one firing reservation. Add a per-encounter armed flag, gate rifle and stock choices, cancel lock and trigger ownership, detach the rifle visibly on a successful wrist catch and allow unarmed pursuit. Shots already fired continue. Track the swept body pair once per throw or double pull. Only an actual collision staggers the second opponent. No additional remote health debit. Stop forced travel at cover. Reset flags on rematch.
- **5. Run All.** Check each option against moving opponents and an obstructed control. Confirm guard, melee learning and projectiles still behave on both difficulties.
- **6. Commit** `Connect wall, pendulum, disarm and collision actions to real surfaces and opponents`.

### Task 11. Catch ring-outs at the roof lip

**Files** — Create `game/combat/rescue.gd`. Modify `game/combat/{training,henchman,squad}.gd`. Test N.

**Interfaces** — Consume Tasks 5 and 10. Produce `Rescue.track(who: Node, feet: Vector3) -> void`, `catch_fall(who: Node) -> bool`, `step(dt: float) -> void`, `clear() -> void` and `owns(who: Node) -> bool`. One rescue instance per arena with entries keyed by enemy instance.

- **1. Test N** in `_edge_rescue()`. Push two opponents off different edges, one lethal and one live. Assert `defeats == 2 and active_targets == 0 and hanging == 2`, `visible_at_4_99 and removed_at_5` from arrest. Assert `remaining_strands == 0 and duplicate_updates == 0` after reset, leave, death and rematch. Test a safe landing on the roof, an invalid anchor and a busy player.
- **2. Run N.** Confirm the current `Henchman._gone()` hides a fighter four metres below home.
- **3. Implement** last supported foot and actual lip tracking for displaced enemies, including already beaten bodies in flight. On an outward crossing and 0.75 m drop, start the visible safety cast before the old loss threshold. Use a free wrist cast and existing fall pose, attach to the last verified lip, tension to arrest the drop, hang below the lip, swing with damped residual momentum, then retract and remove after five combat seconds. A busy player uses a trailing rescue line without overriding their pose or manual controls. Without verifiable support fall back to safe existing removal. Detach enemy ownership once. Exclude hanging entries from normal AI, collision, targeting, `beaten` stepping and trigger reservations. Preserve crew clear, healing and the seven-second rematch. Free all rescue visuals on cleanup.
- **4. Run All** and verify actual off-edge footage from two roof sides, including simultaneous falls and leaving before the timeout.
- **5. Commit** `Animate rooftop safety catches and clean up suspended opponents`.

### Task 12. Separate earned contextual finishers from swinging and Barrage

**Files** — Create `game/combat/finish.gd`. Modify `game/combat/{training,display,henchman}.gd` and `game/traversal.gd`. Test C and N.

**Interfaces** — Consume Tasks 3, 6, 8 and 10. Produce `Finish.reward(who: Node, timed: bool, varied: bool, parried: bool, speed: float, pressure: int) -> void`, `offer(who: Node) -> String`, `commit(who: Node, kind: String) -> bool`, `clear() -> void` and `Traversal.consume_finisher_q() -> void`.

- **1. Test C and N** in `_earned_finish()`. Assert `repeated_r_offer == ""` after eleven identical untimed inputs, `focus_only == "" and break_only == ""`, `q_alone_swings and mouse_still_swings`, `valid_chord_swings == 0 and debits == 1`, `lost_target_debit == 0`, `camera_restored and barrage_unchanged`. Include both key release orders, pause and an enemy attack during windup.
- **2. Run C and N** and confirm Q currently feeds both held swing and cast-down even if a key event is consumed.
- **3. Implement proposed earning rules.** Cap Focus at 100. Award 20 per parry, 10 per precise link, 5 for a changed manual direction or tier after a clean hit, 5 for a clean approach at 8 m/s or faster. One reward per manual action, none for repeated automatic steps. Reduce per-opponent structure from 60, or 90 for an enforcer, by 5/10/20/20 per clean Light/Medium/Heavy/Full and 25 per parry. One break lasts 2.5 s, then restore structure. Show a finish prompt with 50 Focus, broken structure, clear sight and a reachable target within 2.5 m. Keep live momentum as the speed measure. Reset encounter state on crew clear.
- **4. Implement H then fresh Q** only during the prompt. Claim keyboard Q until key-up in both `swing_held()` and `commands.cast_down` without swallowing left mouse, touch or an existing swing. Recheck on impact, spend 50 only on success. In order prefer wall restraint, airborne smash, disarm, two-body collision, rear reversal, enforcer guard break or grounded takedown according to actual position. Use existing linked contact and reaction windows. A valid normal takedown clears the opponent, an enforcer needs a confirmed break followed by a second physical blow. Give 180 ms of local impact emphasis at 70% pose playback with a 0.15 m camera push blended back over 220 ms. Keep camera control and restore on every interruption. No global time scaling, changes to U or automatic trigger.
- **5. Run All** and verify Q alone still swings from all traversal contexts and a held H cannot loop finishers.
- **6. Commit** `Gate contextual finishers behind defense and broken structure`.

### Task 13. Play the encounter and publish evidence in the branch

**Files** — Test `tools/{combat,henchman,arm_strike}_test.gd`. Modify `COMBAT-MASTERY.md`, `FIGHTING-SYSTEM.md`, `tasks/rooftop-animations.md`. No shipped instrumentation.

**Interfaces** — Consume Tasks 1–12. Report events by player input, attack start, source, cut, mirror, owner, wrist launch, attachment, contact, branch, cancel reason, opponent, stamina and position. Observe production state using test fixtures or a temporary local capture pack.

- **1. Test C** in `_mixed_rooftop()` with a fixed seed and both routes below. Assert `automatic_starts * 5 >= melee_starts * 3` independently for each, `standalone_overlap == 0`, `route_count >= 4`, `duplicate_debits == 0`, `post_cancel_hits == 0` and `leaked_lines == 0`. Verify the new tests detect a fixture with automation suppressed and a deliberate duplicate source assignment.
- **2. Run All**, then stop serving, run `python3 tools/build.py && python3 tools/check.py`, restart `node tools/serve.mjs` and replay the baseline fall route at native resolution. Expect the original pack, index, file and kit checks, clean boot, locker and Enter handoff. Run `python3 tools/smoke.py http://127.0.0.1:8898 fall` in the configured Chrome environment. Report boot bytes, world and display dimensions, startup and frame gaps separately from sustained performance.
- **3. Replay two measured routes** on the same roof for at least 100 actual melee starts each, counting all attempts and cancellations. Route A repeats ten R requests with holds of 60, 180, 350, 60, 60, 500, 180, 350, 60 and 550 ms. Alternate neutral, W, D, S, A and distance bands of 1.3, 3 and 9 m. Route B repeats the same string, inserting one T–R, one R–R–T, one Space follow and a directional evade per ten requests with three active opponents. Reset defeated crews, retain history, run both difficulties. Count by the spec denominator. Report the raw fractions and attachment failures. Test all ten web tricks individually where geometry permits and rerun without the required anchor. Do not award a pass for an effect-only strand.
- **4. Validate positioning** with the two-roof vent checks and first-swing checks in Task 7 at 60 and 120 physics ticks/s, quick and charged jumps, carried momentum, pendulum kick, clear and blocked 12 m entries, late airborne contact, two ring-outs, death, reset, menu and re-entry. Review four real-time chains including a target change and interrupted Full. Check all six kits. Verify that controllers release ownership after each case.
- **5. Update the three guides** with actual inputs, timing, reachable moves, exceptions, counted sources versus mirrors, automatic web share, coordinated opponents and measured limits. Include a short playable route and record anything still unproven. Repeat All and `git diff --check 64abee0`. A missed threshold returns to the owning task. Keep the old reel identified as the previous implementation.
- **6. Commit** `Document and verify the redesigned rooftop encounter`. Request an independent final review of the branch against `64abee0`. Keep it local.
