# Selected combat webs and movement review implementation plan

**Goal** Preserve the mixed bank and expose player idles and gaits for review. Apply the December 31 clip notes only.

**Architecture** Keep combat selection in ReviewCombat, the fitted span in Moves and the original source intact. Show movement separately on the existing neutral fixture.

**Tech stack** Godot 4.7, GDScript, offline HTML.

**Spec** December 31 review following [the five trials](../../../tasks/five-rig-playtest.md).

## Global constraints

Keep controls, contact rules, Gwen and kit cadence. Preserve original files. No changes to locomotion.

## Review focus

Keep the full H21 take when retiring the short cut. Leave airborne T available. Preserve P12's last hit. Avoid duplicated strands. Never launch a projectile after an interrupted kick.

### Selection and timing

- [ ] Check mixed_review, combat and review_trial for two retired routes and four P12 beats.
- [ ] Update catalog, Moves, review_p, ReviewCombat.choose, Training and source manifest. Fit P12 to 96 frames. Rebuild the reviewed resource and check reaction pair coverage.
- [ ] Exercise rotation over repeated normal starts and validate Focus, kit and trial gates.

### Wrist and prop ownership

- [ ] Exercise hand availability and cleanup in review_web and throwable fixtures.
- [ ] Adjust only requested wrist windows and give P20 a checked projectile release after both hits.
- [ ] Build and check both boot packs. Run all combat suites at 60 and 120 Hz.

### Movement gallery

- [ ] Trace traversal and combat context selections, match to shipped libraries and inspect exported poses.
- [ ] Show idle, walking, running and contextual movement with IDs and loop controls. Verify selection, playback, marking and mobile layout outside the game.
