# SpiderMan • field guide for the next engineer

For optimization work, follow the [five performance passes and 157 acceptance checks](PERFORMANCE.md). Start with GPU attribution and keep every quality requirement active throughout.

You are maintaining the Citywide Godot web game. Start here. Find the row below that matches the task and open only the relevant files. Make changes in the checked-in sources. Rebuild, reproduce the user’s route, measure the result and say what remains uncertain. Keep the existing controls, population, reflection coverage and display resolution unless the user explicitly asks for a change.

## First five minutes

This repository is a standalone **web export source tree**. Game code is Godot 4 GDScript. Browser integration uses JavaScript, ES modules, Web Workers, WebGL 2 and Godot's JavaScriptBridge. There is no Go.js component. The included runtime and imported resources let you edit GDScript, shaders, streaming and the web shell without reinstalling Godot. There is no editor project.godot here. Reimporting raw rigs, rebuilding the WebAssembly engine or generating a new city from geographic surveys requires upstream authoring inputs.

Run from the directory containing this guide. Use Python 3.10+ and Node 20+ for local serving. The static build needs only Python's standard library and network access to GitHub for the first asset download.

```sh
python3 tools/build.py
python3 tools/check.py
node tools/serve.mjs
```

The first build downloads the base archives from spiderCDN and an additional 875 MB from the Motion 239 GitHub release. Allow about 10 GB free for the archives and dist. The additional files are checked against assets/motion239.json and cached in assets/motion239/. Further builds reuse locally verified archives. Open [the local game](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall). Keep the server running in a second terminal. Use Enter at the locker. Rebuild after changes and reload. The builder replaces dist, so avoid serving during a rebuild. Never use file URLs.

For the optional smoke test, install Playwright in a separate Python environment with Google Chrome installed. Run `python3 tools/smoke.py` against the server, or `python3 tools/smoke.py http://127.0.0.1:8898 rail` for one opening. Each case creates its own visible, fresh fullscreen Chrome profile, bypasses service workers and cache, waits for locker and gameplay, moves briefly and checks CSS size, WebGL, world size and render scale. For a sustained run add `--measure 65`. Add `--mbps 10` to reproduce constrained downloads with 50 ms latency. The test reports interactive wardrobe, live 3D locker and gameplay separately. A fast wardrobe alone cannot pass the live handoff gate. Local serving supports video byte ranges.

Use `?gpu=1` only for diagnostic runs. Alt+Shift+Y saves frame intervals, CPU submission stalls, startup marks, native pixel audits and asynchronous WebGL timings in milliseconds where supported. Never infer whole-machine utilization from the timer. Repeat without the diagnostic flag to measure pacing.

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
| Cars, walkers, flight and bridges | game/life_traffic.gd | life_people.gd, life_fleet.gd, bridge_traffic.gd and city_air_traffic.gd |
| Reflections, snow, windows and water | game/web_city.gdshader | field.gdshaderinc, trace29.gdshaderinc, tide.gdshaderinc, shaders/skim_water.gdshader, snow_field.gd, solid.gdshader and finish.gdshader |
| Color, HUD and map | game/signal_hud.gd | signal_window.gdshader, native_film.gdshader, silver.gdshader and verse.gdshader |

Search examples that avoid the large generated tables

```sh
rg -n 'refresh_targets|point_launch_path|try_zip' game
rg -n --max-columns 150 'CityWindow|\.move\\(|\.read\\(' game/nyc_runtime.gd web/bridge.js
rg -n --max-columns 150 'class WindowStream|epoch|reserved39|resolve34' web/window.mjs
```

## From source to a playable tab

1. tools/download.py restores missing ZIPs from a fixed commit using assets/parts.json. tools/build.py verifies assets/manifest.json against the exact archive set and SHA-256 digests. ZIP files hold already prepared assets. Extraction rejects duplicate output paths. Only dist is public.
2. The builder combines engine/resources with game at the **same virtual root**. A file at game/hero_pose.gd is res://hero_pose.gd in Godot. engine/motion239.json lists the exported files in pack order. Add new runtime files there. The compact pack overrides web-packs.json from engine/mobile. The exported project.binary, import remaps, .godot/imported, .godot/exported, UID and class caches are runtime inputs. Preserve them. Keep the credits in engine/resources/ATTRIBUTION.txt.
3. The pack writer preserves the Godot v4 relative-offset header and rebuilds the aligned directory and entry checksums. Each boot pack is split at three MiB. Desktop has compressed and plain fallback chunks. The compact path uses gzip bytes. JavaScript explicitly decompresses the compressed .bin payloads. Never attach Content-Encoding gzip to those stored bytes. The browser would decode them twice.
4. The builder fingerprints workers in dependency order, then rewrites the HTML entry, boot sizes and chunk lists. web/bridge.js starts the module worker and separate decoder and paving workers. Keep their relative filenames in source. Names beginning with boot33 or paint41 are versioned assets. Numeric suffixes also appear on live methods and messages. Removing them as cleanup can break the protocol.
5. The document selects an opening and starting suit, begins film playback and loads the matching runtime. Full video is the primary path. Light files serve suit previews. Film playback starts before engine initialization. The final 320 ms of playback cover the dissolve only if the live locker is ready. Measure the end event, first visible locker frame and Enter response separately. The browser and Godot exchange readiness through events and document.documentElement.dataset.gameScene. In playtest.gd the locker starts the street, contacts and population requests. Aircraft has a separate pack. web_packs.gd resolves groups, stages bytes, mounts resources and limits per-frame work.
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

- Start with the root cause gate in PERFORMANCE.md. Run `node tools/performance.mjs` after editing camera refresh detection or the worker and shader reflection cell format. For a cold display test run `python3.14 tools/smoke.py --audit-display http://127.0.0.1:8898 fall` with the local server running on that port. Repeat with storm, snow and rail. Use a dedicated visible Chrome window. Distinguish a fresh browser profile from a fresh OS graphics driver cache.
- For the full cold timing gate run `python3.14 tools/smoke.py http://127.0.0.1:8898 snow rail storm fall --measure 18`. Repeat Fall with `--mbps 10` for a constrained connection. Preserve stdout even on failure. Compare video overrun, wardrobe input, engine reveal, paint boundary and first gameplay separately. The double animation callback estimates a paint opportunity. The engine draw counter and browser frame gaps cannot verify physical display cadence. Use `?gpu=1` and Alt+Shift+Y for a separate diagnostic capture. GPU timer elapsed time includes stalls and cannot be converted directly to GPU utilization.
- Keep the opening portrait light out of the gameplay shader warmup in nyc_runtime.gd. A directional light with zero energy still changes program selection. Test Rail and Snow for at least five seconds past departure to catch the crane retirement.
- The desktop loader in tools/build.py patches the exported runtime for direct presentation and GL name reuse. Recheck the substitution guards on any engine upgrade. The boot-time texture shortcut applies only inside stone.setup, while the facade array still contains its initial blank layers. Preserve the original GL methods on exit.
- Boot-time city pack names are read from packs39 during export. Keep both original payloads and the generated gzip transport. Validate decompressed bytes with tools/check.py. The active suit's harness must prime before the hidden scene stops drawing.
- Motion 239 defaults to native desktop resolution. Use `?native=1&fps=auto&idle=off` for 100% 3D comparisons. The optional adaptive path uses 1/64 steps. The smaller hidden shader warm-up viewport must be restored before reveal. Use `?timings=1` to capture the per-frame pixel audit. A CSS screenshot alone cannot establish internal resolution.

- Keep streamlined controls as the only scheme. The displayed action and actual press must agree. Near a pole, check competing vehicle, rail, ledge and portal candidates. Preserve momentum and the existing clips. Avoid procedural pose substitutions.
- Budget 16.67 ms at 60 Hz and 8.33 ms at 120 Hz. Measure native display size and the actual world drawing buffer. A callback rate is only one signal. Record presentation gaps, worst rolling windows, GPU time, scene counts, input lag and sustained power. Use `--macmon /path/to/macmon` with the timed smoke test to measure device GPU activity in percent. Keep browser-process GPU milliseconds separate from whole-machine GPU activity. Keep instrumentation out of deployed code.
- Prior profiling found spikes in surface_traversal.point_launch_path and props.mount. Compare identical routes and confirm the same collision decisions before changing sweeps. Do not quietly reduce resolution, simulation density, reflection detail or frame cadence to pass a test.
- Check shader changes at day, night, water and snow boundaries. The current reflection path combines local world geometry, height data and screen-space tests. Never assume it traces every object in the scene.

## GitHub and Vercel handoff

The public [SpiderMan repository](https://github.com/v1shay/SpiderMan) holds code in the independent preview branch preview/spiderman-citywide. Production main still contains the prior site. Keep both main branches intact until an explicit production release request. The new source branch has its own history. To bring it to production later, prepare a reviewed release based on main, preserving any independently needed services.

[spiderCDN](https://github.com/v1shay/spiderCDN/tree/spiderman-citywide-preview) stores only binary pieces and their index on spiderman-citywide-preview. Existing GitHub Pages on main is independent. Git LFS is unnecessary. Each piece has a SHA-256 filename. Vercel downloads the pieces at build time, verifies their digests and serves the extracted files from the preview origin. The game requests individual tiles. Players do not download the entire archive.

For asset changes, run tools/lock.py after intentional repacking, then tools/publish_parts.py with a clean checkout of the asset branch as the argument. Review and push the new pieces on that branch. Update BASE in tools/download.py to the new full commit SHA, copy parts.json to assets/parts.json, and verify a clean build without local ZIPs. Never replace a hashed piece in place. The lock alone cannot publish a map.

Vercel uses vercel.json at the project root and serves dist. No package installation or LFS setting is required. Confirm the deployment is a preview with the intended Git SHA. Watch checkout bandwidth, build time and the more than 100,000 generated files. Keep production aliases unchanged. Check WebAssembly and module MIME types, MP4 range requests, worker imports, tile delivery, locker and gameplay. Never commit user credentials or local diagnostics.

## Local animation archive

Start gameplay selection with [the action tree](tools/motion_index/gameplay/README.md). Run `python3 tools/motion_index/gameplay/find_move.py kick --ids` for all selected kicks, `kick jump rising upward` for rising jump kicks, `punch --ids` for punch candidates, `--variants N0556 --cross-source --different-pace` for similar motions, `--tree jump` for jump branches or `swing --after N2012` for transitions. Fetch a single ID with `N0555 --json`. Use `--safe` for conservative movement candidates. Open `assets/Animations/By gameplay/Non-Mixamo/index.html` for pose previews. Use the older index below for nearest poses and families.

For fine-grained pose groups, use [the motion index](tools/motion_index/README.md) or open `assets/Animations/By micro motion/Non-Mixamo/index.html`. Query the 6,108 moving entries with `python3 tools/motion_index/motion.py 'Evasion/Dodge/Left' --groups`. Use `--sequence N0555`, `--near N0555` and `--family N0555` to find related takes across folders. Add `--json` for timing, measured paths and caveats. The folders contain relative links to shared originals. Copy a clip before editing it.

On the authoring Mac, open `assets/Animations/index.html` or filter `assets/Animations/Catalog.json` by name, collection and rig before importing a new move. Source models and download checksums live in `assets/Models/`. These local directories are ignored by Git and excluded from web builds. Promote only the selected, rig-compatible clips through the existing library and pack pipeline. Keep the originals out of the boot packs.
