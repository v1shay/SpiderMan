# Gwen review and combat routes

The [baker](../tools/combat/bake_gwen.gd) uses the original GLB order from the 26-take review. The [gameplay bank](../game/combat/gwen.res) stores the 17 selected takes in full. [Moves](../game/combat/moves.gd) selects the playable windows at 30 Hz. The original model and review movie remain intact.

## Try the moves

| Review | Action | When it plays |
|---|---|---|
| G01 | Rising kick | Medium R rotation. A clean grounded launch can take both fighters up. |
| G02 | Jump snap | Tap neutral R on the way up near a target. |
| G03 | Air scissors | Heavy R in a free jump or tap R on a low descent. A hand strike leads into a right kick. |
| G06, G07 | Defeat, Hurt 2 | Fallback collapse and light recoil. Matched reactions take priority. |
| G10 | Cartwheel kick | Medium rotation and an automatic counter after a perfect dodge in reach. |
| G11 | Inverted finish | Automatic two-contact takedown on a broken, disarmed opponent. Both hits must connect to spend 50 Focus. |
| G13, G14 | Sweep, Windmill | Heavy contextual kicks. The two source tracks are identical. Frames 3–18 and 36–51 share one rotation slot. |
| G15 | Wheel rush | Five hits on the second eligible solo neutral Full R and every third eligible start thereafter. |
| G18 | Web heave | Press F in a free jump near debris. Also available on alternating eligible linked Heavy or Full R against a light opponent with room for a shoulder throw. |
| G19 | Power pose | Brief crouched pose after clearing the roof while stationary. |
| G20 | Vault kick | Medium R on the way up. Right and left kicks at frames 109 and 115. |
| G21 | Web descent | Light or Medium neutral R near the apex or descending toward a grounded opponent. Four contacts in frames 43–139, ending before the long hang. |
| G22 | Silk spiral | Heavy or Full neutral R in the same situation. Four contacts in frames 0–96. |
| G24 | Combat landing | Land on the deck near combat without moving away or starting another action. |
| G26 | Combat walk | Sprint near an active fight on the deck. Ordinary walking uses the city gait. |

The dive needs a clear web path, ground under the target, at least 0.85 m of height advantage and a target within 11 m. A live launcher pursuit keeps its normal R follow-ups. Equipped arm attacks and transfers through a crowd retain priority over solo Full moves.

**G18** shares a seven-throw rotation on the ground and in the air in mixed combat. The Gwen trial always selects G18. It takes a real crate or rock within 12 m, even offscreen, if both wrists have a clear path. Aim at the opponent. The two webs lift the object, release at 1.6 s and finish at 2.4 s. Only airborne G18 adds lift, which recharges on landing. When no debris qualifies, an exposed prop or rifle can still use the quick Wield throw.

## Exclusions and checks

G05, G08, G09, G12, G16, G17, G23 and G25 are excluded from gameplay. This retires Flash punch and replaces the old idle with spot_wait. G04 is the unclassified collection pose and stays in the source only.

Run the [rooftop checks](../AGENTS.md#run-combat-checks), including gwen_actions, gwen_context and throwable. The [reaction audit](../tools/combat/reaction_pairs.json) lists each contact separately. For source IDs, credits and fitting details see [SOURCES.txt](../game/combat/SOURCES.txt).
