# Cozy Campfire roadmap

**Current focus — the Riverbend prototype.** All five terrain art passes are playable and the whole-scene check passes. The next step is to lay out temporary Riverbend footprints. “Playable” describes the local Godot build. It does not imply release or final art approval.

## Where the game stands

| Area | Playable today | Still open |
| --- | --- | --- |
| River island | Campfire clearing, cottage exterior, meadow, commons, garden terrace and Shell Cove. Fishing, shells, a bag and placeable props. | Check the route at the highest follow angle and in aerial view. Measure performance on slower hardware. Only an Apple M1 Pro has been profiled. |
| Characters | Rabbit and Pip share animation and expression systems. Movement, seating, conversations, routines and spontaneous reactions work in the play area. | More villagers remain outside the active cast. Review group navigation before adding crowds. |
| Cottage | One furnished living room with time-sensitive window lighting, adjustable footprint and floor, wall and ceiling decoration. | Additional room types and floors remain outside this benchmark. |
| World editor | Objects, Terrain and Tiles tabs. Raise, lower and flatten, place stairs and ramps, paint square or diagonal paths, undo and save. | Protected areas stay fixed. Players can still cut off routes. Automatic connectivity protection remains open. |
| World simulation | Automatic clock and weather, manual overrides, four selectable seasons, seasonal foliage and snow. | Check material readability through lighting and weather transitions. |

## Terrain art sequence

1. **Playable** · Sculpted fieldstone faces with moss and flowers.
2. **Playable** · Rounded corners, staggered joints and stone supports for grass ramps.
3. **Playable** · Stitched turf, grass tufts, vines and seasonal wildflowers.
4. **Playable** · [Timber and paving review](../references/reviews/timber.html). Timber foundations replace stone under stairs. Four rounded posts frame each newly placed flight. Painted cobbles and the garden path have bevelled geometry.
5. **Checked** · [Whole-scene validation](CLIFF-ART-PLAN.md#5-validate-the-complete-scene). [Review board](../references/reviews/whole-scene.html). Rabbit and Pip climb and return, saves and undo restore the layout, and brush strokes no longer stall. Snow now leaves the stitch line visible.

## Next — Riverbend prototype

Use the [four village studies](../references/drafts/village/README.md) to lay out temporary footprints before modelling buildings. Start at the bridge, pass through the square and market, climb Lantern Lane and return to the square.

- Keep the clock tower visible from the approach and reserve open festival space around an offset fountain.
- Check that Rabbit, Pip and a cart can pass stalls and reach shop doors.
- Provide a second route from the uphill houses. Test the loop after editing, undo and reload.

Only then refine the town hall, marketplace, shops and homes. Village landmarks and additional biome studies are concepts. They are not playable districts yet.

## Project documents

- [World editor guide](WORLD-EDITOR.md) covers controls, protected areas and saves.
- [Terrain art plan](CLIFF-ART-PLAN.md) and [visual standards](VISUAL-STANDARDS.md) define the visual checks.
- [Terrain design](TERRAIN-PLAN.md), [garden terrace](TERRACE.md) and [original river milestone](MILESTONE.md) preserve the earlier design decisions and acceptance criteria.
- [Art pipeline](../art/README.md) and [visual library](../references/README.md) index source assets and comparisons.

Update this page when a feature becomes playable, a validation step passes or a decision changes. Link the relevant gameplay evidence and keep future proposals separate.