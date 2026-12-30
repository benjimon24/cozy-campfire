# Bringing the island closer to the miniature reference

[Current roadmap](ROADMAP.md)

Use the [world editor painting](../references/concepts/world/world-editor.png) for the relationship between turf, stone, timber and planting. Keep the stitched lip as the clearest continuous line. Compare [actual Godot frames](../references/reviews/fieldstone.html) at the same camera position before judging a change.

## 1. Exposed cliff faces — implemented on player-raised terrain

Replace the flat stone pattern on exposed faces with rounded, asymmetrical geometry. Vary width, shoulder, tilt, depth, colour and the height where courses meet. Keep recessed earth behind the stones. Use sporadic cushions of moss, lichen, leaves and small cream or gold flowers in the joints. The terrain chunk generates these details from location and height. They share its material, follow its seasonal controls and add no collision or save records.

The first pass left open-looking joints. The second brought the shoulders together and enlarged the flowers. Long walls still reveal some metre-wide divisions. The original Blender terrace, shoreline boulders and inclined supports have separate construction.

## 2. Continuous stonework — implemented for editable cliffs and inclined supports

[Compare the corners, stairs, ramps and raised approach](../references/reviews/cliff-returns.html). Stones turn around a shared quarter-circle. Staggered joints extend across matching cell edges, including chunk boundaries. Pass 4 replaces the stone stair foundations shown in this earlier comparison. Ramps still use tapered stone courses.

Run game/tests/cliff_returns.gd for both sides of both connector types in all four directions, raised bases and edits across a chunk boundary. The terrain collision and saves retain their original grid. The legacy shoreline boulders and original garden walls still use their own Blender art. A later scenery pass can adapt their palette and planting without replacing the authored silhouettes.

## 3. Felt pile and wildflowers — implemented

[Compare the new planting and seasonal renders](../references/reviews/cliff-meadow.html). Keep the raised grass thick at the edge with short folded tufts and a clear running stitch. Long and short vines trail across selected stone faces. Group daisies and gold flowers together, leaving open stretches of turf. Keep ramp planting at the sides, away from the main route. The six original banks use their imported contours to place plants.

Meadow planting is decorative. Generate it from stable world positions in game/terrain/meadow.gd. Suppress new roots on paved and mixed tiles. Restore the same plants after removing paving. Run game/tests/meadow_planting.gd and check both normal play and editor height. Winter suppresses new blossoms and dusts upward leaf surfaces with snow.

## 4. Timber stairs and dimensional paths — playable

[Compare the Godot renders](../references/reviews/timber.html) and the [second pass on stairs](../references/reviews/stairs.html). New stair flights have five thick stacked blocks, four rounded posts, inset fasteners, grain and sawn end rings. Use closed timber foundations under both stair types. Reserve fieldstone for the surrounding cliffs and grass ramps. The original garden keeps its Blender treads and rope rails.

Cobble cells follow the editor’s half-metre grid. Partial stones fit diagonal edges. The relief is visual and traversal remains smooth. Placing stairs hides existing painted finishes beneath them until removal. Test with game/tests/cliff_returns.gd and game/tests/paving.gd.

## 5. Validate the complete scene — checked

[Compare the captures](../references/reviews/whole-scene.html). Repeat this check after each geometry change.

Capture the same site at eye level, normal play distance and editor height in daylight, dawn, rain and snow. Compare at full size and 550 px wide. The rabbit, stair entrance, flowers and stitch line should remain distinct. Check shadow contact before changing global lighting. Profile repeated brush drags on a dense three-tier layout and compare frame times and mesh memory with the baseline. Test saving, loading, undo, swimming exits, Pip’s route and camera curvature after each geometry change.

Run game/tests/whole_scene.gd. Headless it checks the route, brush cost, save, undo and swimming exits. With a renderer it also writes the captures and prints frame costs.

### Measurements · Apple M1 Pro, 1152 × 648

| Operation | Before | After |
| --- | --- | --- |
| One brush step on a dense three-tier layout | 100 ms median, 964 ms worst | under 1 ms, with visuals following at about 6 ms a frame |
| Pip replanning after a terrain edit on the coast | 860 ms | under 1 ms |

| View | GPU before layout | GPU with three tiers | Draw calls |
| --- | --- | --- | --- |
| Rabbit height | 5.8 ms | 7.2 ms | 940 to 945 |
| Normal play | 6.5 ms | 7.6 ms | 1508 to 1522 |
| Editor height | 7.7 ms | 8.7 ms | 2796 to 2812 |

Reported video memory stayed at 468 MB once the editor had been opened. Terrain caches geometry by cell in game/terrain/patchwork.gd. Collision follows a stroke at once and decoration catches up over the next few frames. Pip keeps one navigation grid per district and rescans only the area that changed.
