# Cozy Campfire roadmap

**Current focus — terrain art pass 4 is playable.** Timber stairs and dimensional paving are in the working project. The next step is to validate the full island scene before building Riverbend. “Playable” describes the local Godot build. It does not imply release or final art approval.

## Where the game stands

| Area | Playable today | Still open |
| --- | --- | --- |
| River island | Campfire clearing, cottage exterior, meadow, commons, garden terrace and Shell Cove. Fishing, shells, a bag and placeable props. | Check the full route at both camera limits and measure performance. |
| Characters | Rabbit and Pip share animation and expression systems. Movement, seating, conversations, routines and spontaneous reactions work in the play area. | More villagers remain outside the active cast. Review group navigation before adding crowds. |
| Cottage | One furnished living room with time-sensitive window lighting, adjustable footprint and floor, wall and ceiling decoration. | Additional room types and floors remain outside this benchmark. |
| World editor | Objects, Terrain and Tiles tabs. Raise, lower and flatten, place stairs and ramps, paint square or diagonal paths, undo and save. | Protected areas stay fixed. Players can still cut off routes. Automatic connectivity protection remains open. |
| World simulation | Automatic clock and weather, manual overrides, four selectable seasons, seasonal foliage and snow. | Check material readability through lighting and weather transitions. |

## Terrain art sequence

1. **Playable** · Sculpted fieldstone faces with moss and flowers.
2. **Playable** · Rounded corners, staggered joints and stone supports for grass ramps.
3. **Playable** · Stitched turf, grass tufts, vines and seasonal wildflowers.
4. **Playable** · [Timber and paving review](../references/reviews/timber.html). Timber foundations replace stone under stairs. Four rounded posts frame each newly placed flight. Painted cobbles and the garden path have bevelled geometry.
5. **Next** · [Whole-scene validation](CLIFF-ART-PLAN.md#5-validate-the-complete-scene). Compare the same route at rabbit height, normal play distance and editor height. Capture daylight, dawn, rain and winter. Record frame times, draw calls and memory while painting a dense three-tier layout. Verify movement, Pip’s route, save and undo across transitions.

## After validation — Riverbend prototype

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