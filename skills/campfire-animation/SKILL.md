---
name: campfire-animation
description: "Use when creating or tuning Cozy Campfire locomotion, emotes, facial acting, social reactions, autonomous villager mannerisms, conversation or interaction animation for Rabbit, Pip and future shared rigs."
---

# Character Animation

Read the current character art and actual game/characters scripts. Match references/concepts/characters/character-sprite-drafts.png for personality. Use references/gameplay/pace, soul, mannerisms and social to identify existing motion. Inspect a sequence at gameplay scale and normal speed before changing curves.

## Match the owner of motion

- Player movement belongs to game/player/player.gd. game/player/rabbit.gd derives weight, stride and blends. Pip’s route and reservations live in game/objects/panda.gd. game/characters/motion.gd poses both rigs. Keep physics and root travel independent of decorative secondary motion. During conversation check game/conversation.gd for manual updates to paused controllers. Avoid double stepping.
- Apply poses from authored rest each frame. Preserve bone parents, local pivots and attachment offsets in chibi_rig.gd. Apply inherited motion once. Test clothing on both bodies, ears under shelters and the swept volume of the tail. Species differences may use offsets and phase changes without duplicating the rig.
- Derive stride from actual horizontal travel. Show weight acceptance, planted foot, toe release and recovery. Tune ground speed and cycle length together. Rabbit has a light skip, brief compression and delayed ear settle. Sprint leans forward with trailing arms. Avoid mirrored mechanical swings. On takeoff raise the arms and kick both feet back, then recover before landing. Keep swim strokes, water hops, climbing and landing mutually coherent.
- For sitting claim a slot, turn, approach, lower and settle promptly. Blend back to the ground before releasing it. Exercise jump-to-stand and interruptions. For doors align with the local latch, move the paw, swing clear, duck, cross and fade. Check both entry and exit after moving the house. During pickups track the item from its actual origin to paw then bag, never in an arc above the head.

## Give the actor intent

Keep mouths closed at rest. Move the eyes toward a target before the head, ease out of glances, stagger blink rhythms, preserve eye centers and vary ear response. Separate listener nods from short speech pulses. Keep faces readable in profile and bubbles clear of ears. Respect the conversation lock and restore input and camera on exit.

Use mannerisms.gd for low-priority idle acting. Rabbit investigates quickly with ears and nose. Pip takes his time, warms paws, grooms or sways. Read actual prop and weather state. An extinguished fire ends warming. Release the pose immediately on locomotion or explicit interaction. Keep pauses and suppress consecutive repeats.

Use social.gd for reactions to another actor. Publish a cue at the event, for example collecting the fish rather than casting. Check distance, facing, physics visibility, availability and cooldown before and after the delay. Acknowledge before responding. Prioritize deliberate actions over casual cues. Responses never emit new cues. Pip’s pause should preserve the route. Never drive Rabbit’s controls for a reaction.

## Verify

Review anticipation, first contact, extreme pose and recovery from front and side, then play at speed. For applause compare paw separation and contact in front of the vest. Test cadence across frame rates, pose cancellation, seated clips and conversation unlock. Select movement, pace, rig, polish, soul, mannerisms, social, home, shore and terrace as applicable. Isolate random behaviors in focused tests, then run the integrated sequence with other actors enabled.