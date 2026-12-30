# SpiderMan • field guide for the next engineer

You are maintaining the Citywide Godot web game. Start here. Find the row below that matches the task and open only the relevant files. Make changes in the checked-in sources. Rebuild, reproduce the user’s route, measure the result and say what remains uncertain. Keep the existing controls, population, reflection coverage and display resolution unless the user explicitly asks for a change.

For combat work, start on `final-fighting-system-fully-updated`. Read the [rooftop handoff](#rooftop-combat-handoff) after setup. The earlier combat branch and production are independent.

## First five minutes

This repository is a standalone **web export source tree**. Game code is Godot 4 GDScript. Browser integration uses JavaScript, ES modules, Web Workers, WebGL 2 and Godot's JavaScriptBridge. There is no Go.js component. The included runtime and imported resources let you edit GDScript, shaders, streaming and the web shell without reinstalling Godot. There is no editor project.godot here. Reimporting raw rigs, rebuilding the WebAssembly engine or generating a new city from geographic surveys requires upstream authoring inputs.

Run from the directory containing this guide. Use Python 3.10+ and Node 20+ for local serving. The static build needs only Python's standard library and network access to GitHub for the first asset download.

```sh
python3 tools/build.py
python3 tools/check.py
node tools/serve.mjs
```

The first build downloads about 3.2 GB from the public spiderCDN GitHub repository. Allow about 7 GB free for the archives and dist. Further builds reuse locally verified archives. Open [the local game](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall). Keep the server running in a second terminal. Use Enter at the locker. Rebuild after changes and reload. The builder replaces dist, so avoid serving during a rebuild. Never use file URLs.

For the optional smoke test, install Playwright in a separate Python environment with Google Chrome installed. Run `python3 tools/smoke.py` against the server, or `python3 tools/smoke.py http://127.0.0.1:8898 rail` for one opening. Each case creates its own visible, fresh fullscreen Chrome profile, bypasses service workers and cache, waits for locker and gameplay, moves briefly and checks CSS size, WebGL, world size and render scale. It checks startup, not sustained performance. Local serving supports video byte ranges.

## Rooftop combat handoff

For a fresh checkout use `git clone --branch final-fighting-system-fully-updated https://github.com/v1shay/SpiderMan.git`, then `cd SpiderMan`. For an existing checkout, check `git status -sb` before switching. The comparison build is `feature/nyc-combat-training` at `9b8bcb3`. The new combat system landed in `24260eb`. The follow-up `3e9c8c4` removed the expanding shockwave circles. Keep impact sounds, camera shake, slow motion and the small dodge HUD cue. Earlier footage can still show the removed effect.

### Reproduce a fight

Use the [Gwen playtest checklist](tasks/gwen-playtest.md) for the opt-in `combat=gwen` route. Omit that parameter to test the mixed combat bank.

Follow the aqua **Combat Training** marker after the locker. Press **5** to cycle crew size, **2** to swap weights, **1** to change difficulty and **3** to restart. See the [quick guide](COMBAT-MASTERY.md) for the charge thresholds and [fighting system](FIGHTING-SYSTEM.md) for contact rules.

- On open ground, tap **R** repeatedly without steering. Look for a slide through a light opponent, rear strike and shoulder pull. A heavy stays planted while the player moves around them. Try a neutral 500 ms Full R in a group and watch each linked strike switch to another reachable opponent. With a group, look for a double pull or a circular throw. These moves rotate and require room. Each swept bystander should take damage once. Interrupting a throw must stop its release.
- Try **W + R** or **W, W + R** at close range. A clean launcher with overhead clearance lifts both fighters. Release W and tap R for aerial follow-ups without Space. Try **S + R** for one bounce. Check a landing after a lethal finisher for a stray buffered attack.
- Tap **T** to shoot, then tap again to reel. Hold **T** for 220 ms and release to reel into a strike. Press **F** once over a marked prop or rifle to catch and throw it. Jump and tap **F** to heave nearby debris. See the [Gwen review](tasks/gwen-review.md) for the new attack routes. Double **Space** or hold **Y** for at least 240 ms and release facing an opponent to test rooftop homing. Automatic R webs must leave manual T available. Timed double-tap dodges counter in reach. Finishers trigger automatically on eligible broken opponents with 50 Focus.

### Where combat code lives

Start in [training.gd](game/combat/training.gd). Follow `handle` → `_request` → `_advance` → `_land` for a strike. Check `interrupt_sequence`, `_finish_move` and `cancel` for cleanup. The modules below live in `game/combat/`.

| Change | Modules to inspect | Focused suites |
| --- | --- | --- |
| Neutral R moves, line tension, crowd damage, pins | `web_exchange.gd`, `melee_web.gd`, `web_restraint.gd`, `environment.gd` | `web_exchange`, `melee_web` |
| Launch, air pursuit, defense, finishers | `air_combat.gd`, `dodge.gd`, `finish.gd`, [traversal.gd](game/traversal.gd) | `rooftop`, `combat` |
| Clip selection, timing, reactions | `moves.gd`, `catalog.gd`, `rotation.gd`, `sequence.gd`, `reactions.gd`, `target.gd` | `combat_timing`, `paired_reaction`, `special_moves` |
| Impact and camera | `impact_time.gd`, `impact_camera.gd`, `impact_audio.gd` | `impact` |
| Combat travel and contact | `roof_charge.gd`, `body_spacing.gd`, `air_combat.gd`, `training.gd` | `roof_charge`, `body_spacing`, `reel_blend`, `air_combat` |
| Props, arms, enemies, roof boundaries | `throwables.gd`, `wield.gd`, `arm_strikes.gd`, `henchman.gd`, `squad.gd`, `training_roof.gd` | `throwable`, `wield`, `arm_strike`, `henchman`, `roof_vent` |

Preserve the R and T bindings, existing fitted animations and their follow-through. Use the [motion inventory](tasks/rooftop-animations.md) and [reaction mappings](tools/combat/reaction_pairs.json). The current scope excludes inventing new poses, importing new clips, adding the gadget wheel or expanding ultimates. Keep the training roof free of updrafts.

### Run combat checks

Build first using the commands above. The arm suite reads `dist/arm_kits`. Use Godot 4.7 for the headless tests. Set `GODOT` to the executable path if it is outside PATH. Run from the repository root in a POSIX shell.

```sh
run_rooftop_checks() {
  for suite in "$@"; do
    for fps in 60 120; do
      "${GODOT:-godot}" --headless --fixed-fps "$fps" --path game \
        --script "$PWD/tools/${suite}_test.gd" || return 1
    done
  done
}
run_rooftop_checks combat henchman arm_strike rooftop melee_web roof_vent \
  combat_timing special_moves paired_reaction throwable web_exchange impact \
  roof_charge body_spacing reel_blend air_combat wield full_crowd gwen_actions gwen_context gwen_trial
```

For a focused rerun, use the same function with the suite names in the table. Require zero failures and inspect output for script errors even on a successful exit. `--fixed-fps` controls frame timing. Physics-sensitive fixtures also set the physics rate themselves. See [verification results](docs/rooftop-verification.md) for measured outcomes. The recorded fights used native Godot. The next useful check is a full Easy and Hard fight in the browser, including audio balance, camera clearance and sustained frame pacing.

## Where to make a change

| Task | Start with | Follow the dependency |
| --- | --- | --- |
| Opening film, boot stall, browser controls | web/index.html | filmURL, bootPack, fetchPack, installFramePacing and engine.start |
| Locker, suit swap, camera and game handoff | game/playtest.gd | start_locker, deploy_city, film_locker.gd, locker_panel.gd, quick_locker.gd, hero_pose.gd |
| Input priority and prompts | game/streamlined.gd | select, resolve, traversal_prompt.gd, traversal.gd and signal_hud.gd |
| Swing or launch physics | game/traversal.gd | _physics_process, web_traversal.gd, surface_traversal.gd, pole_swing.gd and slingshot.gd |
| Poses and contacts | game/hero_pose.gd | venom_motion.gd, venom_traversal.gd, air_flow.gd, pole_pose.gd and surf_pose.gd |
| Rails, gaps, rifts | game/grind_network.gd | rail_grind.gd, thread_sites.gd, thread_zip.gd, city_rifts.gd |
| Runtime city ownership | game/nyc_runtime.gd | start, ingest, flush_visual, upload33, _process, _physics_process, warm_exit and teleport |
| Streaming and cancellation | web/bridge.js | web/window.mjs, web/heights.mjs, web/decode.js and web/paving.mjs |
| Prop detail, physics | game/props.gd | sky_collision.gd, facade_stream.gd, curb_collision.gd |
| Rooftop fight and henchmen | game/combat/training.gd | henchman.gd (brain, attacks), squad.gd (roles, bullets), player_health.gd, nav.gd, target.gd (body), moves.gd and tools/henchman_test.gd |
| Cars, walkers, flight and bridges | game/life_traffic.gd | life_people.gd, life_fleet.gd, bridge_traffic.gd and city_air_traffic.gd |
| Reflections, snow, windows and water | game/web_city.gdshader | field.gdshaderinc, trace29.gdshaderinc, tide.gdshaderinc, shaders/skim_water.gdshader, snow_field.gd, solid.gdshader and finish.gdshader |
| Color, HUD and map | game/signal_hud.gd | signal_window.gdshader, native_film.gdshader, silver.gdshader and verse.gdshader |

For animation work, start in [SMV2 Motion Studio](https://smv2-motion-studio.v1shay.chatgpt.site/?suit=homecoming#N1286). Check the controller, gameplay, micro motion and source rig views. Record the selected N identifier, rig, take and duration, then retrieve the matching source from spiderCDN and verify its digest. A Studio ID is independent of a CDN row number. Check whether two moves share the same underlying motion before counting them separately.

Search examples that avoid the large generated tables

```sh
rg -n 'refresh_targets|point_launch_path|try_zip' game
rg -n --max-columns 150 'CityWindow|\.move\\(|\.read\\(' game/nyc_runtime.gd web/bridge.js
rg -n --max-columns 150 'class WindowStream|epoch|reserved39|resolve34' web/window.mjs
```

## From source to a playable tab

1. tools/download.py restores missing ZIPs from a fixed commit using assets/parts.json. tools/build.py verifies assets/manifest.json against the exact archive set and SHA-256 digests. ZIP files hold already prepared assets. Extraction rejects duplicate output paths. Only dist is public.
2. The builder combines engine/resources with game at the **same virtual root**. A file at game/hero_pose.gd is res://hero_pose.gd in Godot. engine/mobile overrides the shared resources for the compact pack. The exported project.binary, import remaps, .godot/imported, .godot/exported, UID and class caches are runtime inputs. Preserve them. Keep the credits in engine/resources/ATTRIBUTION.txt.
3. The pack writer preserves the Godot v4 relative-offset header and rebuilds the aligned directory and entry checksums. Each boot pack is split at three MiB. Desktop has compressed and plain fallback chunks. The compact path uses gzip bytes. JavaScript explicitly decompresses the compressed .bin payloads. Never attach Content-Encoding gzip to those stored bytes. The browser would decode them twice.
4. The builder fingerprints workers in dependency order, then rewrites the HTML entry, boot sizes and chunk lists. web/bridge.js starts the module worker and separate decoder and paving workers. Keep their relative filenames in source. Names beginning with boot33 or paint41 are versioned assets. Numeric suffixes also appear on live methods and messages. Removing them as cleanup can break the protocol.
5. The document selects an opening and starting suit, begins film playback and loads the matching runtime. Full video is the primary path. Light files also serve previews and recovery. The visual intro can cover preparation of the locker. The browser and Godot exchange readiness through events and document.documentElement.dataset.gameScene. In playtest.gd the locker starts the street, contacts and population requests. Aircraft has a separate pack. web_packs.gd resolves groups, stages bytes, mounts resources and limits per-frame work.
6. street.gd checks the exported city index and the web manifest before taking the browser branch. The small compatibility index and shared scripts still matter. The active web city comes from nyc_runtime.gd. Do not restore the old cell, skyline or lite district packs.

## City streaming contract

The player moves in world X/Z with Y up. The runtime gets window.CityWindow via JavaScriptBridge. Its move call carries position, velocity, optional destination coordinates and an opening phase. The bridge dispatches work and buffers replies. WindowStream in web/window.mjs predicts up to three seconds or 360 world units ahead, includes a midpoint on long leads, and adds a portal destination when supplied. An epoch invalidates stale requests. Review request cancellation, queue accounting and ownership together.

The first catalog maps 2048-unit regions to gzipped .idx files. Each row starts with kind, four bounds, payload ID, decoded length and transfer size. Keep the trailing fields for specific kinds. A separate boulevard catalog supplies distant traffic. The worker inflates and reverses the byte layout, resolves collision dependencies and transfers buffers. Once transferred, the sender cannot reuse a detached buffer. The bridge returns old height and geometry buffers for reuse. Release each shared shape only after the last owner is gone.

nyc_runtime.ingest routes packets by kind. Ground, mesh sections, actors, traffic, props, lights and collision have different owners and deadlines. Changing a worker field requires checking both its producer and its consumer. A network idle message alone does not guarantee a safe teleport. Check the pending mount and background queues, collision readiness and portal generation. Exercise a quick turn back, a cancelled crossing and re-entry. Check both disappearing geometry and stale colliders.

For a missing model, check the packet ID, paintAtlas, decoder token, models fallback and props.mount, receive and unmount. For an empty district, start with the regional catalog and sector rows. A missing compressed page, a rejected checksum and stale ownership can all look like an empty map.

## Changing maps or large assets

The supplied build already selects the Citywide map. To replace the previous hosted map, deploy **this entire build** as a preview. It has matching coordinates, geometry, contacts, traffic, shader field, portal data and scripts. Copying the tile directory over the old website leaves the old loader and physics in place.

For another compatible map revision, work on a branch. Keep the old commit available for rollback.

1. Obtain the new exported data directory and its matching worker tables. Update the primary and boulevard catalog filenames and shells34 in web/window.mjs, and paintAtlas in web/bridge.js. Keep content-addressed filenames immutable. Change associated spawn coordinates, bounds, districts, crossings and portal exits together.
2. Run `python3 tools/city.py /absolute/path/to/data`. It follows the current worker's two catalog roots, regional rows, collision banks and paint references. It replaces only assets/city-*.zip after staging all selected pages. An ordinary dist/data tree can be used to reproduce the existing selection. The utility expects this exact packet format.
3. Supply matching street, surface, crossing, runtime and equipment archives when their contents change. ZIP entry names are relative to the site root, with no enclosing folder. Check the runtime street pack, the aircraft, contact and population packs, both web-packs.json manifests and the packs39 lengths and SHA-256 hashes in web/index.html. Preserve dynamic suit, vehicle, rail, thread and film lookups. Use new names for changed immutable packs.
4. Review the changes before running `python3 tools/lock.py` to replace the archive checksums. Never relock an incomplete or corrupt checkout. Rebuild and run the checks. Verify a district on both sides of each crossing, ground contact, rail visibility, movement, reflections, snow, sky traffic and every opening before promotion.

## Performance and gameplay guardrails

- Keep streamlined controls as the only scheme. The displayed action and actual press must agree. Near a pole, check competing vehicle, rail, ledge and portal candidates. Preserve momentum and the existing clips. Avoid procedural pose substitutions.
- Budget 16.67 ms at 60 Hz and 8.33 ms at 120 Hz. Measure native display size and the actual world drawing buffer. A callback rate is only one signal. Record presentation gaps, worst rolling windows, GPU time, scene counts, input lag and sustained power. Keep browser-process GPU milliseconds separate from whole-machine GPU activity. Keep instrumentation out of deployed code.
- Prior profiling found spikes in surface_traversal.point_launch_path and props.mount. Compare identical routes and confirm the same collision decisions before changing sweeps. Do not quietly reduce resolution, simulation density, reflection detail or frame cadence to pass a test.
- Check shader changes at day, night, water and snow boundaries. The current reflection path combines local world geometry, height data and screen-space tests. Never assume it traces every object in the scene.

## GitHub and Vercel handoff

The public [SpiderMan repository](https://github.com/v1shay/SpiderMan) holds code in the independent preview branch preview/spiderman-citywide. Production main still contains the prior site. Keep both main branches intact until an explicit production release request. The new source branch has its own history. To bring it to production later, prepare a reviewed release based on main, preserving any independently needed services.

[spiderCDN](https://github.com/v1shay/spiderCDN/tree/spiderman-citywide-preview) stores only binary pieces and their index on spiderman-citywide-preview. Existing GitHub Pages on main is independent. Git LFS is unnecessary. Each piece has a SHA-256 filename. Vercel downloads the pieces at build time, verifies their digests and serves the extracted files from the preview origin. The game requests individual tiles. Players do not download the entire archive.

For asset changes, run tools/lock.py after intentional repacking, then tools/publish_parts.py with a clean checkout of the asset branch as the argument. Review and push the new pieces on that branch. Update BASE in tools/download.py to the new full commit SHA, copy parts.json to assets/parts.json, and verify a clean build without local ZIPs. Never replace a hashed piece in place. The lock alone cannot publish a map.

Vercel uses vercel.json at the project root and serves dist. No package installation or LFS setting is required. Confirm the deployment is a preview with the intended Git SHA. Watch checkout bandwidth, build time and the more than 100,000 generated files. Keep production aliases unchanged. Check WebAssembly and module MIME types, MP4 range requests, worker imports, tile delivery, locker and gameplay. Never commit user credentials or local diagnostics.
