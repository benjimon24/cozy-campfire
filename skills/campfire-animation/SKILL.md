---
name: campfire-animation
description: "Use when creating or tuning Cozy Campfire locomotion, emotes, facial acting, social reactions, autonomous villager mannerisms, conversation or interaction animation for Rabbit, Pip and future shared rigs."
---

# Character Animation

Read the current character art and actual game/characters scripts. Use references/gameplay/pace, soul, mannerisms and social to identify existing motion. Inspect a sequence at gameplay scale and normal speed before changing curves.

## Match the reference art

**Required:** follow [the matching loop](../campfire-review/MATCHING.md) for anything the player will see. Open the images for your subject from references/TARGETS.md at full size, write measurable targets before building, compare captures side by side with compare.py, and keep fixing until no fixable miss remains. Passing tests do not finish visual work.

For movement, compare poses as well as pictures:

- Pick the reference pose first. references/concepts/characters/motion-study.png has walk, pickup and sitting in side view. references/concepts/world/meadow-kickoff.png has a kick and a seated cheer. campfire-clearing.png has a walk from behind and two seated poses. shell-cove.png has fishing and gathering. The sprite sheet sets faces and joy. Take only pose and weight from the motion study. Keep the approved models.
- Write targets for each key pose: line of the spine, head tilt, which foot carries weight, paw height against the body, ear and tail angle, gaze.
- Capture the matching moments from the same side as the reference and compare each pair with compare.py. Box both around the figure so heights match.
- Look for these in the art: the big head leads the lean, the walk lands on a heel with the other foot peeling off, a pickup bends the knees and sends the hips back, sitting plants a paw before the weight drops, a kick throws both arms wide and the tail out behind.
- Joy uses the whole body: closed curved eyes, open mouth, raised paws. A small mouth change on a stiff body is a miss.

If no image shows the action, use the nearest pose for weight and draft a labelled pose sheet.

## Match the owner of motion

- Player movement belongs to game/player/player.gd. game/player/rabbit.gd derives weight, stride and blends. Pip’s route and reservations live in game/objects/panda.gd. game/characters/motion.gd poses both rigs. Keep physics and root travel independent of decorative secondary motion. During conversation check game/conversation.gd for manual updates to paused controllers. Avoid double stepping.
- Apply poses from authored rest each frame. Preserve bone parents, local pivots and attachment offsets in chibi_rig.gd. Apply inherited motion once. Test clothing on both bodies, ears under shelters and the swept volume of the tail. Species differences may use offsets and phase changes without duplicating the rig.
- Derive stride from actual horizontal travel. Show weight acceptance, planted foot, toe release and recovery. Tune ground speed and cycle length together. Rabbit has a light skip, brief compression and delayed ear settle. Sprint leans forward with trailing arms. Avoid mirrored mechanical swings. On takeoff raise the arms and kick both feet back, then recover before landing. Keep swim strokes, water hops, climbing and landing mutually coherent.
- For sitting claim a slot, turn, approach, lower and settle promptly. Blend back to the ground before releasing it. Exercise jump-to-stand and interruptions. For doors align with the local latch, move the paw, swing clear, duck, cross and fade. Check both entry and exit after moving the house. During pickups track the item from its actual origin to paw then bag, never in an arc above the head.

## Give the actor intent

Keep mouths closed at rest. Move the eyes toward a target before the head, ease out of glances, stagger blink rhythms, preserve eye centers and vary ear response. Separate listener nods from short speech pulses. Keep faces readable in profile and bubbles clear of ears. Respect the conversation lock and restore input and camera on exit.

Use mannerisms.gd for low-priority idle acting. Rabbit investigates quickly with ears and nose. Pip takes his time, warms paws, grooms or sways. Read actual prop and weather state. An extinguished fire ends warming. Release the pose immediately on locomotion or explicit interaction. Keep pauses and suppress consecutive repeats.

Expressions live in game/characters/expressions.gd and villager moods in game/riverbend/moods.gd. Read docs/EXPRESSIONS.md before adding or changing one, and add new ones there for every figure.

Use social.gd for reactions to another actor. Publish a cue at the event, for example collecting the fish rather than casting. Check distance, facing, physics visibility, availability and cooldown before and after the delay. Acknowledge before responding. Prioritize deliberate actions over casual cues. Responses never emit new cues. Pip’s pause should preserve the route. Never drive Rabbit’s controls for a reaction.

## Verify

Review anticipation, first contact, extreme pose and recovery from front and side, then play at speed. For applause compare paw separation and contact in front of the vest. Test cadence across frame rates, pose cancellation, seated clips and conversation unlock. Select movement, pace, rig, polish, soul, mannerisms, social, home, shore and terrace as applicable. Isolate random behaviors in focused tests, then run the integrated sequence with other actors enabled.
