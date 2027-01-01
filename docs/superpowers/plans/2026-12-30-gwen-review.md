# Spider-Gwen Source Review Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Produce one chaptered video of the 26 original source entries so the user can assign each a combat tier or cut it later.

**Architecture:** Read the supplied GLB directly and freeze a source-order index before grouping takes. A standalone Godot script samples the original rig, and a Python encoder adds labels, chapters and attribution. All generated media stays outside the game.

**Tech Stack:** Godot 4.7 GLTFDocument, Python 3.10+, Pillow, PyAV and FFmpeg.

**Spec:** [Spider-Gwen source review](../specs/2026-12-30-gwen-review.md)

## Global Constraints

- Preserve all 26 GLB entries, including similar takes, camera variants, the static pose and clips previously cut from gameplay.
- Keep source, review output and gameplay separate. Leave the combat banks, controls, build, earlier review and source GLB unchanged.
- Show one take at a time. Assign G01–G26 by original file order before sorting into chapters. Keep the source name and Motion Studio ID visible. Leave Light, Medium, Heavy and Cut unassigned until the user reviews the video.
- Use 1920 × 1080 at 30 fps, with synchronized front three-quarter and side views, full 1× playback and a 0.5× replay. Hold the static pose for three seconds. Include the last sample of every take. Preserve root travel and native timing.
- Deliver one silent video at `~/Movies/Spider-Gwen Review/Spider-Gwen - All 26 Takes.mp4`. Keep intermediate renders and the review index private to that directory. Do not overwrite an earlier video.

## Review Focus

- An incorrect export with the same filename must fail the source identity check.
- Duplicate-looking takes and camera suffixes must retain separate, stable IDs.
- G04 has one time sample. Render it once and hold it for 90 frames.
- Extreme root motion, temporary props and alternate head meshes must remain faithful to the original rig in both views.
- The long G21 recovery and the final frames of each replay must survive encoding.

---

## Files and chapters

Keep review tools under `tools/gwen_review/`. Use `OUT="$HOME/Movies/Spider-Gwen Review"`, `SRC="$PWD/combat-clips/spider-gwen-across-the-spider-verse.glb"` and `GODOT` pointing at Godot 4.7. Run from the repository root. Stage only the named review files if committing.

| Chapter | Source IDs in playback order |
| --- | --- |
| Attacks | G01–G03 |
| Skills | G09–G19, G21 |
| Movement and stances | G05, G08, G25, G26 |
| Reactions | G07, G23, G06 |
| Camera variants and pose | G20, G22, G24, G04 |

### Task 1: Source inventory

**Files:** Create `tools/gwen_review/index.py` and `tools/gwen_review/test_index.py`.

**Interfaces:** `inventory(source: Path) -> list[dict]` writes `$OUT/work/index.json` through the CLI. Each row has `id, source_index, source_name, studio_id, chapter, seconds, decision`. Use zero-based source indices and null decisions.

- [ ] **1.** Write `test_identity` rejecting a wrong URL or digest and `test_inventory` requiring 26 distinct rows, G04 at zero seconds, separate G19 and G20, and G21 at 287/30 seconds within 0.001 s.
- [ ] **2.** Run `python3 -m unittest discover -s tools/gwen_review -p test_index.py`. Expect the missing inventory implementation to fail.
- [ ] **3.** Implement the reader using the GLB JSON chunk and sampler bounds. Verify SHA-256 `e307bfb2fc46834b34606a2d0272acdd33285205875d83aa6d2d0475bf0f385e` and the exact spec URL. Use the verified [Motion Studio](https://smv2-motion-studio.v1shay.chatgpt.site/?suit=homecoming#N3866) mapping N3866–N3891 in file order. Use the GLB sample time for G04. Keep every row.
- [ ] **4.** Repeat the tests and run `python3 tools/gwen_review/index.py "$SRC" "$OUT"`. Expect 26 rows across five chapters.
- [ ] **5.** Commit the index and its test with `git add tools/gwen_review/{index,test_index}.py && git commit -m "Index all supplied Gwen takes for isolated review"`.

### Task 2: Rig playback

**Files:** Create `tools/gwen_review/render.gd` and `tools/gwen_review/test_render.py`.

**Interfaces:** `render_take(row: Dictionary, root: Node3D, output: String) -> void` consumes Task 1 rows and writes synchronized angle pairs to `$OUT/work/Gnn/%05d.png` with sample times and projected mesh bounds in `$OUT/work/Gnn/trace.json`.

- [ ] **1.** Write `test_native_samples` requiring both endpoints, 60 Hz sampling, one pose for G04 and 575 samples for G21. Write `test_framing` requiring both views to contain the visible rig with 5% margins and no invalid transforms.
- [ ] **2.** Run `python3 tools/gwen_review/test_render.py "$OUT"`. Expect missing traces.
- [ ] **3.** Load a fresh scene per take with GLTFDocument. Bind by source index, checking names after import normalization. Disable trimming, looping and automatic resets. Sample the final key explicitly. If the importer skips the static pose, use the GLB's exact single-sample transforms. Stop on any unresolved track.
- [ ] **4.** Fit two orthographic views to the visible skinned geometry over the whole take. Preserve animated visibility, textures and root displacement. Render to two 960 × 824 viewports on a neutral stage. The three camera-labeled entries are rig takes. The GLB contains no camera nodes.
- [ ] **5.** Run `"$GODOT" --path game --script "$PWD/tools/gwen_review/render.gd" --rendering-method mobile --disable-vsync --audio-driver Dummy -- "$SRC" "$OUT"`. Repeat the tests. Inspect both angles at the start, peak and end of each take for clipping, doubled heads, props and rig resets.
- [ ] **6.** Commit with `git add tools/gwen_review/render.gd tools/gwen_review/test_render.py && git commit -m "Render complete source takes on the supplied rig"`.

### Task 3: Assemble and verify the review

**Files:** Create `tools/gwen_review/film.py` and `tools/gwen_review/test_film.py`.

**Interfaces:** `encode(output: Path) -> Path` reads the index and traces, writes a temporary MP4 and publishes the verified file at the spec path.

- [ ] **1.** Write `test_coverage` requiring the five ordered chapter groups, every ID exactly once per segment, 25 replays, the 90-frame pose and three seconds of credits. Write `test_endpoints` comparing the last decoded image of each pass to the rendered last sample with mean absolute RGB error below 8/255 over the picture area.
- [ ] **2.** Run `python3 tools/gwen_review/test_film.py "$OUT"`. Expect missing output.
- [ ] **3.** Implement the 30 fps H.264 yuv420p edit. Play every second sample at 1× and every sample at 0.5×, appending the final sample if skipped. Label each pass with ID, original take suffix, Studio ID, chapter and speed. Include chapter markers, one keyframe per entry and the spec credits naming framing, labels and replay speed changes.
- [ ] **4.** Run `python3 tools/gwen_review/film.py "$OUT"`, repeat the tests and decode the entire MP4 with FFmpeg. Expect zero decode errors, all 26 entries and five chapters. Check chapter jumps and verify the GLB digest and gameplay diff match their pre-run state.
- [ ] **5.** Commit with `git add tools/gwen_review/{film,test_film}.py && git commit -m "Assemble and verify the chaptered Gwen review"`. Deliver the MP4 link with chapter times and wait for the user's tier choices.
