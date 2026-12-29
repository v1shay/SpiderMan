# Citywide rooftop combat training

This branch combines the playable hero and Henry's squad in one rooftop encounter. Practice against one to four opponents who patrol, share sightings, take cover, shoot, and learn repeated attacks.

**[Read the full fighting system guide](FIGHTING-SYSTEM.md)** for controls, animation sources, combat rules, implementation details and playtest results.

| What you want to try | Where to look |
|---|---|
| Land a charged punch or a directional combo | [R timing and damage](FIGHTING-SYSTEM.md#r-timing-and-damage) · [Combo inputs](FIGHTING-SYSTEM.md#combos-and-position) |
| Tag a target mid-swing, pull a light enemy, or zip to a heavy | [T while moving](FIGHTING-SYSTEM.md#t-while-moving) |
| Evade a shot or restrain the crew | [Eight dodges and Web Barrage](FIGHTING-SYSTEM.md#dodging-and-web-barrage) |
| Check which clips actually play | [Hero animations](FIGHTING-SYSTEM.md#hero-animation-list) · [Henry animations](FIGHTING-SYSTEM.md#henry-animation-list) |
| Follow a strike from keypress to impact | [How a combo plays](FIGHTING-SYSTEM.md#how-a-combo-plays) |
| Understand enemy decisions, damage and recovery | [How Henry fights](FIGHTING-SYSTEM.md#how-henry-fights) |
| Reproduce the checks | [Run the checks](FIGHTING-SYSTEM.md#verification) · [Playtest results](docs/rooftop-verification.md) |

## Run locally

Use Python 3.10 or newer and Node.js 20 or newer. The first build downloads about 3.2 GB of assets. Allow about 7 GB of free space for the archives and exported game.

```sh
python3 tools/build.py
python3 tools/check.py
node tools/serve.mjs
```

Open the [fall route](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall), press **Enter** at the locker, and follow the aqua **Combat Training** marker. Press **5** to cycle crew size, **4** to see hitboxes and enemy decisions, and **3** to reset the encounter.

For your first combo, face an opponent about two metres away. Hold **R** through **FULL** and release. Steer toward a second opponent between hits, or jump to cut the route short. See the [quick guide](COMBAT-MASTERY.md) for automatic webs, manual grapples, parries and finishers.

See the [project field guide](AGENTS.md) for the export layout and the [asset credits](game/combat/SOURCES.txt) for sources and licensing notes.
