# Rooftop fighting system

This guide covers the playable hero and Henry squad on `final-fighting-system-fully-updated`. See the [quick guide](COMBAT-MASTERY.md) for a short practice route. To start the game, see [Run locally](README.md#run-locally).

[Controls](#controls) · [Opening movement](#opening-movement-and-arm-dash) · [R timing](#r-timing-and-damage) · [Combo inputs](#combos-and-position) · [Moving web shots](#t-while-moving) · [Dodges and ultimate](#dodging-and-arm-volley) · [Hero clips](#hero-animation-list) · [Enemy behavior](#how-henry-fights) · [Henry clips](#henry-animation-list) · [Verification](#verification)

**Try this first.** Press Enter at the locker, follow the aqua Combat Training marker and use **5** to select one opponent. Aim until the dot turns aqua. Hold **T** for about a third of a second, release it, then hold **R** for 200 ms and release. A light opponent comes to you. A heavy pulls you in. Try **2** to switch weights.

## Controls

| Input | Action |
|---|---|
| Hold Q or Shift + left mouse | Swing into a kick on the training deck. Hold left mouse on open space and steer the swing into an opponent for an automatic kick. |
| Perfect directional dodge | Automatically counter the same attacker if still in reach. |
| Strike a nearby opponent with broken structure and 50 Focus | Automatically attempt a contextual finisher. |
| Space | Jump, or use the optional 720 ms fallback if a launch could not follow automatically. Press again in free flight for Arm Dash when ready. |
| R down, then release | Choose power by elapsed time. Includes kicks, automatic wrist webs and linked Full attacks. Watch the label and charge ring under the reticle. |
| W, A, D or S then R | Hold W or press a direction within 250 ms before R while facing an opponent. The direction is remembered through the charge. In the air W and S select rise and dive. On a light line A/D throw and S slams. |
| W W, A A, S S or D D | Press, release and press the same direction again within 250 ms to dodge. |
| Tap T or click an enemy | Fire from the extended wrist. Tap again to grapple. Gold WEBBED means one bonus remains. Aqua means it was spent. |
| F in a free jump near debris | Use the next of seven throws on a crate or rock. |
| F over a marked prop or rifle | Catch and throw with one press. |
| Hold T or an aimed click for at least 220 ms | Release to reel into a Light strike. Charge R before the strike begins to choose a different attack. |
| Double Space or hold Y and release | On the training roof, home in with an arm dash or slingshot. |
| Grounded U | 360° arm volley when surrounded with arms equipped. The HUD shows its remaining cooldown. |
| 1 / 2 | Toggle Easy and Hard / swap which opponents are heavy. |
| 3 / 4 / 5 | Reset the encounter and meters / toggle hitboxes and AI decisions / cycle the crew from one to four. |

Training activates within 54 m of the roof at `(-3174, 56.82, -3344)` once the floors have loaded. It clears beyond 80 m. Two enemies spawn by default. Use the [fall opening](http://127.0.0.1:8898/?native=1&fps=auto&intro=fall), turn a little right, and swing toward the marker. The combat camera shifts over the shoulder. Enemy labels show weight, health, marks, restraint and damage. Key 4 shows animated hitboxes in red for head, gold for torso, aqua for arms and blue for legs.

Ordinary swings, jumps, running and falls can carry attacks. Wall runs, ledge actions, rails, traversal pulls and zips, pole work, slingshots, thread gaps, wings, vehicle carries and several special tricks reserve the body. Menus, hit reactions, suit changes and leaving the arena can interrupt combat. City movement uses the existing traversal solver.

## Opening movement and Arm Dash

The first close exchange with a crew softens swings and ground jumps. Within 15 m, landing or taking a hit starts the opening immediately. An alerted opponent with clear sight and recent awareness can also start it when you are grounded or have spent 250 ms within range below 12 m/s. Flying past a loaded roof at speed alone leaves traversal unchanged.

- The first two successful web catches keep **20% and 40% of added propulsion**. Incoming momentum still matters. Missed casts, pre-existing lines and pole catches do not count toward the two releases.
- Ground jumps keep 60% of launch lift and 45% of the change in horizontal velocity. Hold Space for 680 ms to reach full jump charge.
- Full movement returns on the second assisted release, when no opponent is alive or when all are farther than 22 m. There is no eight-second timeout. Real support ahead eases outward motion near the lip on the first swing. On the second, steer out for at least 200 ms near the edge to escape. You can leave at any time. A menu suspends the opening. Losing sight briefly or breaking a combo cannot renew it. A fresh crew gets a fresh opening.

The [measured deck](game/combat/training_roof.gd) excludes updraft launches, continuing draft forces, wing thermal lift and vent columns. The exclusion applies before the encounter, during combat and after crew clear. Nearby roofs retain their own vents.

**Held swing.** In mixed combat, holding left mouse or Q over the training deck can transfer a city swing into a kick. To start a kick on foot or in the air, use Q or Shift + left mouse. Hold left mouse over open space to swing from the deck. If no higher anchor is available, a visible wall or roof edge at least 2.65 m above the chest can support takeoff. An aqua reticle or a live web follow-up routes the click through T, including the 220 ms threshold and second press. A regular deck swing can turn into a kick after 80 ms on the line. Keep the button down and steer toward an opponent. The assist can catch an opponent up to 5.6 m to either side of your path. Forward reach grows with speed from 8.75 to 19.25 m. Cover still blocks the kick, and movement continues through the wrist cast. A target behind the swing cannot trigger it. For Q or Shift-click, the closest visible, upright, unrestrained opponent under 28 m wins regardless of aim. A manual web, other attack or reserved movement takes priority. H16, H18 and H20 rotate by recent use. The line tracks the moving chest during the cast and follows the struck bone after attachment. Travel follows the fitted kick timing. A blocked line or path stops the approach, and only a foot or shin sweep can land the kick. Release and press again to attack again.

**Rooftop charges.** During a live encounter on the deck, double-tap Space to dash or hold Y on the ground for at least 240 ms and release. Full slingshot power takes 1.58 seconds. Face an exposed fighter. The charge tracks the target, lifts before striking down at close range and travels low over longer gaps. Cover, lost support and the edge of the deck limit travel. The first real body contact ends the charge. Landing or holding a swing for 120 ms recharges Arm Dash. Ordinary city launches keep their traversal physics.

Arm Dash deals **42** base damage with 12 m/s horizontal push and 3 m/s lift before resistance. A head hit deals 63. Slingshot deals 30–50 base damage depending on charge.

## R timing and damage

| Release after | Tier | Stamina | Base damage | Speed | Min. recovery | Neutral ground sources |
|---|---|---:|---|---|---|---:|
| 0–119 ms | Light | 5 | 9–12 | 0.8814× | 180 ms | 20 |
| 120–299 ms | Medium | 10 | 17–24 | 0.819× | 240 ms | 13 |
| 300–499 ms | Heavy | 18 | 32–49 | 0.78× | 320 ms | 12 |
| 500 ms and up | Full | 18 | 125% of opener base across the route | 0.741× opener | 380 ms | Linked |

Power rises within medium and heavy, and stops increasing at 500 ms. Each move has a weight from 12 to 32. That weight sets its position within the tier's damage range. The stamina meter holds 100, starts refilling after 550 ms and recovers 25 per second. A miss still costs stamina. Insufficient stamina flashes LOW STAMINA. Web shots, dodges, traversal and the arm volley use no melee stamina.

Charge uses elapsed key time, including hitstop. One released R waits through a strike. Outside that action it has **300 ms of unfrozen combat time**. An active shot, line or reel renews that wait. Starting the strike spends stamina once. Interruption clears the queue.

R, T and automatic follow-ups wait for the fitted attack to finish. A damaging final beat can skip the extra recovery lockout. A miss or fully learned hit requires full recovery. A legal dodge can still cancel a chain. A move that deals no damage leaves a 450 ms counter opportunity. Hits link for 1.15 seconds. Standing still between them plays Stance.

- **Approach.** Easy can select a target within 3.4 m on the ground or 4 m in the air. Hard uses 2.8 m and a narrower facing test. The game remembers the target at the start of a charge and the camera aim at release. It checks range and line of sight when the strike starts. All charge tiers can turn into a strike and step toward it. The step budget is 2.25 m on Easy or a line and 1.45 m on Hard, shared by all hits. It accounts for the active limb's sideways offset, slides against solid geometry and stops when the opponent slips out of the attack direction.
- **Spacing.** Relative body sweeps block crossings and preserve lateral movement. During melee the animated torso also checks the opponent’s chest, hips and head. A synchronized grip or scripted crossing can move past its own partner.
- **Limb contact.** Each ordinary blow sweeps its actual hand or foot, then its forearm or shin, against eleven capsules on Henry's animated body. The window starts 35 ms before the authored contact and ends up to 75 ms after it. Closely spaced blows transfer to the next limb sooner. The early window favors the intended height over the guard. City geometry blocks contact. Each blow can hit one opponent once, including an opponent who steps in front. A directional grapple or aerial wire strike can hit only its tethered opponent.
- **Damage.** Multiply base by 1.5 for head, 1 for body, 0.8 for arm or 0.85 for leg. Add a separate closing-speed bonus of up to 60% of base at 36 m/s. Add 18 once for a primed web. Apply that opponent's repeat multiplier last. A damaging blow triggers a short freeze, an impact star, camera shake and a reaction. The HUD counts landed blows and their damage.
- **Multi-hit balance.** Divide 125% of the move's base across its authored contacts and round per blow. Each can miss or hit a different zone. Early hits give a light reaction, small push and 30 ms freeze. The last blow supplies the listed finish. Missing a beat never awards its damage. One input costs stamina once and teaches each affected enemy once.

## Combos and position

The ordinary pool contains **65 named moves from 57 body motions**. Eleven moves have two or three contacts. Two equipped patterns reuse existing body motions. Three contextual web strikes and one dodge counter have separate performances. A mirrored strike, another suit, a different cut or a new charge speed can change the look without adding a source.

### Choosing a strike

[Catalog](game/combat/catalog.gd) owns 23 Light names from 19 takes, 22 Medium names from 19 takes and 20 Heavy names from 19 takes. Each source belongs to one standalone tier. Full draws a sequence. Explicit airborne and tether actions, counters, linked steps and equipped contacts can cross those boundaries. The [inventory](tasks/rooftop-animations.md#attack-inventory) lists exceptions and measured cycles.

Each suit caches contact limbs, reach, timing, start and end poses, limb speeds, planted feet, displacement and hip rotation from the existing fitted clips. The first contact must fit the situation. Floor requirements, an occupied swing hand, projected height, approach, lunge clearance and sight can remove a candidate. Among unused compatible sources, linked attacks favor the requested branch, then match the planted foot, direction of travel and limb positions. Recent history breaks ties. It can rotate through alternate cuts. Every actual hit still requires a live sweep.

Close (through 1.75 m), mid (through 2.7 m) and far share standing rotation. Ground W requests a fitted launcher below Full, A/D pick sides and S favors displacement. The controller predicts whether a falling opponent will still be high, catchable or down. When a requested direction has no legal move, it can use another suitable strike in the same tier.

### Automatic melee webs

A free wrist can cast on the first R at any tier. [MeleeWeb](game/combat/melee_web.gd) schedules four opportunities in each five R-led starts and carries missed opportunities forward. Eligibility depends on the situation. It owns up to two strands, never a T mark, manual cooldown or swing anchor. Flight checks intervening bodies, live limbs and cover. An attachment can fail after release. A clear punch or kick can still land.

Automatic casts bow away from the shoulder where there is space. A short-lived patch follows the actual joint hit. On a confirmed assist the caption adds **+ WEB** and the technique name. Ordinary lines stay visible through hitstop and retract for up to 140 ms of combat time without exerting any more force. Canceling the move clears both the line and its patch. A manual T mark has its own lifetime.

- **Chest zip punch and reel kick.** A short pull closes the gap. An aimed grounded zip can reach 12 m. The player moves by collision sweeps up to 27 m/s toward 1.25 m separation. The opener winds up during the zip and waits for arrival before contact. Hard has a narrower forward lane. T keeps the precise reticle selection.
- **Web trip and wrist interrupt.** A sweep can snag a moving foot. Catch an attacking wrist during windup to interrupt it. A disarmed opponent loses the rifle, lock and stock attack and can still chase.
- **Pendulum kick and orbit strike.** A real overhead point within 12 m or an existing swing line supports an arc. A clear lateral path allows an orbit behind a target.
- **Double pull and twin-line drive.** Two wrists pull separate bodies toward each other or drive a single-contact heavy attack. A confirmed double pull deals 18 damage to each opponent on collision. A blocked line or interrupted pull gives no collision damage.
- **Launch and drag and wall restraint.** Pull a launched opponent downward for a floor bounce or press a standing one into a real wall. Wall contact under tension triggers a two-second restraint. A nearby crate or rock can also anchor a restraint. Floor pins require a repeat target. Double pulls and restraints each alternate one and two R starts between opportunities, down from three.
- **Crossing and shoulder pull.** On a close, linked Light or Medium, release movement and tap R. Every eligible link with a clear, supported lane lets the hero slide under the lifted target and turn into a palm strike. A further neutral R can reel the target over the shoulder. Against a heavy, the hero takes an outside path into a kick. [WebExchange](game/combat/web_exchange.gd) uses existing slide, cartwheel, catch, throw and strike clips.
- **Circle throw.** In a group a light opponent can swing around the player. The body and taut line sweep through bystanders, each for 14 damage at most once per swing. Walls, missing support and incoming hits can prevent completion.

Three original attacks supplement the ordinary rotation. **Silk hook** uses the free wrist on a neutral grounded Light. **Web vault** can enter from a neutral Medium above an opponent or during a swing. It can use an overhead anchor or a direct reel. **Sling strike** rotates with Drive on compatible left-wrist T–R tethers below Full. The [motion record](game/combat/SOURCES.txt) lists the joints, release frames and sources.

### Aerial and line attacks

At close range, tap W + R. A second W with R within 80 ms also requests a launcher, even if the forward dodge just started. A successful launch takes both fighters up when clear. Space is a fallback for 720 ms when a surviving target is still in reach and the player has room to rise. Space in free flight still uses Arm Dash.

Neutral R taps sustain pursuit on contact. Recovery length determines how long both fighters get reduced gravity before the next strike. A wrist reel closes gaps. Aim toward a different opponent and tap R to switch between a standing and airborne target with a web zip. S + R can drive a pursued target into the floor for one bounce. The chain can end on a miss, a counter, a lost line or a finisher. Outside the quick taps, a Medium can catch a descending light opponent. A/D redirect, S drives down and neutral throws forward.

| Situation | Input | Fresh contact on a light opponent |
|---|---|---|
| Airborne without a combat line | W then R | Rise launches 1.8 m/s forward and 8.2 up. Your upward speed reaches at least 6 m/s. |
| Airborne without a combat line | S then R | Dive drives 4 m/s forward and 8 down. You rebound at least 3.4 m/s upward. |
| Attached to a light opponent | A or D then R | Throw 10 m/s left or right relative to the strike heading and 4 up. |
| Attached to a light opponent | S then R | Slam 5 m/s forward and 10 down. |

On a **heavy** line, release neutral R airborne to zip in for a wire strike, even if you land during the reel. A hit subtracts 4 m/s along the strike heading and gives at least 4.5 m/s upward speed. A direction keeps the normal heavy zip. Neutral and W on a light line keep the ordinary pull.

Airborne strikes and their linked follow-ups use the twelve fitted cuts in `Catalog.AIRBORNE`. T–R uses Swinging fist in the air. Standing finishers wait for grounded combat. W chooses a lower or higher limb path according to target height. A miss costs stamina and gives no lift. Special impulses and rebounds require a damaging final beat with at least 80% effectiveness. A restrained target cannot provide the rebound. Heavy resistance, learned reactions and the existing rule that lifts an already falling enemy can change the result.

For throws, slams and aerial zips, keep the same living, marked, unrestrained opponent in sight through impact. Breaking the line, changing weight during the reel or losing the target cancels the grapple. The web's initial hit still counts. There is no automatic damage on arrival.

If an obstacle keeps a target out of striking range, the reel times out after 2.6 seconds for a light opponent or 2.4 seconds for a heavy. The queued R clears without spending stamina. A light opponent within 1.45 m stays vulnerable to a throw already in progress.

### Equipped arms

Face an upright opponent within 1.75 m on level ground and charge neutral R. With a ready kit, the arms rise from 150 to 300 ms, then hold. Grapples use a separate grip. Raising, holding, gripping and folding cause no damage.

Stay grounded through release and acceptance with no active line or movement input. A loading kit leaves ordinary R available.

- **Light and Medium** have separate rotations. Every third fresh Light opener uses I16 or I17. Two of every three eligible Medium starts use I16, I17 or I18. Linked Light attacks keep their existing routes.
- **Heavy and Full** share twelve eligible starts. Iron attacks occupy 1, 3, 6, 7, 9, 10 and 11. **Arm cross** and **Arm smash** alternate on 2 and 5. A Full can reserve one after its opener. If it would immediately repeat a body motion, the pattern stays due until it deploys. Starts 4, 8 and 12 stay open for ordinary attacks.
- **Vaulting arm slam (I22)** and **Diving arm slam (I28)** take turns when their shared motion comes up. Playing either one moves both to the back of the rotation.

The [four tips](tasks/rooftop-animations.md#equipped-arm-patterns) share one hit per contact beat. Arm cross and Arm smash have one beat each. [Iron attacks](tasks/five-rig-playtest.md#iron-spider) can have several. Each sweeps a 0.12 m sphere through the normal contact window. Only a visible, equipped kit can land that hit. Removing the kit or interrupting the attack cancels the sweep. The usual charge, hit zone, mark and learning rules apply.

### Linking three attacks

Release **Full** after 500 ms with a reachable target to open a two- or three-step route. Full spends 18 stamina once. Its total base damage is 125% of the opener at full charge, divided across planned contacts. Early beats take the remainder. A missed beat loses its share. Follow-ups play at their home speeds. A whiff without a target has no continuation.

A neutral Full on the ground favors three standing strikes when a group is available. After a clean final beat, it favors a new standing opponent within 8 m on the same level. Steering can override that choice. Beyond 1.85 m a short wrist zip carries the next windup across supported ground. A broken line, a dodge or a fresh command can stop the transfer. Each multi-hit take finishes before switching, even after a lethal first beat. Tethers, reserved arm patterns and launches keep their own requirements.

Ordinary R earns an extension after two clean contacts if the second is timed, varied or follows a perfect dodge. Otherwise it needs three. A clean contact is a damaging final beat at 80% effectiveness or better. The next release is precise from 90 ms before to 120 ms after impact on the unfrozen clock. The link stays open for 1.15 seconds. Automatic steps share one extra Light damage budget, cost no further stamina and cannot earn another extension.

| Example route | Condition |
|---|---|
| Cross → Body one-two → Haymaker | Standing, including a chest zip approach |
| Lead snap → Uppercut → Flip kick | Standing or after a zip, with a reachable aerial contact |
| Long cross → Side kick → Palm slam | Chest zip and knockdown |
| Body one-two → Side kick → Palm slam | Downed target for the last attack |
| Cross jab → Double hook → Turning heel | Standing side attack |
| Leg sweep → Palm slam | Moving target caught with a trip |
| Cross or Lead snap → Arm cross or Arm smash | Close, neutral Full with the next arm pattern due |

[Sequence](game/combat/sequence.gd) rechecks state, sight and reach. Steer at a link to select a new opponent. Camera aim and the previous target provide fallbacks. A committed throw keeps its victim. A buffered input takes priority. A jump, a new swing, an evade, an incoming hit or a menu can interrupt. Lost contacts never carry over into the next move.

## How a combo plays

For example, aim at an opponent 8 m away on level ground. Release Full. With a clear wrist and path, Cross can start on a chest zip. When the hand connects, the next step can be Body one-two. Each impact tracks a separate hand. Steer toward a second standing enemy before the next link to direct Haymaker at them, or jump to end the route.

The [move table](game/combat/moves.gd) stores first contacts in `TAKES` and additional contacts in `FOLLOW_UPS`. The [training controller](game/combat/training.gd) starts strikes, tracks active limbs, tests their sweeps and applies damage.

## F throws

Mixed combat cycles through F03, GS01, F05, F07, G18, F09 and P20 once each before mirroring the one-handed throws. A successful start advances the same sequence on foot and in the air. An occupied wrist can change the grip or skip G18, which needs both hands.

In a free jump, F first looks for a rock or crate within 12 m of the active wrist or wrists. Even an offscreen object can qualify. G18 pulls it overhead with two webs, releases at frame 48 and completes the motion at frame 72. Starting on the ground keeps the player grounded. Airborne lift resets on landing. A blocked path can interrupt the pull. The Gwen trial keeps G18.

An aqua F above a visible object identifies the current pick within 12 m. Press F once to pull a rock, crate, loose prop or exposed rifle into the free wrist and throw automatically. The [Wield bank](tools/combat/wield.md) has four takes, each playable on either side. Wield releases follow the wrist at 211–263 ms. GS01 adds a sidearm throw, catching at 200 ms and releasing at 367 ms. P20 uses only the portion after the kick, catching at 200 ms and releasing at 400 ms. Aim assist leads a visible enemy near the reticle within 24 m. Flight still checks the swept object against cover and fighters. Outside a combat throw F retains the city interaction.

## T while moving

The dot sits at 50% across and 45% down the screen. The selected name and dot turn aqua. Direct aim wins, with a little preference for keeping the previous target on near ties. Moving fast widens the acceptable miss distance up to a speed of 24 m/s. Both difficulty levels allow 35% more reticle error than the prior build. Hard retains a narrower assist. Above 10.8 m/s a 200 ms grace period keeps a recently highlighted, visible target selectable during a fast pass. A fresh selection takes priority. Targets must be visible and within 46 m.

Press T while the target is highlighted. The shot remembers that opponent and the body part under the dot, falling back to the chest when assist selected the target. During windup and flight it follows that part. A tap leaves the wrist at its actual launch position, so moving the camera or hero afterward does not drag the shot into another lane. A closer body can intercept it and geometry can stop it. An unaimed miss follows the original camera ray. Flight uses 125 m/s, clamped to 30–384 ms, with 650 ms between releases.

On impact T deals 5 base damage scaled by zone, interrupts the opponent and leaves a five-second mark on the near surface of the struck bone capsule. The web expands and settles with that part. The first damaging R contact or Arm Dash spends its +18 bonus. The mark can remain visible after the bonus is spent.

- Tap for less than 220 ms within 3 m for a 6 m/s flat push away from your position at wrist release. Distance is measured in 3D to the actual opponent at impact. A longer hold or a more distant shot pushes at 5 m/s along the horizontal shot direction. Heavies take half and restrained opponents stay put.
- If the shot lands before key-up, the game can adjust the push on release, including during hitstop. This adds no second hit or mark. Committing to the reel takes priority.
- A second T in flight queues one reel. A tapped shot leaves a 1.6-second chance to reconnect to the actual marked target, including during shot cooldown. Hold T for at least 220 ms and release to reel and queue one Light strike if stamina allows. This also works when T comes up during flight or hitstop. Cover, a break beyond 48 m, expiry, a dodge or interruption can cut it.
- T again pulls a light enemy toward you at up to 26 m/s. A heavy pulls you toward him at up to 27 m/s. A plain reel stuns on arrival. A manual R can replace the automatic strike before windup. The [selected follow-up](#aerial-and-line-attacks) starts during the last 340 ms of estimated travel. Contact still requires physical reach.
- Ground shots use Twip. Falling shots reflect it. Rising casts use `venom_zip_cast_quick` from the prepared WireAttack motion. High targets use `zip_cast_over`. Those special casts release at 84% of their clip and use the farther-reaching wrist. Yank draws the arm back.

**Manual branches.** T–R strikes, T–T–R reels into a catch and R–R–T requests a nearby sweep. R–T–R uses an uppercut below 120 ms or a swing kick from 120 ms. Full can extend the kick. A held R keeps the committed reel target through arrival. Missing or losing that target clears the follow-up. A fresh R after the sweep is earned can replace it before it starts.

## Dodging and arm volley

Watch the fading cue at the attacker. A melee sweep through your current or departure position at 50–260 ms into a dodge earns one perfect evade. At the planted exit, Slip counter or Cartwheel kick follows automatically if the same attacker is still reachable. A queued R lets the counter land first. Cover or a lost target can prevent it. Bullets grant no counter. During a surviving get-up, R in the final 200 ms can sweep an approaching opponent. Dodge into a wall to rebound toward an exposed opponent within 6 m.

**Focus and finishers.** A perfect dodge earns 20 Focus. A precise link earns 15, a changed direction or tier after a clean hit earns 20, and a clean approach at 8 m/s earns 5. Focus caps at 100. Only the manual action earns credit. Structure starts at 60 or 90 for a heavy. Light, Medium, Heavy and Full reduce it by 12, 18, 28 and 28. A perfect dodge removes 25. Broken structure lasts 2.5 seconds.

A confirmed final strike can automatically reserve its victim once per structure break. The victim must remain visible and within 2.5 m, and you need 50 Focus. Changing targets, steering away or using another action can cancel the attempt. An R charge against the same opponent yields to the finisher. Context favors wall restraint, disarm, collision, reversal, guard break or takedown. Heavy opponents and the Inverted finish takedown need two contacts. Only the last confirmed hit spends Focus. The swing controls above remain available.

**Cinematic timing.** Combat uses a 0.78× base rate before tier adjustments. Perfect dodges and launches ease down to 0.25× over a 650 ms effect. Major impacts reach 0.18× over 900 ms. Confirmed finishers can override the shared 2.5 s cooldown and reach 0.10× over 1.2 s. These durations include the ramps in and out. Heavy impacts add a low sound and camera shake. The camera checks clearance and both fighters before reframing. Dodges and ordinary guard breaks keep the normal angle. City simulation and key thresholds keep their usual clocks.

**Reactions.** The [reaction map](game/combat/reactions.gd) selects fitted responses by the actual attack, beat and recipient in both directions. A third fighter can break a paired action by hitting either participant. The new injury then takes priority. The [source audit](tools/combat/reaction_pairs.json) distinguishes these local responses from unverified Studio candidates.

A single direction still moves. A second press on the ground starts a camera-relative dodge when the hero is free. The warning helps time it, and you can dodge before the warning. The hero evades bullets and melee from 50 ms up to 320 ms into the animation. Startup and recovery are exposed. Obstacles and missing floor limit travel. A grounded dodge can interrupt a melee chain. A committed line, projectile in flight, reel, hit reaction or the arm volley can prevent it.

Paths below start in the [CDN release](https://github.com/v1shay/spiderCDN/releases/tag/animations-v2) under `Animations/`. Row numbers match its `Catalog.csv`. Low spin and Side spring play reflected.

| Keys | Move | Row | Source file | Frames at 30 Hz | Duration before 0.78× | Travel |
|---|---|---:|---|---:|---:|---:|
| W W | Dive roll | 6087 | `Mixamo/FBX/action_adventure_pack/falling_to_roll_bc002eda.fbx` | 1–44 | 0.61 s | 3.2 m |
| W W | Twist flip | 6312 | `Mixamo/FBX/individual_clips/front_twist_flip_191f8a08.fbx` | 10–60 | 0.73 s | 3.6 m |
| A A | Cartwheel | 6163 | `Mixamo/FBX/capoeira_pack/au_2b59978e.fbx` | 20–75 | 0.68 s | 3.0 m |
| A A | Low spin | 6174 | `Mixamo/FBX/capoeira_pack/esquiva_2_011e1efb.fbx` | 12–64 | 0.61 s | 2.5 m |
| S S | Backflip | 6278 | `Mixamo/FBX/free_test_pack/back_flip_to_uppercut_2a090d1b.fbx` | 33–76 | 0.65 s | 2.7 m |
| S S | Back roll | 6173 | `Mixamo/FBX/capoeira_pack/esquiva_1_976be4bc.fbx` | 54–110 | 0.71 s | 2.4 m |
| D D | Side spring | 6186 | `Mixamo/FBX/capoeira_pack/macaco_side_1f323ae3.fbx` | 32–83 | 0.67 s | 3.0 m |
| D D | Duck under | 6176 | `Mixamo/FBX/capoeira_pack/esquiva_4_dae385ae.fbx` | 17–62 | 0.54 s | 2.5 m |

Grounded U triggers **I26, the 360° arm volley**, when the mechanical arms are ready and at least two eligible opponents within 8 m are separated by 75.5° or more. Each target gets six web shots during the 2.24-second volley. Each connected shot deals 8 damage, and a claw sweep can add 8 on contact. A surviving target hit during the volley must still be visible and in range at the end to be wrapped for two seconds. The cooldown lasts 30 seconds. If the requirements fail before the volley starts, U spends no cooldown.

## Hero animation list

See the [Gwen review](tasks/gwen-review.md) for eight situational attacks, jump controls and pose triggers. The table covers 50 attacks from the original bank and eight other actions. See the [15 additional cuts](tasks/rooftop-animations.md#additional-motion-studio-attacks) and [two equipped patterns](tasks/rooftop-animations.md#equipped-arm-patterns) for the rest. The source keys below match [moves.gd](game/combat/moves.gd). Frames use 30 Hz. Durations are before charge speed changes. The ordered impact column names each active limb at its source frame. RH and LH denote hands, RF and LF feet. The final column gives the usual reaction before zone, enemy memory, falling and death rules. The last eight rows cover casts, stance and reactions. The two suit casts and eight dodges are documented above.

| Move | Source key | Frames | Seconds | Contacts or release | Finish |
| --- | --- | --- | --- | --- | --- |
| Cross | `homemade_atk_01` | 0–7 | 0.27 | 3.5 RH | light |
| Jab | `homemade_atk_01` | 6–12 | 0.27 | 9 LH | light |
| Drive | `spot_atk01` | 1–10 | 0.34 | 4.4 RH | light |
| Haymaker | `spot_atk01` | 10–19 | 0.37 | 14.2 LH | heavy |
| Hook | `spot_skill02` | 3–13 | 0.36 | 7.1 RH | heavy |
| Body hook | `spot_skill02` | 52–61 | 0.36 | 56 LH | heavy |
| Uppercut | `Uppercut` | 7–23 | 0.44 | 14 LH | launch |
| Rising kick | `G01` | 0–19 | 0.63 | 11.1 LF | launch |
| Rising blow | `gwen_atk03` | 1–14 | 0.44 | 4.8 LH | launch |
| Flip kick | `gwen_atk03` | 13–31 | 0.59 | 18 RF | down |
| Push kick | `spot_atk02` | 5–24 | 0.67 | 9.3 RF | down |
| Palm slam | `spot_skill03_01` | 6–20 | 0.48 | 11.5 RH | down |
| Sweep | `G13` | 3–18 | 0.46 | 9.4 LF | down |
| Windmill | `G14` | 36–51 | 0.48 | 41.4 RF | down |
| Roundhouse | `Mma_Kick` | 12–61 | 0.76 | 29 RF | heavy |
| Cartwheel kick | `G10` | 2–25 | 0.82 | 6.2 LF | down |
| Swing kick | `spot_skill05_03` | 4–30 | 0.78 | 9 RF | down |
| Axe kick | `homemade_atk_03` | 17–30 | 0.46 | 23.8 LF | down |
| Intercept | `homemade_atk_02` | 7–25 | 0.55 | 10.6 RF | down |
| Low jab | `Lead_Jab_2` | 6–34 | 0.47 | 15 LH | light |
| Long cross | `Cross_Punch` | 22–46 | 0.40 | 34 RH | light |
| Leg sweep | `Leg_Sweep` | 10–56 | 0.71 | 31 RF | down |
| Side kick | `Side_Kick` | 9–51 | 0.66 | 21 RF | down |
| Leaping uppercut | `Surprise_Uppercut` | 22–61 | 0.81 | 34 RH | launch |
| Flying kick | `Flying_Kick` | 6–37 | 0.87 | 13 LF | down |
| Armada | `armada_7e55cfca` | 22–49 | 0.44 | 38 LF | heavy |
| Front thrust | `bencao_0abac5f7` | 9–32 | 0.35 | 19 RF | light |
| Heel thrust | `chapa_2_416d46bc` | 9–41 | 0.50 | 20 RF | heavy |
| Turning heel | `chapa_giratoria_2_074428a8` | 39–70 | 0.51 | 54 RF | down |
| Overhead heel | `chapaeu_de_couro_434ffd55` | 32–65 | 0.51 | 47 LF | down |
| Snap kick | `martelo_2_166a4f86` | 4–39 | 0.59 | 14 LF | light |
| High hammer | `martelo_3_f9c37c0e` | 14–59 | 0.70 | 27 LF | heavy |
| Ground hammer | `martelo_do_chau_b049c5a8` | 21–54 | 0.48 | 34 RF | down |
| Drop hammer | `martelo_do_chau_sem_mao_9440a2db` | 23–55 | 0.49 | 37 RF | down |
| Reverse compass | `meia_lua_de_compasso_back_ff8034f3` | 32–64 | 0.50 | 48 LF | down |
| Compass kick | `meia_lua_de_compasso_c255b604` | 23–51 | 0.48 | 36 RF | heavy |
| Inside crescent | `meia_lua_de_frente_098303b0` | 14–54 | 0.67 | 27 LF | light |
| Toe strike | `pontera_bb97e286` | 8–41 | 0.55 | 20 RF | light |
| Outside crescent | `queshada_1_7280f806` | 51–78 | 0.46 | 64 LF | light |
| Turning crescent | `queshada_2_64a1739f` | 32–60 | 0.43 | 45 LF | heavy |
| Triple wheel | `capoeira_3_58f1b562` | 89–133 | 0.96 | 97 RF → 104 LF → 113 RF | down |
| Body one-two | `Body_Jab_Cross` | 6–32 | 0.54 | 13 LH → 20 RH | light |
| Lead snap | `Lead_Jab_3` | 4–25 | 0.35 | 12 LH | light |
| Gut hook | `Hook` | 19–45 | 0.44 | 30 LH | light |
| Power roundhouse | `Mma_Kick_2` | 9–60 | 0.82 | 22 RF | down |
| Split kicks | `homemade_skill07_02` | 0–20 | 0.59 | 4 RF → 8 LF | heavy |
| Kick and palm | `spot_skill01` | 9–31 | 0.62 | 15 LF → 28 LH | heavy |
| Cross jab | `homemade_atk_01` | 0–12 | 0.40 | 3.5 RH → 9 LH | light |
| Drive hook | `spot_atk01` | 1–19 | 0.50 | 5 RH → 15 LH | heavy |
| Double hook | `spot_skill02` | 2–30 | 0.62 | 7 RH → 19 LH | heavy |
| Twip | `spot_skill02` | 53–56.3 | 0.19 | 56 LH | web |
| Yank | `spot_skill02` | 56.3–52 | 0.26 | — | — |
| Stance | `spot_wait` | 0–35 | 1.17 | — | — |
| Hurt 1 | `spot_hit` | 1–19 | 0.46 | — | — |
| Hurt 2 | `G07` | 1–20 | 0.46 | — | — |
| Hurt heavy | `homemade_hit` | 1–17 | 0.60 | — | — |
| Shot | `homemade_die` | 2–41 | 1.05 | — | — |
| Kip up | `Kip_Up` | 6–52 | 0.85 | — | — |

The [strikes bank](game/combat/strikes.res) contains 24 source takes. Sixteen come from the [spiderCDN animations-v2 release](https://github.com/v1shay/spiderCDN/releases/tag/animations-v2). Append `.fbx` to each hash-suffixed source key. All sixteen live under `Animations/Mixamo/FBX/capoeira_pack/`. Four more come from the existing fight FBXs (`Body_Jab_Cross`, `Lead_Jab_3`, `Hook`, `Mma_Kick_2`). The remaining four are additional clips from the supplied hero models (`gwen_skill01_01`, `homemade_skill07_02`, `homemade_skill03_04`, `spot_skill01`). The FBX takes store their source path and SHA-256. The game loads baked resources locally.

## How Henry fights

The default crew has two enemies. At three, a brawler and a heavy enforcer start unarmed alongside one rifleman. Squad reservations coordinate melee and gunfire. Each henchman has **160 health** and his own perception, movement, weapon, memory and reactions. A heavy is 12% larger, has larger hitboxes, takes half the normal impulse and stays down for 150 ms after a fall versus 350 ms for a light. Both have the same health. Defeated enemies stop intercepting attacks and webs. A fall at a verified outer lip starts a safety cast after a 0.75 m drop. The web arrests the fall in 300 ms and supports a damped swing for five seconds. Defeat counts immediately. If a lip cannot be verified, the original removal threshold remains 4 m below home. A safe landing on the lower slab does not count as a ring-out. Clearing the roof treats bullet wounds, then starts another crew after seven seconds.

| AI state | What the player sees | What changes the decision |
|---|---|---|
| Patrol | Walks between posts, pauses and watches. | Checks about every 120 ms. A 120° patrol cone reaches 38 m with clear sight. Alert opponents look wider. Hearing reaches 5 m, or 14 m when you exceed 6 m/s. Allies within 26 m can share a sighting. |
| Search | Investigates the last known position, pauses and checks nearby points. | A sighting resumes combat. The search timer returns him to patrol after 16 s. Hearing alone can start the timer partway through. |
| Chase | Runs to close the gap or find a firing lane. | Ordinary brawl range starts inside 7 m. The nearest member of a group can close from 15 m. He needs you on the ground at similar height and vulnerable. Losing sight for over five seconds prompts a search. |
| Attack | Circles, steps into range and commits to a melee animation. | Within 2.15 m he chooses a strike by distance. A recent miss or a learned pattern can trigger a fast counter. |
| Shoot | Raises the rifle, leads the target, locks, fires, then moves or reloads. | He checks for allies across the barrel, cover, sight and the squad's firing turn. A long shot can use a kneeling stance. |
| Cover | Runs to shelter, kneels and looks for a shot. | Below 30% health he can retreat once. Being cornered or waiting too long sends him back out. |

**Squad coordination.** One member can own the rifle turn and one the brawl turn. These roles can overlap. Teammates separate within 2.4 m and check a 0.75 m clearance around a firing lane. Other members can flank, search or move to cover. Navigation samples up to 70 cells per tick on a 41 by 41 grid at 1 m spacing, then uses A* over walkable cells away from drops.

**Reading your inputs.** Each Henry remembers the resolved direction, power class and whether a line set up the attack. Arm Dash has a separate entry. Heavy and full share one class. He can read a windup that misses. Changing only the animation does not fool him. Repetition scales damage through 100%, 80%, 60%, 40%, 20% and zero. After the first repeat he can keep fighting through the hit. Further repeats provoke a backstep, a jab counter or a slip. Another input reduces other memories by one step. Each two seconds of quiet removes another step. The HUD shows the multiplier or VARY YOUR STRIKES.

**Rifle.** The raise lasts about 500 ms. Aim tracks predicted movement for at least 950 ms on Easy or 550 ms on Hard. The red beam then locks for 420 or 300 ms respectively. Change course after lock or time a dodge. Spider-Sense tracks rifle danger. Bullets travel at 90 m/s for up to 700 ms, testing city cover and the moving player capsule. Four rounds lead to a 2.9 s reload. A bullet costs 50 health.

**Melee.** At 1.05 m or closer Henry picks Elbow, Headbutt, Gut hook or Haymaker. Through 1.60 m he picks Haymaker, Gut hook, Jab or Rifle butt. Through 2.15 m he picks Front kick or Rifle butt. He avoids immediate repeats. He stops turning for the final 42% of windup, then sweeps the named joint or rifle stock from 60 ms before to 120 ms after the contact time. A strike can land once. Hard uses 78% playback speed and 250–700 ms cooldowns. Easy uses 68.64% speed and 600–1,200 ms cooldowns. A successful jab shortens the next wait to 50 ms.

**Hero survival.** You start with 100 health and recover 12 per second after five quiet seconds. A first bullet caps recovery at 50 until the crew is cleared. A second bullet ends the run. Light and heavy flinches interrupt the current action. A gunshot knocks you down, then Kip up restores control on the ground. In the air you can recover and catch yourself with a swing or another traversal action. A post-shot landing after a drop exceeding 10 m is fatal if you have not caught yourself. The HUD warns you after you fall below the roof. Post-reaction protection lasts 250 ms after flinch, 800 ms after an airborne recovery or 1.1 s after getting up. Death restarts the fight after 2.6 s.

## Henry animation list

The first 18 clips are in [henry_takes.res](game/combat/henry_takes.res). The seven melee rows include nominal contact time, damage and reaction on the hero. The rifle is positioned from the animated grip after the pose updates. The final eleven are in [henry.scn](game/combat/henry.scn). Run is the base practice body's return animation. The combat AI uses Charge when pursuing.

| Clip | Source | Frames | Seconds | Use or impact |
| --- | --- | --- | --- | --- |
| Raise | `Rifle_Down_To_Aim` | 0–20 | 0.55 | Raise rifle |
| Fire | `Firing_Rifle_4` | 0–8 | 0.27 | Standing recoil |
| Kneel aim | `Fire_Rifle` | 0–1 | 1 loop | Crouched aim |
| Kneel fire | `Fire_Rifle` | 0–31 | 0.8 | Crouched recoil |
| Reload | `Reloading` | 0–110 | 2.9 | Back away and refill |
| Watch | `Rifle_Idle` | 0–319 | 10.6 loop | Watch post or search |
| Patrol | `Rifle_Walk` | 0–39 | 1.3 loop | Walk patrol |
| Advance | `Walk_With_Rifle` | 0–43 | 1.43 loop | Investigate |
| Charge | `Rifle_Run` | 0–20 | 0.67 loop | Chase or reach cover |
| Strafe left | `Strafe_Left` | 0–31 | 1.03 loop | Circle left |
| Strafe right | `Strafe_Right` | 0–43 | 1.2 loop | Circle right |
| Rifle butt | `Rifle_Punch` | 10–56 | 1.35 | 0.62 s · stock · 13 heavy |
| Haymaker | `Right_Hook` | 0–24 | 0.95 | 0.38 s · right hand · 12 heavy |
| Jab | `Lead_Jab` | 2–22 | 0.62 | 0.3 s · left hand · 8 light |
| Elbow | `Elbow_Punch` | 8–34 | 0.88 | 0.38 s · right forearm · 10 light |
| Gut hook | `Hook` | 14–48 | 0.98 | 0.47 s · left hand · 10 light |
| Front kick | `Kicking` | 20–52 | 1 | 0.54 s · left foot · 11 heavy |
| Headbutt | `Headbutt` | 8–38 | 0.9 | 0.43 s · head · 11 light |
| Guard | `rifle_idle` | Full | 2.13 loop | Spawn or return to guard |
| Run | `rifle_run_forward` | Full | 0.6 loop | Base target return |
| Back | `rifle_run_backward` | Full | 0.6 loop | Evade a learned attack |
| Rise | `pistol_kneel_to_stand` | Full | 0.75 | Get up |
| Headshot | `rifle_death_from_front_headshot` | 8–72 | 1.35 | Head knockdown |
| Kneel | `rifle_idle_crouching` | Full | 2.13 loop | Leg reaction |
| Flinch 1 | `spot_hit` | 1–19 | 0.46 | Light hit, odd |
| Flinch 2 | `gwen_hit` | 1–20 | 0.46 | Light hit, even |
| Stagger | `homemade_hit` | 1–17 | 0.66 | Hard hit or pull |
| Fall | `homemade_die` | 2–41 | 1.12 | Knockdown or launch |
| Stun | `spot_stun` | 0–40 | 1.33 loop | Reel arrival or restraint |

Heavy head hits can trigger Headshot. A leg hit makes Henry kneel. Ordinary hits alternate flinches, and a strong body hit or web pull uses Stagger. Launches and knockdowns use Fall. A hit on a falling body can lift it again. The fall slows in the air, then a surviving henchman lies briefly and plays Rise. Stun holds a pulled or restrained opponent. A defeated opponent stays down.

## Implementation history and ownership

| Milestone | What shipped on this branch |
|---|---|
| `314e7aa` | Training site, directional attacks, web interactions and Barrage. |
| `94697e2`, `9e5210c`, `e047885`, `b96c166` | Supplied model library, Henry rig, bone-based contacts, web attachments and separate baked runtime assets. |
| `a35ac6e` | Charged and positional strikes, stamina, aerial web casts and cooldowns. |
| `e6ff920`, merged in `5c4a02e` | Enemy perception, squad coordination, rifle, brawling, reactions, hero health, wounds and restart. |
| `62b76f2` | Eight double-tap dodges, movement, exposed recovery and a timed evade window. |
| `896f5da` | Faster charge and recovery, persistent move rotations, 29 additional sources, 11 multi-contact attacks, moving-shot targeting, web attachment and line follow-ups. |
| `37c2cb0` through `a482297` | Opening movement, Arm Dash contact, close web pushes, confirmed links, 22 more body sources, aerial strikes, grapples and two fitted arm attacks. |
| `0d142ca`, `093fb4e` | Rebounds after landing during windup, canceled strikes on stalled reels and preserved throws within reach. |
| `7ed6de9` through `906b683` | Distinct tiers, linked sequences, automatic webs, defense, rooftop movement, air and environmental actions, safety catches and earned finishes. |

- [Training](game/combat/training.gd) handles inputs, targeting, buffered requests, animation clocks, contacts, web states and encounters. [Display](game/combat/display.gd) draws the encounter HUD. [Playtest](game/playtest.gd) connects the arena, warm-up, input forwarding and danger indicator.
- [Moves](game/combat/moves.gd), [rhythm](game/combat/rhythm.gd), [dodge](game/combat/dodge.gd) and [player health](game/combat/player_health.gd) control hero choices and outcomes. [Motion fitting](game/venom_motion.gd) maps neutral bone tracks to the active suit. [Traversal](game/traversal.gd) provides positioning and gives combat poses priority while preserving the swing solver.
- [Opening](game/combat/opening.gd) tracks the two catches. [Dash contact](game/combat/dash_contact.gd) checks powered travel. [Air combat](game/combat/air_combat.gd) resolves directional actions. [Links](game/combat/links.gd) supplies preferences to [rotation](game/combat/rotation.gd). [Arm strikes](game/combat/arm_strikes.gd) samples the equipped tips.
- [Target](game/combat/target.gd) and [hitboxes](game/combat/hitbox.gd) own animated body parts, web marks and reactions. [Henchman](game/combat/henchman.gd), [squad](game/combat/squad.gd) and [navigation](game/combat/nav.gd) control decisions, roles, projectiles and roof routes.
- [Source credits](game/combat/SOURCES.txt), [raw model index](combat-clips/INDEX.md) and [bakers](tools/combat/) document provenance. The game uses fitted banks and keeps raw GLBs outside the web pack. Check the Henry and Mixamo redistribution terms before public release.

## Verification

Stop the local server before rebuilding. Run from the repository root with Godot 4.7 available as `godot`. The arm suite reads the six packed scenes from `dist/arm_kits`. The [combat handoff](AGENTS.md#run-combat-checks) includes a shell function for running these suites at both 60 and 120 fps.

```sh
python3 tools/build.py
python3 tools/check.py
godot --headless --fixed-fps 60 --path game --script "$PWD/tools/combat_test.gd"
godot --headless --fixed-fps 60 --path game --script "$PWD/tools/henchman_test.gd"
godot --headless --fixed-fps 60 --path game --script "$PWD/tools/arm_strike_test.gd"
godot --headless --fixed-fps 60 --path game --script "$PWD/tools/rooftop_test.gd"
godot --headless --fixed-fps 60 --path game --script "$PWD/tools/melee_web_test.gd"
godot --headless --fixed-fps 60 --path game --script "$PWD/tools/roof_vent_test.gd"
godot --headless --fixed-fps 60 --path game --script "$PWD/tools/combat_timing_test.gd"
godot --headless --fixed-fps 60 --path game --script "$PWD/tools/special_moves_test.gd"
godot --headless --fixed-fps 60 --path game --script "$PWD/tools/paired_reaction_test.gd"
godot --headless --fixed-fps 60 --path game --script "$PWD/tools/throwable_test.gd"
godot --headless --fixed-fps 60 --path game --script "$PWD/tools/web_exchange_test.gd"
godot --headless --fixed-fps 60 --path game --script "$PWD/tools/impact_test.gd"
node tools/serve.mjs
```

See the [redesign results](docs/rooftop-verification.md) for the final route measurements and scope. Earlier benchmark tables and the original attack reel describe the previous combat branch at `64abee0`.
