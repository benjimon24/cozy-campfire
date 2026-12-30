# Terrain and paving before Riverbend

[Current roadmap](ROADMAP.md)

Original design proposal. Use the roadmap above for current scope and completed work. · Godot 4.8 Forward+ · GDScript and Blender

**First playable milestone.** Walk from the existing island onto a two-level terrace. Paint a curved cobble path from grass across dirt to a stair. Pip can follow it uphill, stop beside Rabbit and come back down. Move a bench onto the landing, sit together, save and reload. The same journey must still work after an edit and an undo. Keep the production island intact until this passes.

## Design decisions to test

- Use continuous movement over an underlying grid. Start with 1 m terrain cells aligned to the existing 0.5 m builder snap. Allow 0.5 m paint detail. Keep free placement for movable props. Try 16 × 16 m chunks and change size only after profiling.
- Use integer tiers with a provisional 1.5 m rise. The current jump defaults give about 1.21 m of vertical travel (6.6² / 36). Test actual running jumps and collisions before choosing the final rise. Allow deliberate drops onto clear ground. Protect inaccessible edges and guarantee a return route.
- Begin with one ground surface per horizontal cell. Model bridges as separately identified decks with water beneath. Preserve existing swimming. Defer arbitrary stacked streets, tunnels and raised waterways. Indoor floors remain separate and may reuse the material catalog.
- Store ground shape, walking permissions and surface finish independently. Painting sand must never create swimming water. Paving cannot flatten a slope or silently remove grassland collision. Only explicit connectors join different tiers.
- Keep the current authored riverbanks, beach, bridges and Blender meshes. Start on an isolated test patch connected by one level seam. Assign each patch one collision owner. Never overlay a second floor on existing colliders.

## Current code and responsibilities

| Current assumption | Change |
| --- | --- |
| game/river.gd checks bank polygons and two bridge corridors in fits, walkable and can_land | Wrap the old island as a terrain provider. Keep its behavior behind regression tests. Route new areas through the same public queries. |
| game/builder.gd uses a horizontal plane and resets center height | Pick actual surfaces from the camera ray. Filter props, ghosts and water by tool. Re-sample after snapping or rotating. |
| game/player/player.gd handles gravity, jump and swim transitions | Keep CharacterBody3D physics authoritative. Sample legal shore and stair landings, with capsule and headroom checks. |
| game/objects/panda.gd uses two AStarGrid2D regions and writes Y=0 into waypoints | Introduce a height-aware path graph with explicit connections between walkable surfaces. Keep the legacy route adapter until parity. |
| game/town_save.gd uses v1, a fixed seed and fixed position bounds | Add versioned terrain edits and validate against the selected world layout. Load terrain before objects, actors and paths. |
| game/island.gd owns undo and interactions | Make one brush stroke one reversible command. Include terrain and affected anchors in a single transaction. |

## Shared terrain contract

Create game/terrain/ with data, queries, mesh construction and edit commands in separate scripts. Keep the data independent of scene nodes. Use stable string IDs for saves and catalog entries.

- A cell stores tier, top finish, optional paint mask, edge treatment and flags. Store stairs, ramps and bridges as structures with explicit footprints, orientation, endpoint heights and IDs. Derive cliff edges from neighboring heights. Use floor division for negative coordinates.
- sample_surface(position, context) returns valid, surface ID, world height, normal, finish, water depth and allowed uses. Context includes the actor or tool, current surface and whether it is swimming. Require an explicit invalid result outside the map. Never default a missing floor to Y=0.
- pick_surface(ray, tool) returns the visible editable face and cell. Keep the fixed exterior heading and forward-only visual curvature. Compare the cursor against the rendered grid at low and high pitch. Compensate for shader displacement in picking when needed. Never bend the physics world.
- can_place(footprint, yaw, support) checks every intersected cell of the rotated polygon, clearance, reserved entrances and approach space. Buildings require one level pad. Allow decorative slope placement only by explicit catalog rule.
- neighbors(surface_id) returns legal transitions with width and traversal cost. Prevent diagonal corner cutting, cliff shortcuts and disconnected stairs. Validate both ends of cross-chunk links.
- terrain_changed(bounds, revision) invalidates affected mesh, collision, foliage, paint and routes, including a one-cell neighbor border. Keep old data active until the new revision can be applied together at a physics boundary.

## Implementation order and release gates

### 1. Protect the existing island

Capture baseline Godot screenshots, frame timings, active navigation costs and a copy of a v1 save. Add a terrain query facade that delegates to the current river logic. Test ground, shore, both bridge corridors, swimming below a bridge, existing prop placement and the cottage door. Keep new terrain behind a development scene or feature flag.

**Gate** — Existing tests and the baseline save pass with no changes to player position or object transforms.

### 2. Build a two-tier traversal test

Create a small fixture that crosses a chunk boundary. Include grass, one exposed cliff, level landings, a two-cell-wide ramp and stairs. Try a 4 m run for 1.5 m rise. Use a smooth collision wedge under modeled stair treads. Join top and bottom without a lip. Use simple collision shapes and batched top meshes. Add a debug overlay for height, normals, support IDs, blocked edges and path links.

Test walking, sprinting, stopping, jumping, descending and camera tracking from both directions. Recheck feet, ears, contact shadows and foreground fading at both camera limits. Update swim exits to reject cliffs. Check that a drop never traps the player.

**Gate** — Rabbit crosses both ways without popping or clipping. Pip reaches either landing by a valid route, never walks through a cliff and replans when one connector is blocked. Social gestures cannot pass through a solid bank.

### 3. Establish the outdoor tile kit

Start with meadow grass, packed earth, pale cobble, warm brick, timber boards and sand. Author reusable tops and edge pieces in Blender. Include straight, convex, concave and end pieces, a rounded cliff cap, rock face, retaining wall, curb and stair trim. Keep consistent texel scale and origins. Use world-aligned UVs, deterministic variation and blended soft borders for natural finishes. Use crisp courses and optional quarter-turn rotation for brick and timber.

Build a circular cobbled plaza with a leaf medallion as an optional flush inlay, a narrow dirt trail, a wood deck and a grass-to-sand transition. Fade grass tufts under paving. Reuse seasonal tints, snow coverage and wetness. Do not tint masonry like foliage. Surface IDs can later drive footstep sounds and footprints.

**Gate** — Paint across chunk boundaries, reload and compare. No seams, floating edges, z-fighting, repeating grid lines or grass poking through steps. Check daylight, dawn, rain, snow and dusk from gameplay distance.

### 4. Make building and terrain editing safe

First support dragging, rotation, deletion and snapping on raised ground. Test a two-seat log, lamp, market cart footprint and cottage with lights, collisions and door animation. Resolve exit position from the exterior threshold after relocation. Preserve the existing indoor editor.

Then add Build → Ground with Paint, Erase finish, Raise, Lower, Level to sample, Stairs and Ramp. Offer single-cell, brush and rectangle input, visible contours, a translucent preview and clear invalid-cell reasons. Keep object selection separate from painting. Commit on release, cancel without changes, and group edits for undo.

Reject edits under actors, occupied seats, buildings, bridge ends, protected shores and essential routes. Validate access to home, town hall and spawn before committing. Do not erase props or move residents automatically. Rebuild only dirty chunks and refresh active routes.

**Gate** — Dragging a large footprint across a cliff fails predictably. An interrupted stroke changes nothing. Repeated edits and undo restore the same terrain, props and paths.

### 5. Save, recover and measure

Design the schema in phase 1. The terrace shipped in v2. The world editor uses v3. Store layout ID, seed, generator revision, changed chunks, surface IDs, connectors and object anchors. Migrate v1 in memory as the original layout with no terrain changes. Preserve the original file. Validate bounds, finite coordinates, IDs, connector endpoints and reachability before swapping worlds. Write to a temporary file, verify it, then replace the destination with backup recovery.

Test malformed data, missing catalog IDs, save/load/undo, deleted stairs, bridge decks and an old cottage save. Measure frame time, physics, draw calls and route rebuilds against phase 1 during continuous painting and multiple-agent traversal. Record target hardware and worst frames. Avoid per-tile nodes and full-map rebuilds on cursor movement.

**Gate** — A clean reload reproduces the exact edited terrain and valid paths. Invalid saves leave the current world untouched. No visible stalls during brush preview.

### 6. Validate the village before detailed buildings

Use the [village drafts](../references/drafts/village/README.md) as the visual brief. Prototype only footprints and paths first.

| District | Terrain test |
| --- | --- |
| River approach | Bridge lands flush with the entry path. The clock tower remains visible. |
| Town square | One broad level plaza, offset fountain, clear festival center, accessible notice board and town hall. |
| Market street | Level pads on both sides, a cart and two villagers passing, entrances clear of stall queues. |
| Lantern Lane | Raised terraces with gardens, lit landings and a loop back to the square. |

Capture the same route at both camera limits in Godot 4.8 Forward+. Compare side by side with the four proposed references. Check silhouette, playable width, material transitions and blocked sightlines. Resolve the conflicting fountain positions in favor of the offset square view for this prototype. Confirm the footprint and tier height in play before building the permanent town hall or expanding housing.
