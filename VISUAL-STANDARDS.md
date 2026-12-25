# Miniature art direction and review

## Before modelling
- Check the index and approved art. Generate a scene reference and a complementary detail or interaction view for new content. A two-view sheet is fine. Label new art proposed until the owner approves it.
- Specify the hero silhouette, material response, scale relative to the rabbit, camera, lighting, intended interaction and failure cases. Record the reference alongside the review.
- Keep sources and exports reproducible. Add new geometry to the Blender authoring pipeline. Keep pivots, shared expressions and equip points intact.

## Acceptance checks
- Silhouette. At a 550-pixel-wide preview distinguish the interactive object, pose and next action. Break repeated profiles with purposeful differences in shape, tilt and size. Check from the usual gameplay camera and high view.
- Material. Show at least two scales of detail on hero surfaces. Use rounded edges, tactile grain, seams, veins or ridges that respond to light. Preserve a restrained warm palette with cooler shadows. Check material response in daylight, dusk and weather.
- Contact. Inspect feet, held props, supports, collision and the waterline. Remove floating parts, intersections, terrain holes and visible popping. Check motion over a full cycle. Keep interaction cues readable against both sky and ground.
- Play. Animations must communicate anticipation, contact and recovery. Test cancellation, repeated use, save and reload, editor operations and villager access where applicable.
- Evidence. Use actual Godot 4.8 Forward+ captures at matching scale after each significant pass. Compare with the concept side by side. Identify visible differences, fix them and recapture. Record remaining differences explicitly. Never use concept art as evidence of a gameplay result.
- Store proposed art in references/concepts, unmodified captures in references/gameplay by feature and review boards in references/reviews. Use descriptive names and preserve prior approved versions. Keep review material outside game so it is excluded from game imports.

## Shell Cove
Use the two views in concepts/world/shell-cove.png. Dry sand should show wind ripples and grains at rabbit scale. A darker wet margin follows the tide. Breakers travel landward with broken foam and a thin wash on sand. Keep palms readable as curved stems with overlapping split blades. Distinguish the three shells by colour and fan ridges. Fishing must show a contrasting float clear of the ears. A castle should show a gate, crenellations and a pennant. Verify the bridge route from the meadow and run tests/shore.gd.
