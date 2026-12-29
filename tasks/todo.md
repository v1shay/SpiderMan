# Henry, hitboxes, R melee and T webs

**Current review** — [Rooftop combat extension, tasks 9–29](#rooftop-combat-extension). The earlier checklist follows unchanged.

Test command: `godot --headless --path game --script "$PWD/tools/combat_test.gd"`

## Phase 1: Body and hitbox

### Task 1: Henry replaces the orange dummy (M)
- [x] He stands about 1.8 m tall, faces the player and has correct left and right
- [x] Stance, run, fall and stand-up use his own takes where they exist
- [x] Verify: every baked clip rendered on his mesh
- Depends on: none. Files: `henry.scn`, `target.gd`, `SOURCES.txt`

### Task 2: Shared bone hitbox (S)
- [x] Eleven capsules follow the pose, including while he is lying down
- [x] Head, body, arm and leg hits are told apart, and near misses miss
- [x] Verify: headless tests, plus the measured cost of one query
- Depends on: 1. Files: `hitbox.gd`, `combat_test.gd`

### Checkpoint: Tests pass and Henry renders correctly

## Phase 2: Fighting

### Task 3: R lands through the hitbox (M)
- [x] No strike does damage without touching a capsule
- [x] The hit part changes damage and reaction
- [x] Verify: every move connects at its authored reach in the headless test
- Depends on: 2. Files: `training.gd`, `target.gd`, `moves.gd`

### Task 4: R picks by position and cycles (S)
- [x] Close, mid, far, side, behind, above, below, airborne, down and pulled differ
- [x] The same move never plays twice in a row where a pool has a choice
- [x] Verify: headless pool test and captures in the game
- Depends on: 3. Files: `moves.gd`, `training.gd`

### Checkpoint: Combos land in the real game

## Phase 3: Webs

### Task 5: Tap T fires one shot (S)
- [x] The shot travels, hits a capsule and sticks to that part
- [x] Henry reacts and is visibly webbed
- Depends on: 2. Files: `training.gd`, `target.gd`

### Task 6: Hold T keeps a line (M)
- [x] The line stays attached while held
- [x] Pressing again pulls Henry if light, or the player if heavy
- [x] Verify: distances measured for both weights
- Depends on: 5. Files: `training.gd`, `target.gd`, `display.gd`

### Checkpoint: Both weights work in the real game

## Phase 4: Ship

### Task 7: Keep it light (S)
- [ ] Raw GLBs move out of the boot pack and stay in the repo
- [ ] Record pack size, query cost and frame times before and after
- Depends on: 1-6. Files: `combat-clips/`

### Task 8: Put it on the local server (S)
- [ ] Merge into `feature/nyc-combat-training`, rebuild and check the live page
- Depends on: 7

## Measured (Chrome, M1 Max, 1280x800)
- Easy: 123 of 123 strikes landed with Henry in range. Hard: 90 of 90 within about 2 m.
- Out of range: no strike dealt damage.
- One hitbox query: about 6 us near, 0.4 us far. No physics nodes per enemy.
- Median frame: 9.8 ms idle, 9.4 ms fighting.
- Not yet tested: a real player's timing, phones, more than two enemies.

## Waiting on you
- [ ] Web-hit animation for T
- [ ] More melee takes for R
- [ ] Ultimate for U

---

## Rooftop combat extension

**Approved for implementation.** [Design decisions and candidate list](plan.md#rooftop-combat-extension) apply to tasks 9–29 on `feature/rooftop-combat-redesign`. Tasks 1–8 and the older pending choices remain intact. The old branch merge is outside this work.

The [current verification report](../docs/rooftop-verification.md) distinguishes the browser startup, live packed rooftop replays, rendered samples and isolated fixtures. Checked items can use automated evidence. Unchecked items retain the original requests for extended play, additional visual review or user feedback.

### How to verify each task

Use the repository root and a Godot 4.7 editor binary in `GODOT`. For each listed suite replace `NAME` with the suite name. Use a failing case first, then rerun it with the fix. New fixtures are introduced by tasks 9, 10 and 25. Keep instrumentation in tools. Check timing and geometry at 60 and 120 physics ticks per second using a test fixture that sets the physics rate as well as the render step.

- **Build** — Stop the local game server during replacement of `dist`. Run `python3 tools/build.py && python3 tools/check.py`. Build before the equipped arm suite, which reads exported kit files.
- **Focused test** — `"$GODOT" --headless --fixed-fps 60 --path game --script "$PWD/tools/NAME_test.gd"`. Require zero failures and no script errors. Run the affected fixtures again at 120 Hz.
- **All suites** — `combat`, `henchman`, `arm_strike`, `rooftop`, `melee_web`, `roof_vent`, plus `combat_timing`, `paired_reaction` `throwable` and `special_moves`.
- **Play** — Run `node tools/serve.mjs`, open the [fall route](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall), press Enter at the locker and follow Combat Training. Keep native display size, population and effects. Use the [baseline routes](../docs/rooftop-verification.md#web-use-against-a-moving-crew) for comparable measurements.

### Task 9 — Measure where performances end

Establish the reference for pace and visible motion before changing playback.

**Acceptance criteria**

- [x] Report source, saved and fitted spans for all 84 ordinary moves, two arm patterns, eight dodges, seven enemy strikes and all special actions and responses. Flag unavailable source data.
- [x] Record contact, release, exit and interruption reason for standalone, buffered and automatic playback. Detect a deliberately shortened final beat.

**Verification**

- [x] Build and check both packs. Run `combat_timing`.
- [ ] Compare Reel catch, Cross jab, Arm smash and one long Full route frame by frame against their sources.

**Dependencies** — None

**Files likely touched** — `tools/combat_timing_test.gd`, `tasks/rooftop-animations.md`

**Estimated scope** — Small

### Task 10 — Map the two sides of every attack

Build the attack and response inventory and a shared contact record for both recipient paths.

**Acceptance criteria**

- [x] Account for all 146 Studio victim entries and every playable attacker, action and beat in both directions, with distinct verified, rejected, unavailable, unresolved and unpaired outcomes.
- [x] Define attack instance, source, beat, actor roles, actual target, zone, state, side, contact and outcome. Reject duplicate keys, missing markers and family-only guesses.

**Verification**

- [x] Build and check both packs. Run `paired_reaction`.
- [x] Inspect N1934 with N1923 and an incoming enemy strike. Confirm the pairing report exposes timing mismatches and unmapped roles.

**Dependencies** — None

**Files likely touched** — `tasks/rooftop-animations.md`, `tools/combat/reaction_pairs.json`, `game/combat/reactions.gd`, `tools/paired_reaction_test.gd`

**Estimated scope** — Medium

### Task 11 — Prove a synchronized asset path

Validate a representative constrained pair and each recipient skeleton before expanding the bank.

**Acceptance criteria**

- [x] Check Studio metadata, project source rights, digest, bind pose, orientation and duration for each accepted clip. Retain validated markers and both recovery tails.
- [x] Demonstrate at least one fitted response for each receiving rig and a genuine two-person hold. Reject mismatched timing or unreachable alignment. Record specific source gaps.

**Verification**

- [x] Build and check both packs. Run `paired_reaction`.
- [ ] Scrub both actors from first contact through release from the side and behind. Measure alignment on light and heavy rigs.

**Dependencies** — 9, 10

**Files likely touched** — `tools/combat/bake_pairs.gd`, `tools/combat/reaction_pairs.json`, `game/combat/paired_takes.res`, `game/combat/SOURCES.txt`, `tools/paired_reaction_test.gd`

**Estimated scope** — Medium

### Checkpoint after tasks 9–11 — Source coverage

- [x] Build and run all available suites. Reproduce the relevant route on the current export.
- [x] Check that both actor rigs can play a real response and every candidate has an audit entry.
- [ ] Review the evidence with the player before proceeding.

### Task 12 — Restore complete action spans

Correct the cuts identified in the baseline before tuning speed. Work in small bank-specific batches.

**Acceptance criteria**

- [x] Restore missing anticipation, all contact beats, follow-through, landing and recovery in the selected performances. Validate source-relative and baked offsets.
- [x] Check every flagged bank. Repeat the same test and correction for older banks with their own baker and resource in separate small batches. Document intentional independent segments.

**Verification**

- [x] Build and check both packs. Run `combat_timing`, `combat`.
- [ ] Compare the four most shortened attacks with their complete motions, including a throw or reel and an aerial landing.

**Dependencies** — 9, 11

**Files likely touched** — `tools/combat/extra_takes.json`, `tools/combat/bake_extra.gd`, `game/combat/strikes_extra.res`, `game/combat/moves.gd`, `tools/combat_timing_test.gd`

**Estimated scope** — Medium

### Task 13 — Slow both sides of combat slightly

Apply one shared combat playback factor to both actors, including reactions and auxiliary actions.

**Acceptance criteria**

- [x] Start at 0.90× current playback across attacks, dodges, stances, web gestures, arms, enemy strikes, reactions, recoveries and finishers.
- [x] Keep all contacts and releases within one physics tick of their poses. Retain real-time input thresholds, movement ranges, launch pursuit, six Barrage pulses, cooldowns and the 60% web floor.
- [x] Check both weights and difficulties. No double scaling, leaked player speed or change to city traversal.

**Verification**

- [x] Build and check both packs. Run `combat_timing`, `rooftop`, `henchman`, `arm_strike`.
- [ ] Compare a fast tap, an enemy windup, an air chase, a double-arm attack and a web reel at both rates.

**Dependencies** — 12

**Files likely touched** — `game/combat/rhythm.gd`, `game/combat/training.gd`, `game/combat/target.gd`, `game/combat/henchman.gd`, `game/combat/player_health.gd`

**Estimated scope** — Medium

### Task 14 — Let linked moves finish

Keep new intent responsive while preventing combo transitions from erasing the previous action.

**Acceptance criteria**

- [x] Idle input reaches the authored end. R, T and automatic links respect the final beat and reviewed exit marker, including long multi-contact moves.
- [x] An accepted press survives until the legal transition once. Keep charge, precision and target changes intact. An explicit cancel or new injury ends the old action with no deferred damage.

**Verification**

- [x] Build and check both packs. Run `rooftop`, `combat`, `melee_web`.
- [ ] Play Full, R–R–T and a directional air chain. Interrupt each before and after the final contact and watch the reset.

**Dependencies** — 13

**Files likely touched** — `game/combat/links.gd`, `game/combat/sequence.gd`, `game/combat/training.gd`, `game/combat/catalog.gd`, `tools/rooftop_test.gd`

**Estimated scope** — Medium

### Checkpoint after tasks 12–14 — Pacing

- [x] Build and run all available suites. Reproduce the relevant route on the current export.
- [ ] Watch a close strike, a Full route and a launch at normal speed. Verify that the player can still steer and cancel.
- [ ] Review the evidence with the player before proceeding.

### Task 15 — Play Henry’s matching response

Route player attacks into the partner selected for the actual recipient and beat.

**Acceptance criteria**

- [x] On every confirmed mapped player hit, including arm tips and web-assisted melee, start the exact response. Suppress generic flinch, startup skip and repeated-hit bypass for those contacts.
- [x] Exercise mirrored, heavy, bound, lethal, airborne, repeated and intercepted hits. Preserve damage and impulse, and start a continuous response only once.

**Verification**

- [x] Build and check both packs. Run `paired_reaction`, `combat`, `arm_strike`.
- [ ] Watch the same move land on both weights, then watch a bystander intercept it. Confirm the correct actor responds.

**Dependencies** — 10, 11, 14

**Files likely touched** — `game/combat/training.gd`, `game/combat/target.gd`, `game/combat/henchman.gd`, `game/combat/reactions.gd`, `tools/paired_reaction_test.gd`

**Estimated scope** — Medium

### Task 16 — Play the player’s matching response

Capture enemy attack identity before the enemy resets the strike and route it through player injury.

**Acceptance criteria**

- [x] Exercise all seven enemy melee attacks and gunfire. Every accepted mapped strike plays its own player response. Preserve wound, fall, recovery, death and damage immunity rules.
- [x] Missed, evaded and rejected hits produce no hurt animation. Unpaired hits retain a suitable fallback. Confirm mirrored and offset approaches.

**Verification**

- [x] Build and check both packs. Run `paired_reaction`, `henchman`, `rooftop`.
- [ ] Take a jab, kick and rifle strike in sequence, then repeat while evading. Verify actor roles and reaction onset.

**Dependencies** — 10, 11, 14

**Files likely touched** — `game/combat/henchman.gd`, `game/combat/squad.gd`, `game/combat/training.gd`, `game/combat/player_health.gd`, `tools/paired_reaction_test.gd`

**Estimated scope** — Medium

### Task 17 — Keep paired holds synchronized under pressure

Give a constrained pair one shared timeline from confirmed grab through release and settle.

**Acceptance criteria**

- [x] Synchronize grip, impact and release within a tick and verify separation through the hold. Check clearance against floors, walls, ceilings and edges before commitment.
- [x] A third fighter hitting either participant interrupts both tracks immediately, plays the new recipient reaction and releases the other safely. Cancel pending impulses, damage and unearned Focus costs.
- [x] No stale attachment, teleported actor, duplicate damage or forced upright recovery on death, reset, separation or rescue.

**Verification**

- [x] Build and check both packs. Run `paired_reaction`, `rooftop`.
- [ ] Interrupt an air throw and an earned finisher on either side, before and after impact. Check hit counts and final poses.

**Dependencies** — 15, 16

**Files likely touched** — `game/combat/reactions.gd`, `game/combat/air_combat.gd`, `game/combat/finish.gd`, `game/combat/training.gd`, `tools/paired_reaction_test.gd`

**Estimated scope** — Medium

### Checkpoint after tasks 15–17 — Reactions

- [x] Build and run all available suites. Reproduce the relevant route on the current export.
- [x] Demonstrate both attack directions and interrupt either side of a throw.
- [ ] Review the evidence with the player before proceeding.

### Task 18 — Fit evasive attacks

Validate the dodge counter sources before replacing any existing defensive behavior.

**Acceptance criteria**

- [x] Audition N1950 and N1993 and other compatible project sources as needed. Check the source rig, digest, body path, contact limb, reach, side and recovery.
- [x] Fit the counter transition from each of the eight evasions. Avoid playing a second dodge when the source already contains its own evasion. Keep ordinary dodges available.

**Verification**

- [x] Build and check both packs. Run `combat_timing`, `combat`.
- [x] Compare the entry and exit poses of a forward, retreating and side evade with the fitted attack, including mirrored variants.

**Dependencies** — 11, 14

**Files likely touched** — `tools/combat/bake_dodges.gd`, `game/combat/dodges.res`, `game/combat/moves.gd`, `game/combat/SOURCES.txt`, `tools/combat_test.gd`

**Estimated scope** — Medium

### Task 19 — Recognize an actual perfect dodge

Distinguish a narrowly avoided strike from an ordinary roll without requiring the hero to take damage.

**Acceptance criteria**

- [x] Use swept attack geometry, departure position, timing, facing and cover. Test 49/50/150/151 ms plus the 320 ms evade boundary. Keep all eight ordinary dodge choices and edge protection.
- [x] One committed melee attack and one dodge grant at most one defensive reward. Empty space, bullets, cover, a late roll and an already-resolved hit never grant a counter.

**Verification**

- [x] Build and check both packs. Run `rooftop`, `combat`, `henchman`.
- [ ] Dodge across and away from a kick, beside a wall and between two enemies. Check that the fading cue matches the outcome.

**Dependencies** — 14, 16, 18

**Files likely touched** — `game/combat/dodge.gd`, `game/combat/henchman.gd`, `game/combat/training.gd`, `game/combat/display.gd`, `tools/rooftop_test.gd`

**Estimated scope** — Medium

### Task 20 — Remove H and move earned finishers

Retire the guard controls while keeping finishers and traversal reachable.

**Acceptance criteria**

- [x] Retire H handling, held guard, exhaustion, lockout, polling and prompts. Migrate all former H tests, including the old parry combo credit. H has no combat effect.
- [x] Automatically finish the same eligible opponent after a confirmed attack. Check cancellation, lost targets, one attempt per opening and no unearned spend. Q and mouse still swing.

**Verification**

- [x] Build and check both packs. Run `rooftop`, `combat`.
- [x] Try both finisher weights and interruption before confirmation. Check that H is inert and that Q alone and left mouse still swing.

**Dependencies** — 17, 19

**Files likely touched** — `game/combat/guard.gd`, `game/combat/training.gd`, `game/combat/finish.gd`, `game/combat/display.gd`, `tools/rooftop_test.gd`

**Estimated scope** — Medium

### Checkpoint after tasks 18–20 — Controls

- [x] Build and run all available suites. Reproduce the relevant route on the current export.
- [x] Check ordinary evades, perfect timing, automatic finishers and normal swings with H removed.
- [ ] Review the evidence with the player before proceeding.

### Task 21 — Automatically answer a perfect dodge

Take the first safe counter transition on the original attacker, with no additional input.

**Acceptance criteria**

- [x] Automatically play the fitted dodge counter on the original reachable attacker. Recheck actual contact, never auto-aim at an unrelated target and do not require R. Preserve the get-up counter.
- [x] Recheck height, aim, distance and cover on the transition. A miss, lost target, movement cancel or injury cannot replay the counter. No double charge or self-triggering chain. Preserve the existing defensive link credit.

**Verification**

- [x] Build and check both packs. Run `rooftop`, `paired_reaction`, `combat`.
- [ ] Try all directions in and out of reach. Move a second opponent into the path and verify actual contact and reaction ownership.

**Dependencies** — 15, 18, 19, 20

**Files likely touched** — `game/combat/dodge.gd`, `game/combat/training.gd`, `game/combat/catalog.gd`, `game/combat/reactions.gd`, `tools/rooftop_test.gd`

**Estimated scope** — Medium

### Task 22 — Add one cinematic slowdown

Make exceptional moments readable while retaining full control and synchronized contacts.

**Acceptance criteria**

- [x] Trigger only on perfect dodges, qualifying big impacts and confirmed finishers. Combine hitstop, finisher camera emphasis and slowdown into one curve and cooldown. A combo cannot stack effects.
- [x] Check participants, other attackers, paired clips, active webs and projectiles against the same local timing. Wall-time input, aim and traversal remain responsive.
- [ ] Cleanly restore all clocks and camera state on interruption, pause, restart, death, exit and suit change. Repeated triggers during cooldown add no delay.

**Verification**

- [x] Build and check both packs. Run `combat_timing`, `paired_reaction`, `rooftop`, `henchman`.
- [ ] Dodge into a heavy counter with a second enemy attacking. Compare real-time holds and recorded contacts across cooldown boundaries.

**Dependencies** — 17, 21

**Files likely touched** — `game/combat/impact_time.gd`, `game/combat/training.gd`, `game/combat/finish.gd`, `game/combat/target.gd`, `tools/combat_timing_test.gd`

**Estimated scope** — Medium

### Task 23 — Validate distinct web performances

Prepare new web attacks and object handling motions from Motion Studio. Include any available partner.

**Acceptance criteria**

- [x] Record ID, rig, take, timing, source family, digest, partner status, compatible anchors and actual contact paths. Validate at least three distinct attack performances or record the specific missing source and continue auditioning.
- [x] Exclude re-cuts, reflections, already-shared families, transition-only actions and unsupported rig conversions from the count. Recheck existing clips and pack cost.
- [x] Verify a fitted pull, gather and throw gesture with a prop release marker. Keep those gestures outside the new attack count.

**Verification**

- [x] Build and check both packs. Run `combat_timing`, `combat`, `paired_reaction`.
- [x] Compare fitted wrist, foot and torso paths with the nearest installed actions in both directions. Review each release.

**Dependencies** — 10, 11, 14

**Files likely touched** — `tools/combat/extra_takes.json`, `tools/combat/bake_extra.gd`, `game/combat/strikes_extra.res`, `game/combat/SOURCES.txt`, `tasks/rooftop-animations.md`

**Estimated scope** — Medium

### Checkpoint after tasks 21–23 — Counters and cinematics

- [x] Build and run all available suites. Reproduce the relevant route on the current export.
- [ ] Watch a perfect dodge, automatic counter and the shared cooldown. Review the fitted web motions.
- [ ] Review the evidence with the player before proceeding.

### Task 24 — Make new web attacks reachable

Give plain R, airborne R and deliberate T-to-R play distinct authored interactions.

**Acceptance criteria**

- [x] Register the gather and throw gesture for the next task. At least one fresh close web attack works on the open deck from R alone. Add a swing or air option and a deliberate web branch. Every new action uses actual wrist, target, momentum and partner events.
- [x] Respect valid anchors, cover, release, free hands and miss recovery. Preserve cycle variety, T marks, prior techniques and at least 60% visible automatic-web starts on each established route.

**Verification**

- [x] Build and check both packs. Run `melee_web`, `combat`, `rooftop`, `paired_reaction`.
- [ ] Try the three new routes with and without a valid anchor. Record which action played, how long its silk was visible and what the target did.

**Dependencies** — 15, 22, 23

**Files likely touched** — `game/combat/moves.gd`, `game/combat/catalog.gd`, `game/combat/melee_web.gd`, `game/combat/links.gd`, `tools/melee_web_test.gd`

**Estimated scope** — Medium

### Task 25 — Pull and throw a rooftop rock

Implement the first complete highlighted-object interaction without consuming the enemy web input.

**Acceptance criteria**

- [x] Make a loose rock visibly available on a safe part of the roof. Resolve unobstructed aim and a free wrist. Preserve T taps, body tethers, T–T, T–R and combo inputs at the 220 ms boundary.
- [x] Holding T reels the highlighted rock. Releasing T captures the current aim and throws once. Test turning after attachment, releasing in transit, a broken line, a moving target and a wall.
- [x] Sweep the object against terrain and actors. Award one real hit with proper reaction and weight response, no damage on a miss and no duplicate or stranded object on cancellation.

**Verification**

- [x] Build and check both packs. Run `throwable`, `melee_web`, `paired_reaction`.
- [x] Pull a rock, turn toward a different enemy and release. Repeat toward empty space, into cover and over an edge.

**Dependencies** — 17, 22, 24

**Files likely touched** — `game/combat/throwables.gd`, `game/combat/training.gd`, `game/combat/display.gd`, `game/combat/training_roof.gd`, `tools/throwable_test.gd`

**Estimated scope** — Medium

### Task 26 — Disarm and throw a rifle

Transfer one exposed gun from its animated owner to the same T interaction.

**Acceptance criteria**

- [x] Distinguish rifle aim from body aim. A confirmed catch removes exactly one weapon from its live grip and cancels pending shots, reload and stock attacks. A failed pull leaves ownership intact.
- [x] Release throws toward current aim, including at a second enemy. Do not duplicate weapons on simultaneous disarms, queued shots, defeat, crew initialization or rematch. Preserve automatic wrist interrupts.

**Verification**

- [x] Build and check both packs. Run `throwable`, `henchman`, `melee_web`.
- [x] Pull during aim and reload, throw at another fighter and watch the disarmed enemy resume unarmed combat.

**Dependencies** — 25

**Files likely touched** — `game/combat/henchman.gd`, `game/combat/throwables.gd`, `game/combat/training.gd`, `game/combat/squad.gd`, `tools/throwable_test.gd`

**Estimated scope** — Medium

### Checkpoint after tasks 24–26 — Object combat

- [x] Build and run all available suites. Reproduce the relevant route on the current export.
- [ ] Complete an R web attack, pull a rock and disarm a gunner before throwing toward new aim.
- [ ] Review the evidence with the player before proceeding.

### Task 27 — Support other nearby movable objects

Extend the same interaction to eligible loose props while preserving city ownership and normal pickup.

**Acceptance criteria**

- [x] Support at least one movable prop class beyond rocks and rifles, such as a loose crate. Respect carry metadata and pin and release the real object. Reject fixed structures, batched scenery and an object already held through F.
- [x] Verify collision, transform and stream ownership after drop, obstructed travel, leaving the roof, tile retirement, reset and repeated entry. Keep a bounded number of active objects and strands.

**Verification**

- [x] Build and check both packs. Run `throwable`, `rooftop`, `roof_vent`.
- [x] Pick up an eligible prop with F, try T, set it down, then web it. Leave the encounter during a second pull and return.

**Dependencies** — 25, 26

**Files likely touched** — `game/combat/throwables.gd`, `game/street.gd`, `game/combat/training.gd`, `game/combat/display.gd`, `tools/throwable_test.gd`

**Estimated scope** — Medium

### Task 28 — Verify reactions outside ordinary melee

Audit the remaining damage paths after new interactions are playable.

**Acceptance criteria**

- [x] Pass the correct move identity and beat through Arm Dash, direct T, Barrage, environmental hits, props, counters and contextual finishes. Check existing reaction hooks before adding new ones.
- [x] Replay accepted, immune, terminal and interrupted variants. A continuous victim performance can span several events, while damage and paired cues must fire exactly as authored.

**Verification**

- [x] Build and check both packs. Run `paired_reaction`, `throwable`, `arm_strike`.
- [ ] Check two targets in one dash and two different victims of the same attack. Confirm each owns its own matching response.

**Dependencies** — 17, 21, 24, 25, 26, 27

**Files likely touched** — `game/combat/dash_contact.gd`, `game/combat/finish.gd`, `game/combat/training.gd`, `game/combat/throwables.gd`, `tools/paired_reaction_test.gd`

**Estimated scope** — Medium

### Task 29 — Verify the complete rooftop fight

Close remaining coverage gaps and publish the verified controls and measurements in the repository.

**Acceptance criteria**

- [x] Cover all damage entry points including special and new paths. Require nonempty verified mappings in both directions, every eligible paired response correct, no unreviewed candidates and an explicit list of genuinely unpaired moves.
- [ ] Repeat both mixed routes on Easy and Hard, validate at 60 and 120 physics Hz and compare camera, frame pacing, pack size, controls, crew, arm tips, air follow, edge rescues and updraft exclusion against baseline.
- [x] Document timings, proof and limitations. Keep test traces outside deployed code, preserve the original branch and obtain review before merging or publishing.

**Verification**

- [x] Build and check both packs. Run all suites.
- [ ] From the locker, play a three-enemy rooftop fight through an automatic counter, web sequence, prop throw, interrupted pair, successful finish, exit and rematch.

**Dependencies** — 9–28

**Files likely touched** — `tools/paired_reaction_test.gd`, `tools/rooftop_test.gd`, `COMBAT-MASTERY.md`, `FIGHTING-SYSTEM.md`, `docs/rooftop-verification.md`

**Estimated scope** — Medium

### Checkpoint after tasks 27–29 — Release review

- [x] Build and run all available suites. Reproduce the relevant route on the current export.
- [x] Review the full report, outstanding gaps and the working branch. Keep publication separate.
- [ ] Review the evidence with the player before proceeding.
