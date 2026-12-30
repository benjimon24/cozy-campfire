---
name: campfire-terrain
description: "Use for Cozy Campfire outdoor elevation, paving, island expansion, bridges, stairs, shorelines, villager navigation, camera curvature and placement or saves on raised ground."
---

# Terrain and Traversal

Start with docs/ROADMAP.md, docs/WORLD-EDITOR.md, docs/TERRAIN-PLAN.md, docs/TERRACE.md, game/terrain/garden.gd and game/river.gd. Inspect references/reviews/terrace.html. Distinguish planned capabilities from shipped ones. The authored garden is a fixed 20 × 16 m patch with two levels, a half-metre finish map and authored connectors. Inspect the actual map before extending it.

## Match the reference art

**Required:** follow [the matching loop](../campfire-review/MATCHING.md) for anything the player will see. Open the images for your subject from references/TARGETS.md at full size, write measurable targets before building, compare captures side by side with compare.py, and keep fixing until no fixable miss remains. Passing tests do not finish visual work.

For ground, water and planting, check these first:

- **Outline.** Banks and terraces curve and vary. Straight runs, square corners and stepped edges on a round plaza are misses.
- **Edges.** Turf hangs over cliff tops in a thick lip. Paving ends in a border course. Water meets boulders of mixed size with white ripple rings. A bare edge between two materials is a miss.
- **Stones.** Irregular, rounded, nearly touching, alternating warm tan and cool violet grey. Pavers are pinkish cream, not orange brick.
- **Planting.** Daisies, violet clusters and broad leaves gather at wall bases, posts and corners, with open turf between.
- **Views.** Compare from the reference angle, then at rabbit height and the high view, where repeats and grid lines show.

## One surface, several consumers

- Establish the world origin, axes and ownership of every boundary. Blender XY maps to Godot X and negative Z. Check the old scenery, invisible swim barriers, baked polygons, bridges and fixtures before adding collision. Reserve exactly one walkable floor per surface. Keep visual horizon curvature forward only, fixed exterior heading, and interior orbit independent. Build picking uses physical world coordinates. Verify projected cursor alignment at low and high pitch.
- Use the same height model for visuals, actor support, nav points, snapping, door approaches, previews and save anchors. Separate material choice from travel rules. A sand tile cannot make a character swim. Reject unsupported rotated footprints, landings and entrances straddling tiers. Sample after drag offset and snap. Distinguish the low shore from an unclimbable high bank.
- Pair visible steps with a flush inclined collider. Check seams, side rails and the actual jump apex. Test walking and sprinting both ways, intentional drops, swimming and legal exits. Keep a route back. Review grade from above, and inspect contact at rabbit eye level. Verify curved turf, rounded varied stones, directional timber grain, foliage and rail clearances.
- Regenerate terrace trim with art/terrace.py only when the generator is the source of truth. It writes both the Blender master and game/terrain/trim.glb. Preserve manual edits. Check GODOT shader includes, seasonal tint, wetness and snow on upward-facing surfaces. Keep growth out of paving.

## Test routes end to end

Pip uses AStarGrid2D in objects/panda.gd. Ensure start and goal are valid and connected. A partial route can appear successful. Use enough resolution for the narrowest gap, include the entire crossing, respect height, check actor radius and disallow corner shortcuts. Avoid permanent high-resolution scans for distant regions. Cap look-ahead at the next waypoint to avoid hitting the rail beyond a tight turn. Replan around a seated Rabbit and invalidate affected routes when props move. Test the usual spawn, both banks, the return route, a blocked connector and a moved destination.

## Authoring and saves

Group a drag stroke into one reversible command. Restore the original finish on cancel, handle fast mouse motion, exclude UI and protect occupied spaces. Keep layout and generator identity, stable tile IDs, bounds checks and version migration in town_save.gd. Compare parsed numeric versions by value. Validate data before mutation, write a backup, restore terrain before anchors and refresh routes. Verify new and legacy snapshots from disk. Recheck builder_test, edit_props, terrace, fullroute, beach, shore, villagers, horizon and sightline as relevant. Capture actual Forward+ gameplay and compare against the proposal at the same scale.
