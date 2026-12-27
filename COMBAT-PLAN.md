# Citywide combat training

> This is the original design plan. See the [current fighting system](FIGHTING-SYSTEM.md) for live controls, timings, animations and enemy behavior.

Give players a fast, fluid fight they can practice on training dummies. Use the supplied Marvel Rivals examples as a reference for timing, web attacks and impact.

The first playable test is a swing into a marked rooftop, a web tag and one clean strike. The full development build adds directional chains, reactive targets, Easy and Hard assistance, and Web Barrage. Keep all changes on `feature/nyc-combat-training`.

## Playing the development build

Build and serve the checkout as described in [the field guide](AGENTS.md). Start with [the fall opening](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall), press Enter at the locker and follow the aqua **Combat Training** marker. The practice roof is about 90 metres away horizontally, well below the starting point. Turn slightly right during the fall. A short swing toward the marker and a wall run up the brick building reach the roof. The two orange mannequins stand in front of the windows. Training loads within 54 metres and clears beyond 80 metres.

| Control | What to try |
| --- | --- |
| R | Strike. Press in rhythm for jab → cross → power hook. A hit gives you 0.72 seconds to continue. |
| Fresh W, A, D or S + R | Face a dummy up close. Tap the direction within 150 ms before R for an uppercut, left hook, right hook or push kick respectively. |
| Held W + R | Aim high, centre or low while moving toward a dummy to select an uppercut, drive or sweep. |
| T | Mark a dummy for five seconds. The next melee contact spends the mark for 18 extra damage. |
| Hold H, then R | Reel in the movable dummy and punch as it arrives. Releasing H early stops the pull. |
| U | Spin for 1.75 seconds and fire six pulses within eight metres. Each pulse deals eight damage per exposed target. Webbing lasts two seconds after the spin. The cooldown is eight seconds from activation. |
| 1 / 2 / 3 | Toggle Easy or Hard aim assistance, toggle Light or Heavy resistance, or reset the drill and cooldown. |

Easy can turn toward the target and close up to 55 cm. Hard requires manual melee facing and spacing. Both use the strike bone's swept path and check the city for obstructions. The speed bonus scales with closing speed and reaches its 60% limit at 36 m/s. Heavy uses 28% of the light dummy's recoil velocity. The fixed dummy records hits without displacement.

The [take list](game/combat/moves.gd) records source frames, playback durations, striking limbs and contact frames. [Source credits](game/combat/SOURCES.txt) cover the Mixamo clips, mannequin, web texture and reused game assets. The spin, web strands and temporary web overlay are separate existing assets. No new character motion was authored.

Run the optional combat checks from the repository root with a Godot 4 editor executable. The ordinary web build still only needs Python and the asset archives.

```sh
godot --headless --path game --script "$PWD/tools/combat_test.gd"
```

These checks exercise the selection rules, contact geometry, damage cap, reaction rig, restraint timer and pull cancellation. They complement browser tests for the camera, actual input, collision and hand or foot placement. No test shortcuts are included in the web build.

## Original implementation phases

### 1. Verify the assets and record the baseline

Build the unchanged branch. Start with the fall opening, enter the city through the locker and record a repeatable swing route to a candidate rooftop. Check the roof surface, nearby anchors and the return path.

Audition a web cast, a moving strike and a dummy reaction first. Check the hardest gaps early, especially the grounded uppercut, spinning barrage and visible restraint. For external clips, prove that a compatible animation library can load in this export before expanding the set. This checkout lacks the original Godot import project.

**Pass when** the first strike and reaction play on their intended rigs with known contact times. Record any missing assets by move. Continue independent work, but leave an unsupported move incomplete until an existing asset fits.

### 2. Make one rooftop encounter playable

Use [city deployment](game/playtest.gd#L1781) to attach a training controller that owns the marker, temporary targets and cleanup. Load a stationary dummy near the verified site. Keep combat input local to training. Add T to tag it and R for one moving strike. Show damage, the mark and the combo count.

**Pass when** the player can swing in from the normal start, tag the dummy and consume the mark once on contact. A miss preserves the mark. A fast pass cannot skip a valid hit between physics ticks. Leave and return twice without duplicate targets or stray collisions.

### 3. Add repeatable directional combos

Read the input and approach before assistance takes effect. Use [traversal](game/traversal.gd#L642) for motion and [hero pose playback](game/hero_pose.gd#L704) for existing clips. Keep the current move, queued press and last confirmed contact in the combat controller. Leave the [existing traversal actions](game/streamlined.gd#L76) available.

**Pass when** the same setup produces the same move. Compare R → R → fresh W + R with held W aimed at chest, chin and legs. Repeat with a pause, a miss, left and right approaches, a dive and a swing release. Check both assistance modes without moving the chosen aim point or striking through walls.

### 4. Add the reactive dummy, pulls and momentum

Give each target its own mark, resistance and reaction state. Use the existing motion and collision system to move the reactive dummy. Add the held pull, intercept, launch, follow-up and recovery. Reset a fallen or stranded dummy safely at its starting spot.

**Pass when** a light target travels farther than a heavy one from the same hit, the stationary target stays planted and the speed bonus reaches its cap. Check a pull into a knee or punch, an uppercut into an aerial follow-up and a delayed overhead. Cancelling a pull or leaving training must release the target.

### 5. Add Web Barrage

Use the verified spin, web and restraint assets with the same target and damage rules. Test the ultimate against both dummy types together and repeat with an obstructed target.

**Pass when** each intended hit counts once per eligible target, the final hit starts a roughly two-second visible hold and movement resumes afterward. Leaving during the spin or hold clears all effects and restores normal controls.

### 6. Verify the complete development build

Run [the builder](tools/build.py) and [static checks](tools/check.py) before starting [the server](tools/serve.mjs). Use [the smoke test](tools/smoke.py) for startup. Separately run the full rooftop route in both modes, change suits across the motion families and repeat the route after leaving training. Check that normal swinging, diving, contextual webs, slingshots and camera controls still work.

**Pass when** the route and combat tests reproduce on the rebuilt game. Compare frame gaps, worst rolling frame times, input delay, scene counts and available GPU and power measurements with phase 1 at the same display and world resolution. Report any unavailable measurements or regressions. Keep diagnostics out of the deployed code. Leave production and both main branches untouched.

## In scope

- Choose the easiest moves that work together. The reference loop starts with a web mark and rewards a follow-up hit.
- Use dedicated combat keys for melee, web shots, a held web pull and an ultimate. Keep every existing binding available during combat.
- Include Web Barrage as the only ultimate in the first training build alongside core combat. It ends by visibly webbing nearby targets in place for about two seconds.
- Choose every strike and follow-up from the player's approach, aim, input timing and previous contact. Repeating the same setup and input should produce the same move. Never cycle through random animations.
- Let players branch a melee combo with WASD and R. Aim for two or three existing animation variants per common attack where suitable clips exist.
- Offer Easy and Hard combat modes. Easy provides more targeting help. Hard gives the player more control over aim and spacing.
- Use only existing assets. Start with the bundled Mixamo and Venom clips. Additional ready-made assets may come from Mixamo or other online libraries. Never author, generate or procedurally imitate missing motions.
- Provide stationary dummies that stay planted and display damage and combo counts for timing practice.
- Provide reactive dummies that stagger, take knockback, launch and recover according to the hit. Use existing reaction clips.
- Let the designer tune knockback resistance for each enemy type. The same strike should move a heavy opponent less than a light one.
- Use relative speed and impact direction to vary damage and knockback. Keep the effect moderate and the physics lightweight.
- Preserve existing traversal, controls, population, reflections and display resolution.

## Proposed first fight

Tag a dummy with a quick web cast, swing toward it and press melee. A confirmed hit consumes the mark once for bonus damage. A miss leaves the mark available. Repeat from the opposite side, from above and after pulling the reactive dummy toward the player. The approach should be clear from the strike itself.

On Easy, help the player turn toward a visible dummy and correct a small gap within the reach of the attack. On Hard, let the player aim and close the gap. Both modes should require actual contact, respect walls and leave swing momentum alone. Test the same approach just outside reach in both modes.

## Web Barrage

The player spins and fires webs in all directions, damaging nearby targets. When the barrage ends, affected targets stay visibly wrapped and immobilized for about two seconds. Start the hold after the last hit so the player has time to follow up. Release each target and clear the webbing when the hold expires or training resets.

For the first test, use both dummy types in the same cast. Check that the reactive dummy can move again after release. Repeat with one target behind a wall and one outside the radius. Neither should take damage or become wrapped. Count damage per target so overlapping strands cannot multiply a single hit.

**Asset check.** The [web rig](game/web_rig.gd#L12) provides a strand and a wrap texture for that strand. The [Venom mappings](game/venom_traversal.gd#L38) reference `SuperWireAttack` and `WireAttack`. The original archive search found no complete spinning barrage or full-body restraint. Review the full takes and source any missing motion or wrap from an existing library. Verify the wrist releases and coverage on the actual rig before accepting a clip.

## Directional combos

**Facing a target head-on within melee reach unlocks directional combos.** A fresh direction can select the opener or change the next strike in a chain. Check facing before the directional input steers the player, so a quick A or D press can still select a hook.

Press R twice in rhythm for two distinct punches. Each press requests one strike. Let an early second press queue until the first punch can flow into the next one. A long pause starts a new sequence.

| Proposed input at close range | Example result |
| --- | --- |
| R → R | Jab, then cross |
| R → R → W + R | Jab, cross, then a rising uppercut |
| A + R | Hook from the left |
| D + R | Hook from the right |
| S + R | Push kick to create space |

Use the target's height, the side the player approaches from, the point of aim and the last successful strike to select an existing take within the requested move. For example, an uppercut from a planted stance and one rising from below need different entries. Keep movement and camera controls active. The [arrow keys already control the camera](game/traversal.gd#L647), so W is the proposed up input.

**Fresh direction and R while facing the target** request a deliberate strike. A fresh W + R requests an uppercut. Keep any speed the player built before the press.

**Held direction and R** use the approach and the part of the target the player aims at. Running toward the target adds force through actual closing speed. Holding W against an obstacle adds no bonus.

**When running straight at a level target with W already held, press R to attack the aimed area.** Aim at the chest for a driving punch, under the chin for an uppercut or at the legs for a sweep. Read aim before assistance adjusts facing. Use actual contact to determine the reaction. A target moving out of reach can still cause a miss.

Test all three aim points at the same approach speed on both difficulties. Repeat the chest test with a fresh W + R and check that it requests an uppercut instead. Try A + R head-on and while passing the target sideways. The first should select the hook and the second should preserve the moving strike.

## Momentum and melee

The following motions are examples to audition. Each needs a suitable existing clip.

| Situation | Example motion |
| --- | --- |
| Standing close with no direction pressed | Short planted punch |
| Jumping down onto the target | Descending overhead strike |
| Attacking from below a target in reach | Rising uppercut |
| Crossing from the left | Kick that sweeps across to the right |
| Crossing from the right | Opposite-side kick that follows the approach |
| Pulling a target into reach | Braced intercept as the target arrives |
| Swinging into the target or releasing just before contact | Extended flying kick that carries through the hit |

Outside a head-on exchange, WASD continues to steer the player. Choose the moving attack using [movement and facing](game/traversal.gd#L102), [swing release history](game/traversal.gd#L1356), relative target position and the point the player aims at before assistance changes direction. The proposed order starts with a pull intercept when a pulled target arrives. Otherwise, a clear height difference takes priority over the swing. Rising into a higher target gives an uppercut. Descending onto a lower target gives an overhead. At similar heights, check swing, side approach and close-range stance in that order.

Keep the chosen clip through contact. On the next press, check the last confirmed hit and the target's current position. For example, after an uppercut, a quick press while the target is still in reach can chain into a rising follow-up. Waiting until the player is above the target and descending selects an overhead instead. A miss cannot unlock a follow-up that requires contact. Test each sequence twice with the same inputs and then vary just the timing.

Check both difficulties against the same target from each approach. A fast pass that misses must carry through without damage. A web pull needs its own target movement state so a target moving toward a stationary player can trigger the intercept. The stationary dummy stays anchored.

## Impact and knockback

At confirmed contact, measure how fast the player and target are moving toward each other along the line of impact. A head-on swing and an incoming web pull can both add force. A fast sideways pass adds little. A standing attack still deals its base damage.

**Cap the momentum damage bonus.** Faster direct hits earn extra damage up to a fixed limit. Tune the limit against a stationary dummy using the same attack at low, high and extreme speeds. Once the cap is reached, extra speed must add no further damage.

Consider a separate knockback limit so a fast strike leaves room for a follow-up. Apply the impulse once per target per hit and use existing collision handling and reaction clips. Avoid continuous full-body simulation.

Keep resistance on the target so changing one villain's response leaves other opponents and attack animations untouched. For the same swing kick, Rhino should move less than a member of the Hand. These are reference cases for future tuning.

For practice, consider giving the reactive dummy light and heavy settings. Repeat the same strike at the same speed and angle on flat ground. Confirm the heavy setting produces less displacement and the stationary dummy stays planted. Tune damage separately from displacement.

## How to select the animations

Review the full available take alongside the excerpt used in traversal. For example, the [Venom mapping](game/venom_traversal.gd#L38) uses only 17–74% of `SuperWireAttack` for Hurricane Kick. The [playback code](game/hero_pose.gd#L704) already fits selected ranges to the active skeleton. Check the full take for an attack start or recovery that traversal skips.

During implementation, audition each candidate on the intended rig. Record the source, windup, first contact, reach, recovery and transition back into movement. Check that the target reacts on contact and that a miss causes no damage. Compare Mixamo and Venom separately because the same gameplay action can play different clips.

If a move still lacks a suitable take, look for a ready-made clip online. Check its game and distribution rights, rig compatibility and import path before including it in the web build.

## Asset search

The search covered [main](https://github.com/v1shay/spiderCDN/tree/73119d98f7db2ae999eebedcee91a54891b77cf5) and [Citywide preview](https://github.com/v1shay/spiderCDN/tree/25c96c7b6552fe2f5b11133bf8a29fd285c6af56). It indexed all 31 preview archives and their 102,676 entries, searched the resources in 251 preview packs and 148 distinct main packs, and checked six arm kits and 1,057 street models. The street models were meshes and textures. Map tiles and films were indexed by name. This inventory preceded the in-game clip tests. See the playable build notes above for the final selections.

| Candidate | Evidence and limits |
| --- | --- |
| Quick web tag | `zip_cast_quick` and `zip_cast_twin` appear across all five current motion families. Check that the hand release lines up with the web. |
| Aerial strike | `hurricane_kick` and its mirrored version are already available. The [pose catalog](game/hero_pose.gd#L387) specifies 0.52 seconds. Check foot contact before choosing a damage window. |
| Alternative strikes | `chapa_giratoria`, `scissor_kick` and `breakdance_swipe` are existing aerial tricks. Check their reach and landing. The swing clips called `kick_drive` and `kick_snap` come from rope swings. |
| Web pull | Older trick libraries contain `rope_pull`. The local [alternate motion mapping](game/venom_traversal.gd#L4) uses `WirePull`. Verify rig compatibility and find a separate strike for the moment the target arrives. |
| Grounded punches and reactions | No dedicated jab, grounded uppercut or flinch was confirmed. The [Rising fist reference](game/swing_flair.gd#L20) points to part of a flip. [KayKit](https://kaylousberg.itch.io/kaykit-character-animations) lists unarmed attacks and hit reactions. Check motion quality, rights and rig import before committing to a clip. |

Combining repositories is allowed if it simplifies the work. Keep them separate for now. The [downloader](tools/download.py) already brings the pinned preview assets into the build. A merge would not make old clips compatible with current rigs.

## NYC practice area and branch isolation

Training is for development and testing only. Keep it on the local branch `feature/nyc-combat-training`, created from `main` at `be14a42`. Preserve the original NYC map, its asset archives and the live deployment.

Start in NYC as usual and swing to one fixed training location. Swing away to leave. Keep the locker unchanged and omit teleport shortcuts. The [existing practice function](game/nyc_runtime.gd#L358) teleports the player, so this route should use normal traversal.

The selected site is an existing roof at world coordinates `(-3174, 56.82, -3344)`, near the fall opening. Verify the ground, surrounding swing anchors and edges in game. Point to it with a small Combat Training marker on the [existing HUD](game/signal_hud.gd#L285).

Prepare the dummies early enough for a swinging attack on the first pass. Keep them active during a short swing out and back. After leaving the area, remove targets, collision shapes and training controls. Return twice and check that exactly one set of targets loads each time.

## Dedicated combat controls

The [current bindings](game/playtest.gd#L688) already use E for diving, Y for slingshot and both mouse buttons for traversal. Preserve them even next to a dummy. The following keys appear free in the checked sources and are proposed for training.

| Input | Action |
| --- | --- |
| R | Start a context-sensitive melee strike or time the next hit |
| T | Fire a web shot immediately |
| Hold H | Pull a target toward the player without firing a tag first |
| U | Activate Web Barrage |

Verify that melee works while holding swing, that holding a key does not queue repeated strikes and that menus and free roam ignore combat inputs.

## Asset checks for implementation

Verify that the chosen ready-made dummy supports the reaction clips, visible webbing and recovery. Check usage rights, rig compatibility and the web import path for every external asset. Report any missing motion instead of generating a substitute.

## Deferred

- Add an ultimate selection menu once more moves exist. Aim for comparable damage under equivalent conditions so players can choose by play style. Use Web Barrage as the first benchmark.
- Design individual villains and their behavior after testing combat on dummies.

## Out of scope

- Changes to mobility or survival mechanics.
