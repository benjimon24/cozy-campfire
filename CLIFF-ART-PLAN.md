# Bringing the island closer to the miniature reference

Use the [world editor painting](references/concepts/world/world-editor.png) for the relationship between turf, stone, timber and planting. Keep the stitched lip as the clearest continuous line. Compare [actual Godot frames](references/reviews/fieldstone.html) at the same camera position before judging a change.

## 1. Exposed cliff faces — implemented on player-raised terrain

Replace the flat stone pattern on exposed faces with rounded, asymmetrical geometry. Vary width, shoulder, tilt, depth, colour and the height where courses meet. Keep recessed earth behind the stones. Use sporadic cushions of moss, lichen, leaves and small cream or gold flowers in the joints. The terrain chunk generates these details from location and height. They share its material, follow its seasonal controls and add no collision or save records.

The first pass left open-looking joints. The second brought the shoulders together and enlarged the flowers. Long walls still reveal some metre-wide divisions. The original Blender terrace, shoreline boulders and inclined supports have separate construction.

## 2. Continuous stonework — implemented for editable cliffs and inclined supports

[Compare the corners, stairs, ramps and raised approach](references/reviews/cliff-returns.html). Stones turn around a shared quarter-circle. Staggered joints extend across matching cell edges, including chunk boundaries. Sloped courses taper under the treads and the grass ramp. A timber stringer and felt return cover the top joint on player-built slopes. The original garden connectors share the new fieldstone supports.

Run game/tests/cliff_returns.gd for both sides of both connector types in all four directions, raised bases and edits across a chunk boundary. The terrain collision and saves retain their original grid. The legacy shoreline boulders and original garden walls still use their own Blender art. A later scenery pass can adapt their palette and planting without replacing the authored silhouettes.

## 3. Felt pile and wildflowers — implemented

[Compare the new planting and seasonal renders](references/reviews/cliff-meadow.html). Keep the raised grass thick at the edge with short folded tufts and a clear running stitch. Long and short vines trail across selected stone faces. Group daisies and gold flowers together, leaving open stretches of turf. Keep ramp planting at the sides, away from the main route. The six original banks use their imported contours to place plants.

Meadow planting is decorative. Generate it from stable world positions in game/terrain/meadow.gd. Suppress new roots on paved and mixed tiles. Restore the same plants after removing paving. Run game/tests/meadow_planting.gd and check both normal play and editor height. Winter suppresses new blossoms and dusts upward leaf surfaces with snow.

## 4. Bring the adjoining materials up to the same standard

Match the painting’s round timber posts, uneven plank ends and end grain. Give the approach path softly bevelled cobbles with sparse grass in the joints. Keep the walking surface flush and preserve diagonal painting, undo and restoration.

## 5. Validate the complete scene

Capture the same site at eye level, normal play distance and editor height in daylight, dawn, rain and snow. Compare at full size and 550 px wide. The rabbit, stair entrance, flowers and stitch line should remain distinct. Check shadow contact before changing global lighting. Profile repeated brush drags on a dense three-tier layout and compare frame times and mesh memory with the baseline. Test saving, loading, undo, swimming exits, Pip’s route and camera curvature after each geometry change.
