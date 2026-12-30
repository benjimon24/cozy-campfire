---
name: campfire-models
description: "Use when matching the reference art in Blender, or when sculpting, texturing, outfitting, exporting or repairing Blender assets for Cozy Campfire, including figurines, props, plants and furniture. Covers miniature art direction and GLB compatibility."
---

# Miniature Modeling

Locate the project containing game/project.godot, art/ and references/. Read AGENTS.md, docs/VISUAL-STANDARDS.md, references/README.md and the relevant part of art/README.md. Check the actual exporter and runtime before relying on older notes.

## Choose the source deliberately

Inspect Git and preserve hand edits. Distinguish editing a master from changing its generator. For a hand edit use Blender 4.5 LTS and export the saved source from the project root, for example `blender -b art/Rabbit.blend --python-exit-code 1 -P art/export.py`. Confirm output paths in export.py. Rabbit goes to game/models/rabbit.glb, Panda to game/models/kit/panda.glb. Regenerating with rabbit.py, pip.py or build.py can overwrite hand work. Test regeneration on a copy. Verify that the ordinary island rebuild preserves specialized models and that any intentional generator change reproduces the result.

## Match the reference art

**Required:** follow [the matching loop](../campfire-review/MATCHING.md) for anything the player will see. Open the images for your subject from references/TARGETS.md at full size, write measurable targets before building, compare captures side by side with compare.py, and keep fixing until no fixable miss remains. Passing tests do not finish visual work.

For villagers crop the figure out of references/concepts/characters/character-sprite-drafts.png. It governs over every other picture of that character. Measure head to body height, head width to height, ear length, eye size and spacing, and hand and boot size. Then compare ear tilt, widest cheek, negative spaces, clothing layers and held items. If no image covers a new design, draft a scene and a detail view first.

Work in this order and compare a render after each: large masses, proportions, garment layers, colour, surface. Do not start surface detail while the outline is still a miss. The art shows loose curved wool fibres breaking the outline on fur, scarves and cuffs. Smooth clay-like cloth is a miss.

## Sculpt and finish

- Shape continuous profiles through cheeks, muzzle, eyelids, paws and hips. Taper ears and model inner rims. Make Pip’s tail a curved, full volume with stripes following the surface. Avoid segmented beads and projected stripes stretching across bends.
- Rabbit wears olive bib overalls with straps, buttons, a pocket and an orange scarf. Pip wears a mustard vest over cream knit, teal neckerchief and brown trousers. Give each garment thickness, hems, turnbacks, believable fasteners and enough overlap to survive motion. Test without removable layers.
- Use large color shapes for recognition and restrained fibers, loops, stitch relief or grain for close inspection. Check highlights on the curved face under gameplay light. Preserve Rabbit’s packed Bunny_Coat and CoatMap UVs, Pip’s Coat attribute and named material finishes. Inspect game/characters/chibi_rig.gd FINISH and game/objects/pip*.gdshader before renaming materials. Studio hair and lights do not survive every export.
- For furniture soften corners, show joinery, compress cushions at seams and vary textile scale. Give wood a continuous grain direction. For trees build layered volumes with individually folded leaf silhouettes. Preserve LeafBlades and LeafUV. Inspect foliage edge-on, from above and in the spawn preview.

## Preserve the modular contract

Retain pivot custom properties, local rest axes, rig_part overrides and the exported pivotSlotRole naming convention. Preserve Rabbit’s Coat, Head, Eyes, ArmL/R, EarL/R, BootL/R and Satchel, and Pip’s Body, Head, Tail, PawL/R and BootL/R. Inspect art/character_export.py before changing the 11 × 64 ordered muzzle loops or Closed, Frown and Round morphs. Both live characters share the Godot bone hierarchy. Fit new garments through socket roles and wardrobe compatibility rules. Keep the model usable with existing gestures.

Render front, three-quarter, side and rear after major changes. Compare against the sprite at equal head height. Inspect real Godot 4.8 Forward+ close-ups and normal camera distance with both outfits, sitting and moving. Run bunny, pip and rig tests as applicable. Deliver editable sources, export, side-by-side evidence and any remaining discrepancies.
