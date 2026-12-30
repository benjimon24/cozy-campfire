---
name: campfire-objects
description: "Use when adding, restyling or repairing Cozy Campfire props, furniture, buildings, pickups, editable fixtures, seating, doors, spawn previews, inventory interactions or saved object behavior in Godot."
---

# Interactive Objects

Find the project root through game/project.godot. Read the project art rules and reference index, then trace one comparable object from its source mesh to placement, interaction, undo and save restoration.

## Match the reference art

**Required:** follow [the matching loop](../campfire-review/MATCHING.md) for anything the player will see. Open the images for your subject from references/TARGETS.md at full size, write measurable targets before building, compare captures side by side with compare.py, and keep fixing until no fixable miss remains. Passing tests do not finish visual work.

For props and buildings, check these first. They are where engine work usually falls short of the art:

- **No bare primitives.** A box, cylinder or flat plane straight from the engine is a placeholder. Soften edges, bow long pieces, taper posts and vary repeated parts in size, tilt and colour.
- **Thickness.** Awnings, tiles, cloth and planks show an edge as thick as the art. Posts and frames are heavier than real ones.
- **Separate pieces.** Berries, tiles, planks and wicker strips read as individual pieces with dark gaps between them, not as one textured lump.
- **Joints.** Show how it holds together: rope wraps, pegs, brackets, overlapping boards.
- **Generous contents.** Produce, flowers and goods are oversized and pile above their container.
- **Grounding.** Hide the join with the ground using planting, a pot or stones, clear of the path and interaction point. Check that a contact shadow is visible.

Prefer Blender sources for new geometry. If Blender is missing, build in GDScript, say so, and hold it to the same targets. Give materials game/models/paint.gdshader or terrain/garden.gdshader so they follow the horizon bend and weather.


## Make the whole object editable

**Required:** every new object goes in the spawn menu, and nothing placed in the world is fixed scenery. Register its menu name, footprint and typed words, place it with `starter()`, and give it a fixed id so saves survive layout changes. Village models go in game/riverbend/kit.gd, which also holds colliders, lights and smoke, and game/tests/village_props.gd then checks them. Other props go in KIT and NOUNS. Build yard pieces such as fences, planters and mailboxes as separate objects when a player might want one alone.

Use game/island.gd for KIT, starter registration, footprint, spawn, allowed, move_prop, remove_prop, changed and undo. Check game/notebook.gd and builder.gd for parser aliases, catalog, thumbnails, selection and ghosts. Check game/river.gd for scenery extracted from the authored landscape. A baked starter should be extracted once, preserve its original transform and gain a stable ID. Removing a starter must survive reload.

Parent mesh, solid body, affordances, effects, light sources, targets and audio under one movable root or update their transforms together. Rotate local offsets with the root. A moved cottage must carry the hinge, porch lights, entry trigger and exit point. Test the door swing and clear both approaches after every quarter turn. Resolve floor height after snapping. Validate rotated footprint, existing actors, path clearance and occupancy. Allow the ghost to ignore its source without ignoring other objects. Keep previews out of collision and persistence. Compare real and ghost materials, foliage, perspective and LOD through scroll zoom.

Respect the control scheme. E interacts in play and rotates right in build mode. Ctrl opens building. Q rotates left. Never show hover hotkey prompts during play. Use a bubble for character speech. Check click, drag, cancel over UI, delete, blocked rotation and undo. Preserve original transforms on failure.

## Give interactions a physical contract

- Seat ownership goes through game/objects/affordance.gd. Reserve before motion, use independent seat-axis offsets, keep two slots for logs and benches, and release after standing. Forbid editing an occupied seat. Test Rabbit first, Pip first and an attempted third occupant.
- Use reach, contact, transfer and recovery for pickup. Convert world targets into the actor’s local frame, preserve scale and update the bag only once. Verify cancel, repeated use and a full cycle from normal camera distance. Keep sandcastles buildable and fishing rewards tied to the catch.
- For the cottage follow game/interior.gd and indoor_input.gd. Register floor, wall, ceiling, underlay and tabletop roles through existing catalogs and placement functions. Verify wall normals, attachment height, rug overlap, ceiling clearance, supports, recolors and layer switching. Keep furniture separate from the shell. Windows need apertures, light direction and room for arch trim under beams.
- For stateful objects preserve IDs, descriptors, orientation, finish, support and logical state in game/town_save.gd. Never serialize temporary ghosts or transient occupancy. Validate before modifying the live world. Test undo after deletion and legacy reload. Refresh pathfinding and interaction targets after movement.

Run builder_test, edit_props and the nearest feature tests such as home, shore, terrace or kickoff. Review placement and use in Forward+ under both daylight and evening light. Check that scripts still work after a fresh import.
