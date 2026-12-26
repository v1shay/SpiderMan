# Henry, hitboxes, R melee and T webs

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
