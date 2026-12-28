# Citywide combat animation handoff

Use this as a guide to the existing Godot 4 clips for Henry, the AI-controlled rooftop opponent, and the player’s selected Spider-Man suit. Start by checking the branch and local changes. Preserve ongoing work. This is an animation audit, not an instruction to merge branches or change the controls.

**First exchange to try:** Henry steps in, jabs, then commits to a right hook. Spider-Man can step outside the hook, tag him with T, then use R on the line. Against a light Henry, follow the pull with a body blow. Against a heavy Henry, zip in feet first. The hook should miss if the player moves clear, and both characters should be vulnerable during recovery. This makes their styles distinct with clips already available locally.

## Find the right files

| Source | What is actually there |
| --- | --- |
| `origin/feature/nyc-combat-training` at `b96c166` | Reference for this audit. Henry is a reactive target. `game/combat/henry.scn` contains 11 animations. `game/combat/moves.res` contains 23 source takes. `moves.gd` defines 19 melee windows, Twip, Yank and Stance. Raw models live in `combat-clips/`. |
| `feature/nyc-henchman-ai` in `/Users/vidit/Desktop/SpiderMan-henchmen` | **Local work in progress at inspection.** Look here first for `game/combat/henry_takes.res` (18 additional clips), `hero_takes.res` (Kip_Up), `rifle.res`, `henchman.gd`, `player_health.gd`, `squad.gd` and `tools/combat/bake_fight.gd`. These files were uncommitted. A fresh checkout of the branch at the same SHA will lack them. Check what has since landed before duplicating any work. |
| `9e5210c` in the original checkout | Older Spot target, runtime GLB loader and different move names. The five identical source models are under `game/combat/clips/` here. The older `moves.res` is an 18-take Mixamo bank. See `314e7aa:game/combat/moves.gd` for its original frame cuts. |
| `origin/main` at `bf30697` | Separate traversal changes, including 17 clips in `engine/resources/libraries/traversal.res`. No training implementation here. |

The local design notes are `COMBAT-MASTERY.md` and `tasks/villain-ai/plan.md`. The two JPGs beside that plan show Henry’s poses with a placeholder rifle. The newer bake changes several cuts and durations. Use the actual library and current code for timing. The old H and U controls in `COMBAT-PLAN.md` do not describe `b96c166`.

## Henry — readable, grounded attacks

**Start with Jab, Haymaker and Front kick.** Jab punishes a missed player swing, Haymaker gives the player time to move, and Front kick creates space. Use Elbow only inside punching range. Save Rifle butt for when the weapon is already in hand. Never give Henry free damage just because his animation reached a marker.

I loaded the local `henry_takes.res` on the standard-size Henry skeleton and sampled every 5 ms. Times below are **seconds from clip start at 1×**. Forward extension is the joint’s +Z offset from the hips. These are useful places to inspect contact, not guaranteed hit times or AI attack distances.

| Baked name | Original take | Duration | Joint to follow | Peak time | Forward |
| --- | --- | ---: | --- | ---: | ---: |
| Jab | Lead_Jab | 0.62 | HandL_0 | 0.295 | 0.68 m |
| Haymaker | Right_Hook | 0.95 | HandR_3 | 0.380 | 0.66 m |
| Front kick | Kicking | 1.00 | FootL_10 | 0.545 | 0.93 m |
| Elbow | Elbow_Punch | 0.88 | ForeR_4 | 0.390 | 0.48 m |
| Gut hook | Hook | 0.98 | HandL_0 | 0.465 | 0.63 m |
| Headbutt | Headbutt | 0.90 | Head_6 | 0.435 | 0.34 m |
| Rifle butt | Rifle_Punch | 1.35 | HandR_3 as proxy | 0.825 | 0.68 m |

**Compare with the AI code.** The local `henchman.gd` registers the library as `fight`. Its `STRIKES` markers are 0.30 s for Jab, 0.40 for Haymaker, 0.50 for Front kick, 0.38 for Elbow, 0.53 for Gut hook, 0.40 for Headbutt and 0.58 for Rifle butt. The sweep runs from 60 ms before to 120 ms after each marker, in animation time. Easy plays at 0.88×. Check the gut hook’s early contact and the rifle first. The rifle uses a point on the prop, so the hand peak above cannot set its timing.

- **Approach:** use `Watch` or `Patrol` at rest or on patrol, `Advance` with the rifle up, `Strafe left` / `Strafe right` while circling, and `Charge` to close a large gap. Match movement to the feet. The controller owns horizontal travel.
- **Ranged warning:** `Raise` (0.55 s) → commit aim → `Fire` (0.27 s) → recovery. The standing recoil is subtle. Make the warning visible before the shot. `Kneel aim` → `Kneel fire` (0.80 s) has clearer recoil. `Reload` (2.90 s) includes walking motion. Check grip, feet and muzzle alignment with the real prop. Sweep the stock itself for Rifle butt.
- **Existing responses in henry.scn:** `Guard`, `Run`, `Back`, `Kneel`, `Rise`, `Headshot`, `Flinch 1`, `Flinch 2`, `Stagger`, `Fall`, `Stun`. Keep the zone-specific reactions in `target.gd`. A hit during windup should cancel a pending attack.
- **If only committed files are available:** Henry’s raw GLB has 18 entries, including `rifle_idle_aiming`, strafing runs and 90° turns. It lacks firing and reload. For unarmed combat, recover `Fighting_Idle`, `Lead_Jab` (frames 2–22, peak 11), `Right_Hook` (0–22, peak 10) and `Cross_Punch` (22–46, peak 34) from the older bank. I checked those punches on Henry using the bake mapping. Extract selected clips in scratch space. Replacing the current bank would break player moves.

## Spider-Man — build on the working attacks

These names are from `game/combat/moves.gd` at `b96c166`. Times are the authored impact markers after retiming, rounded to milliseconds. They exclude input buffering and hitstop. Each row lists matching moves and times in order.

| Situation | Picks | Source | Impact |
| --- | --- | --- | --- |
| Fast close exchange | Cross / Jab | homemade_atk_01 | 135 / 135 ms |
| Close distance / punish a miss | Drive / Haymaker | spot_atk01 | 128 / 173 ms |
| A or D + R | Hook / Body hook / Cartwheel kick | spot_skill02 / spot_skill02 / gwen_skill01_02 | 148 / 160 / 150 ms |
| W + R launcher | Uppercut / Rising kick | Uppercut / gwen_atk01 | 193 / 204 ms |
| Air follow-up | Rising blow / Flip kick | gwen_atk03 | 129 / 164 ms |
| S + R for space or a low hit | Push kick / Sweep | spot_atk02 / gwen_skill03_02 | 152 / 196 ms |
| Coming off a swing or zipping in | Swing kick / Intercept | spot_skill05_03 / homemade_atk_02 | 150 / 110 ms |
| Directly above / grounded target | Axe kick / Palm slam | homemade_atk_03 / spot_skill03_01 | 241 / 189 ms |
| Side or rear finisher | Roundhouse / Windmill | Mma_Kick / gwen_skill03_02 | 246 / 173 ms |

**Priority:** keep the quick close pair, W launcher and aerial follow-up, then Swing kick and Intercept. A useful sequence to test is Cross → Jab → W + R → R as Henry rises. Press W within 250 ms before R on the reference build. The actual follow-up depends on target height, previous move and pool state. Preserve that context. Cross and Jab are different cuts of one take. Mirroring also adds no new source take.

**Webs:** keep `Twip` as the straight shot. It uses `spot_skill02` frames 53–56.3, releases at frame 56 (about 173 ms) and fires from the left wrist. `Yank` reverses 56.3–52 over 0.26 s. T again on an attached line pulls or zips. R on the line closes first and queues a strike. For a stronger pull, audition `WirePull`. Its left hand reaches about 0.75 m forward at 0.315 s in the full source on Peter. For high targets, try `zip_cast_quick` or `zip_cast_over`. Their wrists sit high on Peter. Check the visible hand against both the shot origin and rendered strand before changing casts.

**Taking a hit:** the henchman worktree maps `spot_hit` and `gwen_hit` to light reactions, `homemade_hit` to heavy recoil, and `homemade_die` to a knockdown. The local `Kip_Up` cut uses frames 6–52 over 0.85 s. Wait for ground contact before recovery. Test a hit during swing release as well as from standing.

## Best unused options to audition

The five base motion libraries share the same 176 keys. Peter’s is in `engine/resources/libraries/peter.res`. Other variants come from the character packs. Use the selected suit’s prepared animation. The times below are peak forward joint samples on Peter, before blending or traversal overrides.

| Candidate | Why try it | What to inspect |
| --- | --- | --- |
| `kick_snap` | Quick contact on swing release | Left foot at 0.130 of 0.170 s, 0.91 m forward. Very little recovery. |
| `chapa_giratoria` | Spinning side finisher | Right foot at 0.310 of 0.630 s, 0.91 m forward. Better recovery room than `hurricane_kick`, which peaks at 0.500 of 0.520 s. |
| `scissor_kick` | Aerial follow-up | Right foot at 0.225 s, left at 0.490 s. Pick one damage event unless explicitly designing a two-hit attack. |
| `JumpAttackDesc` | Descending attack | In `engine/resources/libraries/venom_gameplay.res` (38 takes). Left foot peaks at 0.375 s, right at 0.470 s. Validate ground clearance. |
| `Ultimate_YoYo_RM` | Web Barrage candidate | Pavitr GLB, 2.10 s source. Older training used 1.75 s playback. The older `Spin_In_Place` frames 3–34 are a fallback. No ultimate is bound at the reference commit. |

Keep ordinary tricks and traversal free of combat damage and stamina costs. For extra grounded punches, audition `Lead_Jab_2`, `Punching` and `Cross_Punch` from the older bank. Five distinct light and medium takes for every direction remain unverified.

## Integration and checks

- Read `game/combat/{moves,training,target,hitbox}.gd` together. The player uses `venom_motion.gd::retarget_span` for neutral source tracks. Prepared suit clips already have rig-specific paths. Henry uses a separate 18-joint rig. Preserve his bone order and the 11 capsules in `hitbox.gd`. Do not copy Henry’s joint indices onto the player.
- Store source frames at 30 fps. For forward strikes, impact seconds = playback duration × (impact frame − first frame) / (last frame − first frame). Sweep the moving limb against the other body. Verify misses, recovery, interruptions and moving targets. Use 4 to inspect hitboxes on the reference roof.
- Keep raw GLBs outside the boot pack. The five source files contain 136 animation entries including camera and zero-length entries. Check scratch paths and required inputs in `tools/combat/` before rebaking. Preserve `game/combat/SOURCES.txt` and confirm asset permissions before distributing new files.
- **Test evidence:** Godot 4.7 ran the unmodified `b96c166` combat suite with zero failures. A separate scratch version substituted all 27 exported suit skeletons for the fixture, without rendering textures. All in-range pool checks passed. Only mirrored `Rising blow` in `juggle` hit from one metre too far on `gwen`, `street` and `spiderman` (Henry part 8). The baseline can mirror a fresh A input even if the target has entered the juggle pool. Try A + R as Henry rises before treating this as a live bug. The stock pool loop skips direction-only Uppercut. It passed a separate close-range check on the five native rigs.
- **Still to verify:** new bot hits, gun alignment, candidate moves and transitions in a running game. Run `godot --headless --path game --script "$PWD/tools/combat_test.gd"` on the intended branch, then build and check as described in `AGENTS.md`. Use the fall opening, Enter at the locker, then the Combat Training roof. Test Easy and Hard, light and heavy enemies, a sidestep early and late, web pull versus zip, and a clean swing away.
