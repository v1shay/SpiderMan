# Implementation Plan: Henry fights back

Tasks: [todo.md](todo.md). Separate from the Henry hitbox plan in `tasks/plan.md` on
`origin/feature/nyc-combat-training`, which still has open items.

## Decided since

- Two bullets end the run. The first wound halves his health until the roof is clear.
- A shot over a drop is fatal unless he catches himself.
- About ten good blows beat Spider-Man. Seven or eight varied hits beat Henry.
- No dodge button. Moving out of the way is the dodge.
- Each Henry remembers your attacks. A different attack or a pause lets him forget
  one step at a time. `wits` in `henchman.gd` sets how fast a villain learns.
- Roaming is a state machine with A*, sight and hearing.

Where the text below disagrees, this list is right.

## Overview

Henry becomes the default henchman. He shoots, he fights up close with heavy, grounded
moves, and he can hurt Spider-Man. Today he only stands, turns and takes hits. Build order
is shooting, then melee, then roaming. Roaming waits for your description.

## What I found

- **No firing take.** His 18 takes include an aim pose, but nothing that fires.
- **No gun.** The model's hands hold air. He needs a rifle prop.
- **Spider-Man has no health.** Nothing in the game can hurt him, so damage, reactions
  and defeat are new work and come first.
- **The four character dumps are mostly acrobatics.** Of the 17 strikes R takes
  from them, only five scored as grounded punches, and the player already uses all five.
- **The Mixamo library fills the gap.** It is the one `Uppercut` and `Mma_Kick` came from.
  I rendered 35 of its takes on Henry and picked 13.

## Chosen animations

![Shooting](henry-shooting.jpg)
![Melee](henry-melee.jpg)

Orange is a stand-in for the rifle. Frames are at 30 fps. Reach is from the hips.

| Use | Take | Frames | Notes |
| --- | --- | --- | --- |
| Raise rifle | `Rifle_Down_To_Aim` | 0-26 | The visible warning |
| Fire standing | `Firing_Rifle_4` | 0-8 | Little recoil, so flash and sound must sell it |
| Fire kneeling | `Fire_Rifle` | 0-31 | Clear recoil |
| Reload | `Reloading` | 0-110 | The player's opening. His legs walk during it |
| Patrol walk | `Rifle_Walk` | 0-39 | For roaming |
| Aimed walk | `Walk_With_Rifle` | 0-43 | For advancing |

| Melee | Take | Frames | Contact | Reach | Proposed damage |
| --- | --- | --- | --- | --- | --- |
| Rifle butt | `Rifle_Punch` | 20-56 | about 38 | 0.80 m | 18, staggers |
| Haymaker | `Right_Hook` | 0-22 | about 10 | 0.74 m | 14 |
| Jab | `Lead_Jab` | 2-22 | about 11 | 0.73 m | 6 |
| Elbow | `Elbow_Punch` | 8-32 | about 20 | 0.52 m | 10 |
| Gut hook | `Hook` | 14-46 | about 30 | 0.68 m | 10 |
| Front kick | `Kicking` | 20-50 | about 37 | 0.98 m | 12, pushes back |
| Headbutt | `Headbutt` | 8-36 | about 23 | 0.38 m | 12, close only |

Rejected: `Mma_Kick`, `Mma_Kick_2` and `Side_Kick` (too athletic), `Kick_To_The_Groin`
(it is the victim's reaction) and `Push` (a walking push, not a shove).

## Architecture decisions

- **Shots are dodgeable by rule, not luck.** Raise the rifle, track, lock, fire. During
  tracking the aim leads the player's movement. At lock, about 0.3 s before the shot, it
  stops. Running in a straight line gets you hit. Changing direction, jumping or swinging
  after the lock makes it miss.
- **Bullets travel.** About 90 m/s, tested along their path each tick against the player's
  body and the city. Cover works. At 12 m the player has about 0.43 s from the lock.
- **One heavy shot, not a spray.** Every bullet matters, so he fires single shots.
- **A bullet is brutal.** Proposed: 45 of 100 health, a knockdown, and the combo and web
  line drop. Three shots defeat him. A short grace period stops a second shot landing
  while he is down.
- **Spider-sense warns you.** The game already draws spider-sense lines for crashes. The
  same effect rises while a rifle tracks you and peaks at the lock.
- **Limited attackers.** One shooter and one melee attacker at a time. The others hold.
  This is a fairness rule, not the roaming behaviour.
- **Decide, then act.** A small brain picks an intent (shoot, close in, strike, recover).
  The body carries it out. Roaming adds intents later without rewriting attacks.
- **Hits need contact.** Henry's strikes sweep the fist, foot or rifle against the player's
  body. No contact, no damage. He commits to a direction, so sidestepping works.
- **Animations are baked offline** onto his skeleton, like his current reactions.
- **New code in new files.** `henchman.gd` and `player_health.gd`, with small hooks in
  `target.gd` and `training.gd`.

## Fit with the combat mastery plan

`COMBAT-MASTERY.md` changes the player's timing, stamina and dodging in the same
`training.gd`. This plan supplies what its counter window needs: a missed player swing
invites Henry's quickest strike. Dodging here needs no new key. If that plan adds an
evade, bullets and strikes will respect it. Use a separate branch and worktree, and
merge one plan at a time.

## Order

1. **Foundation:** rifle and clips, then player health.
2. **Shooting:** telegraphed shot, then bullet impact, then ammo and kneeling.
3. **Melee:** first strike, then the full set, then two Henrys together.
4. **Roaming:** on hold for your description.

## Risks

| Risk | Impact | Response |
| --- | --- | --- |
| Shots feel unfair or trivial | High | Tune lock time and speed after Task 3, before building on it |
| Knockdown interrupts swinging badly | High | Test hits on the ground, in the air and mid-swing in Task 4 |
| The other combat work edits the same files | High | Separate worktree, small hooks, merge in turn |
| Hands do not line up with the real rifle | Medium | Check every take with the final prop in Task 1 |
| More bots cost frame time | Medium | Record frame times before and after with two and six |
| Asset terms | High if public | Henry is Sketchfab Standard and the takes are under Adobe's terms. Check both before release. Commit baked clips, not raw FBX files |

## Assumptions to review

1. Spider-Man has 100 health, which refills after 5 s without damage.
2. At zero he is defeated and training resets on the roof. No game-over screen.
3. Only Henrys in the training area attack. City pedestrians do not change.
4. Henry slings the rifle on his back for punches and keeps it in hand for the rifle butt.
5. The rifle is a free CC0 model. I have not picked one yet.
6. Easy gives a longer lock and slower strikes. Hard shortens both.

## Open questions

- How should Henry roam, and how should a group coordinate? This is Phase 4.
- Is three bullets to defeat right, or should it take two?
