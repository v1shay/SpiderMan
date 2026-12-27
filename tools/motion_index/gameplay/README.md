# SMV2 gameplay search

Start in `tools/motion_index/gameplay` or unzip the search package. Python 3 with SQLite is sufficient. The database is self-contained. The clip paths are relative to the project's `assets/Animations`. The package contains metadata only.

## Shortest route to an animation

```sh
python3 find_move.py --tree
python3 find_move.py --tree kick
python3 find_move.py kick --ids
python3 find_move.py kick from-above --count
python3 find_move.py kick upward side:right --limit 4
python3 find_move.py kick tag:axe --json
python3 find_move.py kick --expand --all --json
python3 find_move.py dodge left
python3 find_move.py dive
python3 find_move.py jump pace:fast --safe
python3 find_move.py swing --after N2012
python3 find_move.py swing phase:release --ids
python3 find_move.py N2013 --json
python3 find_move.py --values momentum
```

Terms intersect. Use hyphens for spaces or quote the phrase. The default output shows eight ranked choices. Use `--count` or `--ids` to query the posting index directly, then fetch just the desired ID with `--json`. Use `--all --json` for a full result set. To take only matching rigs, add `rig:NAME` using the rig from a result. Use `family:F0555` for related takes and the original `../motion.py --near N0555` for broader pose similarity in the project.

## Strike variants

```sh
python3 find_move.py kick normal --ids
python3 find_move.py kick style:side
python3 find_move.py kick side side:right
python3 find_move.py kick jump rising upward
python3 find_move.py kick from-below height:middle
python3 find_move.py --variants N0556 style:side --cross-source --different-pace
python3 find_move.py --variants N1986 --different-rig --limit 3
python3 find_move.py punch --ids
python3 find_move.py punch --expand arc:up
```

The 41 punch picks include four named punches and 37 punch-like actions selected from measured extension and retraction plus pose review. Use `punch --expand` to search 624 wrist-motion candidates including non-punch gestures, counters and weapon actions. The broader hand-strikes tree retains its own original 435 candidates. Neither hand shape nor actual contact is proven by wrist positions.

Normal is a working category of 21 ground-based front extensions outside the special styles. `style:side` returns 18 ground-based lateral kicks. `kick side` includes 34 lateral reaches across styles, including sweeps. Lane estimates reach relative to starting hip facing. A turned starting stance can change this label. `side:right` selects the right limb. `reach:left` uses source axes. `upward` selects the rising stroke, while `rising` requires more than 0.09 body lengths of hip ascent during the stroke. `kick jump` requires jump context. Hip rise alone can also occur during a grounded extension.

`--variants` retrieves precomputed shape neighbors with the same start state and stroke arc. It compares seven samples around extension after mirroring opposite limbs and aligning reach axes. Lower shape gaps indicate closer trajectories. It can miss other plausible matches and return clips with different gameplay intent. Use `family:F0555` for the older groupings. To include lower-confidence neighbors add `--expand`. Sources are catalog collections. Pace measures whole-clip horizontal hip movement. The JSON strike.hip_speed field is horizontal hip displacement per second across just the stroke. Compare compatible rigs before retargeting.

The offline atlas includes Find variants on curated strikes. To recreate it and the relative folders inside a fresh complete V2 archive, use Python 3.10+ and run `python3 install.py /path/to/Animations` from this folder in the repository. Existing views are left intact. Run `python3 test_search.py` to verify index counts and examples.

## How to choose

- Start with one of 46 actions across nine domains. Use `--tree swing`, `--tree jump` or `--tree dodge` to inspect the next level. A full path like `Defense/Dodges/Counter-exits` also works. A swing release appears under jumps too. Each search returns each ID once. Families may contain multiple exports.
- Kicks includes 43 rising, 22 descending, 8 level and 13 sweeping takes. From above and from below describe ankle motion relative to the hip in the approach to extension. They do not identify the opponent's location. Use `state:air` for an airborne start, `side:left` for the limb, `height:low` for relative height, `direction:left` for character direction. A sweep is a separate lateral class. The optional related branch contains 88 weaker leg extensions kept under their original actions. Use `hand-strikes` for broad hand candidates and `punch` for the curated shortlist.
- Use `--values FIELD` for available filters. Fields include state, next, phase, entry, exit, direction, travel, body-travel, entry-relative, exit-relative, entry-vertical, exit-vertical, entry-pace, exit-pace, momentum, pace, arc, side, height, tag, family, rig and quality. Entry and exit describe pose. State and next describe likely gameplay context. Direction uses authored movement axes where available, then the measured travel direction. Travel is net hip movement in the source frame. Body-travel uses estimated starting facing. A dodge direction says where the actor moves. Incoming hit direction is unknown.
- Use `--after ID` with an action to rank by state continuity, same rig, pose class and facing-relative velocity gap where measurable. Without an action it looks for the previous exit state. Add `state:VALUE` for a hard constraint. A missing gap means unavailable. Rankings are suggestions for blending. They do not validate skeleton compatibility, hit timing, camera, collision, or runtime physics.
- Use `--safe` to omit weak leg candidates, technical cautions, stripped travel, body holds and reference states. In-place clips can still be useful with controller movement. The five kicks outside this conservative set remain in the 86 for pose discovery. See diagnostics and review in JSON for details.

## Measurement and scope

The V2 Non-Mixamo set contains 6,108 moving entries and 148 poses. Each has one primary route. Cross-links produce 7,474 relative links across 269 leaf paths. Originals are shared. Copy before editing. The offline atlas displays nine sampled poses with hip translation removed. Its source links work at the installed locations on the authoring Mac.

The second pass used 60 Hz sampling plus source key times on the 6,255 Godot resources. The Blender companion shares the matching Godot body trace. Review combined joint measurements with sampled pose sheets. All 420 previously caveated entries are in the 950-entry recheck table. The older caveat is retained for comparison. For example, 20 previously large limb steps resolve into continuous movement. Isolated hip or limb discontinuities remain excluded from conservative search.

Hip velocity uses approximately 130 ms endpoint windows, shorter on brief clips. Coordinates are normalized to rest body length, with positive X left, Y up and Z forward. Horizontal speed is in body lengths per second. Pace uses the 80th percentile of horizontal speed, with thresholds of 0.18, 0.85 and 2.6. Momentum describes the sampled hip path. Posture, scale and missing root travel affect these estimates. Facing can be unavailable during inversions. Kicks have a stroke window in seconds for inspection. Hitbox activation, impact, actual player speed and intended targets require game context.
