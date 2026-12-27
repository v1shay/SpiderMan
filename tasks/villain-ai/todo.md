# Henry fights back

Design and chosen clips: [plan.md](plan.md). Code: `game/combat/`.

```sh
godot --headless --path game --script "$PWD/tools/combat_test.gd"
godot --headless --fixed-fps 60 --path game --script "$PWD/tools/henchman_test.gd"
```

## Built
- [x] Rifle in his hands for every rifle take, slung on his back for punches
- [x] Spider-Man has 100 health. The second bullet ends the run. About ten blows do too
- [x] A bullet knocks him down. Over a drop he must catch himself or the run ends
- [x] Shots are telegraphed, led and locked. Turning, jumping or stepping aside dodges them
- [x] Seven grounded strikes, each needing real contact. Seven or eight varied hits beat Henry
- [x] Patrol, Shoot, Chase, Attack, Search and Cover, with sight, hearing and A* on the roof
- [x] One shooter and one brawler at a time. Nobody walks off the roof
- [x] He learns. A repeated attack does 100, 80, 60, 40, 20, then 0 percent, and he answers it

## Needs a person
- [ ] Play it: lock time, bullet damage, attack pace, Easy against Hard
- [ ] Test on a phone
- [ ] Sound. The game has no audio yet, so shots are silent
- [ ] Licence check for Henry and the Mixamo takes before a public release
