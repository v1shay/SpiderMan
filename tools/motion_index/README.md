# Non-Mixamo motion atlas · spiderCDN animations-v2

Open **index.html** inside **Animations/By micro motion/Non-Mixamo**. The folders contain relative symbolic links. Editing a link changes the original. Copy a clip elsewhere before editing. Keep the authoring archive separate from game exports.

The view covers all 6,108 moving exports in 2,792 groups, plus 148 separately indexed poses. The original [V2 catalog](https://github.com/v1shay/spiderCDN/releases/tag/animations-v2) and every indexed SHA-256 were checked. A retarget or alternate export is a separate entry. The N-number is the zero-based row in the V2 Non-Mixamo catalog, excluding its header.

## Finding a move

* **Folder** shows all clips in the same precise group. Try Evasion → Dodge → Left, then choose an upright step, airborne evade, roll or inverted rotation. Directions describe the actor. Nothing in these tracks proves which way an incoming attack came from.
* **Family** finds clips with closely matching bodies and travel across categories. **Similar** shows eight neighbors in order of distance, even if none is a close match. Lower is closer. **Sequence** finds possible phases or combo steps by rig and source stem. It cannot establish timing or transition compatibility.
* For instance, N0555, N0556 and N0557 are successive numbered attacks with different leg paths. N0560 lifts the left foot high before driving it down. Search the sequence before choosing a single take.
* **Catalog.csv** contains original paths relative to Animations, hashes, inspection method, caveats, selected stroke, motion measurements and links to other IDs. The compressed JSON Lines index adds per-limb alternatives, numeric distances and joint samples. Group names describe a useful reading of the movement. Keep the V2 name, source context and measurements together when selecting a clip.

## Project tools

Run from the directory containing motion.py using Python 3.10 or newer. The query and installer require only the standard library.

```sh
python3 motion.py 'Evasion/Dodge/Left' --groups
python3 motion.py 'Leg strikes/Downward' --json
python3 motion.py --sequence N0555
python3 motion.py --near N0560
python3 motion.py --family N0555
python3 motion.py --poses 'Death'
python3 motion.py --install "/path/to/Animations"
```

The installer verifies the 6,256 source files before finalizing the new view. It refuses to replace an existing view. The index stores the completed review and works without the assets. Restoring the links requires the original V2 tree. No model downloads are needed to rebuild the links.

## What was checked

Godot 4.7.2 decoded the 6,255 individual .res files. Transform tracks were sampled across each clip at about 30 Hz with 9–301 time points, including endpoints. The 327,718 time points were reconstructed using source skeleton hierarchies and rest transforms, with rest-relative handling for the converted Venom library. Blender 4.5.7 was used to check all 560 curves of the remaining action. Its strip uses the matching Godot take. Major joint positions were measured on every clip. Static samples are separate from moving entries.

Every moving entry received a track check and individual visual review in batches of static skeleton contact sheets. The sheets used four or five poses per entry. For 2,331 closely related variants the catalog also names the representative compared within a complete-linkage group of maximum distance 0.095. Mechanical kits were checked as chains. The Blender action shares a body reconstruction with its corresponding Godot take. Earlier V2 review comments are preserved separately. A contact sheet cannot reveal everything visible in full playback. 976 entries have additional observations. Likely kicks were compared in frontal and side projections at extension. Four Venom entries N5073–N5076 have invalid auxiliary Motion rotations. The affected channel was excluded and the original resources preserved. Large per-frame discontinuities have sample diagnostics. They can reflect resets, hidden poses or animation cuts.

## Reading the measurements

* The normalized reference length is the distance from mean ankle to head in the rest pose. Axes are anatomical left, up and forward in the rig rest frame. Travel measures net hip displacement, including posture change. In-place exports can still depict directional steps. Named direction and measured travel are separate. A camera, game code or a parent outside the skeleton can move the actor independently.
* The browser centers the hips. Its nine snapshots follow cumulative joint movement, with uniform fallback for holds. The angles are projections. Stretching beyond the encoded range can clip. In JSON, strip is base64 of 9 × 14 × 3 unsigned bytes, decoded as (value − 128) / 96. Joint order is pelvis, head, then left and right shoulders, elbows, hands, hips, knees and feet. Mechanical kits have four chains instead of human joints.
* Turn buckets use shoulder-axis sweep. Pose buckets use head, knee and foot height. These are approximate, especially for extreme proportions. Per-limb events rank smoothed hip-relative strokes by displacement, extension and speed. The general focus is the highest scoring event. It may be preparation or follow-through. Selected kicks and punches use a separately chosen stroke. Kicks use the same-side hip as the origin. Height is the end of that stroke relative to the hip. Times are seconds. Neither hitboxes, target location, gameplay damage nor unseen projectiles can be recovered from these files.
* Families use complete linkage on 13 time-normalized poses, with joint coordinates clipped to one reference length and a bounded hip-travel term weighted by 0.42. Distance is RMS vector error. F groups use 0.065 and broader C groups use 0.12. Similarity does not guarantee identical actions or interchangeable rigs. Inspect duration, effectors, start and end poses, and track paths before importing. Nearly identical retargets share a family even across folders.
* Top tracks record maximum sampled change since frame zero, track path suffix and Godot transform type (1 translation, 2 rotation in radians, 3 scale). The Blender record uses curve range, path and component. Mixed units are diagnostic only. Short-lived finger, prop or facial changes can be missed by body grouping. Numeric power IDs alone do not identify a fictional ability.
