# Cozy Campfire

[Roadmap and documentation](docs/ROADMAP.md) · [Editor guide](docs/WORLD-EDITOR.md) · [Terrain art plan](docs/CLIFF-ART-PLAN.md)

Open game/project.godot in Godot 4.8 stable and press F5. The landscape is visible in the editor. Play to activate collision, rabbit animation and landscape shaders. See [the Blender pipeline](art/README.md). Forward+ needs a compatible graphics device.

Walk or swim with WASD. Hold Shift to sprint and press Space to jump. Press Space while swimming to hop out of the water briefly. Swim into a clear bank to climb out. Right-drag vertically to tilt the outdoor camera. Indoors you can also drag sideways to orbit. Scroll to zoom and middle-click to reset. C switches aerial view outdoors. The curved horizon is visual only. Placement and physics follow the terrain height without visual curvature. Click World settings at the top right to choose day, dawn, dusk or night, all four seasons, and clear, cloudy, rain, windy, snow or fog weather. The island starts with an automatic 24-minute day, one minute to the hour, and rotating weather. Select an explicit time or weather in World Settings to override it. Use the Auto button for each to return to the simulation. Seasons remain manual. Winter coats upward-facing surfaces in snow and changes plant colors. Rain darkens surfaces and creates water ripples. Wind increases canopy movement. E interacts with the nearest seat, lantern, campfire or villager. Meet Pip, the red panda, across the bridge. Pip follows a route around the meadow and takes breaks at interesting props.

Open World settings > Controls for the full input guide. Ctrl opens the world editor. Use Objects for props, Terrain for elevation and connectors, and Tiles for paving. Click an existing prop to select it or drag it to move. Edit props keeps empty clicks from placing anything. Duplicate copies the selected prop for placement. Delete removes it. Q and E rotate 45 degrees, and E still interacts during play. Z undoes placements, moves, turns and deletions. Occupied seats are protected.

G toggles snapping. Click the spacing button for quarter, half or full metre spacing. Pan with WASD and zoom with the wheel. Use Hide leaves to reach objects under the canopy. Esc or right-click cancels a selection, then closes the notebook. Ctrl closes it directly. Edit the original clearing, including each log, the firepit, lamp, mushrooms and firewood. Fences, flower beds, shrubs, all 15 ground-level trees and loose starter props are editable too. Fixed bridges stay in place. Paint a path with Tiles or adjust the land with Terrain. Pan with WASD if the notebook covers a prop. Island snapshots preserve changes to starter props and newly placed objects.

See [the visual library](references/README.md) and [art review standards](docs/VISUAL-STANDARDS.md) before creating content.

## Shell Cove
Go east across the commons bridge. E collects a nearby shell or casts at the waterline. Use Ctrl and select Sandcastle to build one. Wait for the float to dip and press E again within 1.36 seconds. Walk away to cancel. Press B indoors or outdoors to browse your collection. Tab cycles filters, arrows select an item and B or Escape closes the bag. Shells return after 145 seconds of active island play. Ctrl opens the editor for moving or removing castles. Pip makes morning trips and joins daytime visits.

## Cottage and conversations
E opens the cottage door. Use E at the inside door to step outside again. In the cottage, Ctrl opens the decorator. Floor, Wall and Ceiling select what you can place and pick. Small objects on shelves belong to the Wall layer. Right-click clears selection.

Press E near a villager to talk. Movement pauses and the camera frames the pair. Use E to advance, Escape to leave, or the dialogue buttons.

## Riverbend food
In game/riverbend/riverbend.tscn, press E at a stall, bed, cart, bakery or mushroom to gather, and at the stove to cook. Press G while talking to give a dish. B opens the bag with Beach, Food and Dishes tabs. Supper is at about 17:30. See [Village life](docs/VILLAGE-LIFE.md) for recipes and how villagers decide.

## Camera decision — outdoor comfort

Keep the outdoor camera facing north (world −Z). Horizontal mouse motion has no effect, including during the aerial view. Retain pitch and zoom. The sky comes into view by bending distant scenery down ahead of the player. Every point at a given depth receives the same displacement across the width of the island.

The goal is to reduce the sensation of vertigo. A radial bend made the sides of the island roll during sideways walks and camera turns. A stable horizon gives the player a consistent visual reference while crossing bridges, running east or west, and swimming. Avoid adding sideways curvature or automatic yaw when changing outdoor camera behavior.

The visual bend in `game/models/bend.gdshaderinc` starts two metres ahead and fades out at high angles. Ground under and behind the rabbit, collisions, and the placement editor retain physical terrain heights. Indoors the floor is flat and full orbit is available for inspecting furnishings.

To check this decision, run `tests/horizon.gd` in Godot and visually inspect a lateral crossing at low pitch. Verify that horizontal drags leave heading unchanged, vertical drags reveal sky, and the two ends of a horizontal fence at the same depth stay level.

## Honey Cottage

Open the notebook with Ctrl, select the cottage and drag it. Q and E turn the cottage in quarter turns. Leave clear land for the foundation and front step. Move nearby props or use a finer grid if placement is blocked. Press E by the front door in play mode. The current benchmark opens just the living room. Press E at the arched oak door on the left wall to leave. The island clock and weather continue indoors.

Ctrl or Decorate opens the interior editor. Choose a piece, then click to place it. Drag a furnishing on the quarter-metre grid or click it and then click its destination. Release over blocked space to cancel. Use Q and E to rotate, right-click to cancel, Delete to remove and Z to undo. Use Finish to cycle through six color treatments. Middle-drag in Decorate mode to see another wall. Wall items attach to the wall you click and Q or E transfers a selected wall item between walls. Hang pendants and vines from the ceiling. Click a table, shelf, sill, bookcase or mantel to put small pieces on it. They move with their support. Removing the support removes its contents too, with Z to undo. Upholstery, shelf books and built-in decorations on a model are part of that piece.

Choose width, depth and a rectangular, L or T plan. The exterior stays the same size. Earlier multi-room data is retained separately from the new lounge.

After leaving, use Save island in the notebook to keep your changes between sessions. Load latest restores the newest manual snapshot and creates a backup of the current island.

Run art/furnish.py in Blender with factory startup to rebuild game/models/furnishings.glb. The shared furniture names are used in snapshots and interior.gd.

## Development

- game/island.tscn assembles the environment, player, camera and object container. island.gd owns placement history. river.gd builds collision from the landscape layout.
- game/player separates physics from camera framing. Forward is negative Z. Keep the character origin at the feet.
- game/builder.gd manages the outdoor world editor. game/island.gd owns placement, collisions and E interactions. game/objects/panda.gd uses a local AStarGrid2D for meadow routes.
- game/art.gd supplies temporary shapes and caches paints within each builder. Replace the visual children as the art kit lands.
- Keep Blender sources in art/ alongside game/. Export selected meshes as GLB under game/models/. Use one metre per Godot unit, applied scale, a ground pivot and a separate collision shape. Check the first export against the 2 m bench before building the kit.

From the project root with Godot on PATH, run this debug check and look for PASS island smoke.

```
godot --headless --path game --script res://tests/smoke.gd --fixed-fps 60 --quit-after 3600
```

See [the milestone plan](docs/MILESTONE.md) for visual targets and acceptance checks.







## Magical Notebook

Press Ctrl and click the entry field. Type a noun with zero, one or two modifiers, then press Enter or Create. Place the preview with a click. The tile list shows all 16 base objects. Synonyms include football, net, chair, box, lamp and tree.

Try giant pink ball, bouncy football, spooky cherry tree, tiny bench, golden guitar, heavy crate or fiery frozen apple. The ten modifiers are giant, tiny, fiery, frozen, spooky, bouncy, heavy, pink, golden and blue. Size changes the object and collision. Heavy and bouncy affect ball physics. Fiery and frozen together steam. Giant and tiny cancel.

For soccer, place a goal with the opening facing the player and a ball a few metres in front. Approach the ball from behind, face the goal and press E to kick. The ball returns home after scoring or falling into water. Pip plays with balls near goals in the meadow. E also plays guitars and eats apples.

Debug checks include res://tests/builder_test.gd and res://tests/kickoff.gd. Use the same flags as smoke.gd. The showcase can be recorded at 30 fps using res://tests/showcase.gd.

## Village commons and villagers

Cross the second bridge east of Pip's meadow to reach the larger commons. It has a second campfire, shared log seating, flowers, a reading area, music and a picnic area. The two original islands are still playable.

The active cast is the rabbit and Pip. Set extra_villagers on the island root to bring back Rowan, Bram, Clover and Hazel for testing. Their schedules and models remain available. The villagers and portrait tests enable them explicitly.

`res://tests/villagers.gd` checks the new bridge, routines, interactions and Pip's evening trip. Run with `--quit-after 2400`.

## Camera visibility

The follow and aerial cameras fade only foreground scenery that crosses the view of the rabbit. Objects close to the rabbit stay opaque. The fade starts at roughly 3.1 metres towards the follow camera, or 5.5 metres in aerial view. The notebook keeps its separate build view. Collisions are unchanged.

Run `res://tests/sightline.gd` at 60 fixed frames per second to check obstruction handling. Use `res://tests/canopy_walk.gd` for a short camera walkthrough.
