# Cozy Campfire roadmap

**Current focus — Riverbend buildings.** All five terrain art passes are playable. The Riverbend layout is walkable and its routes pass. The town hall, both market stalls, notice board, bakery, tailor, four Lantern Lane homes, fountain, paved square, waterline and street furniture are modelled. All of them can be placed, moved and saved from the editor. “Playable” describes the local Godot build. It does not imply release or final art approval.

## Where the game stands

| Area | Playable today | Still open |
| --- | --- | --- |
| River island | Campfire clearing, cottage exterior, meadow, commons, garden terrace and Shell Cove. Fishing, shells, a bag and placeable props. | Check the route at the highest follow angle and in aerial view. Measure performance on slower hardware. Only an Apple M1 Pro has been profiled. |
| Characters | Rabbit and Pip share animation and expression systems. Movement, seating, conversations, routines and spontaneous reactions work in the play area. Tilly, Marigold, Barley, Rowan, Fennel, Juniper and Bruno walk rounds in Riverbend on the same rig. | The bird, penguin and owl on the sheet need bodies of their own. Villagers do not enter buildings or have homes. |
| Cottage | One furnished living room with time-sensitive window lighting, adjustable footprint and floor, wall and ceiling decoration. | Additional room types and floors remain outside this benchmark. |
| World editor | Objects, Terrain and Tiles tabs. Raise, lower and flatten, place stairs and ramps, paint square or diagonal paths, undo and save. | Protected areas stay fixed. Players can still cut off routes. Automatic connectivity protection remains open. |
| World simulation | Automatic clock and weather, manual overrides, four selectable seasons, seasonal foliage and snow. | Check material readability through lighting and weather transitions. |

## Terrain art sequence

1. **Playable** · Sculpted fieldstone faces with moss and flowers.
2. **Playable** · Rounded corners, staggered joints and stone supports for grass ramps.
3. **Playable** · Stitched turf, grass tufts, vines and seasonal wildflowers.
4. **Playable** · [Timber and paving review](../references/reviews/timber.html). Timber foundations replace stone under stairs. Four rounded posts frame each newly placed flight. Painted cobbles and the garden path have bevelled geometry.
5. **Checked** · [Whole-scene validation](CLIFF-ART-PLAN.md#5-validate-the-complete-scene). [Review board](../references/reviews/whole-scene.html). Rabbit and Pip climb and return, saves and undo restore the layout, and brush strokes no longer stall. Snow now leaves the stitch line visible.

## Now — Riverbend

The layout is playable in its own scene, game/riverbend/riverbend.tscn. Open it in Godot and press F6. It keeps separate saves and leaves the main island unchanged. [Review board](../references/reviews/riverbend.html).

- **Checked.** The clock tower shows from the bridge and square. Festival space stays open beside the offset fountain. Streets are 3 m wide and the ramps and lane 3.6 m. Rabbit reaches every door and stall. The loop survives losing either hill route, undo and reload.
- **Playable.** Town hall, peach stall, flower cart, notice board, bakery, tailor, four Lantern Lane homes, squirrel fountain and ring-laid square, modelled from the [village studies](../references/drafts/village/README.md). [Art review](../references/reviews/riverbend-art.html).
- **Editable.** Every village building and prop is in the spawn menu and can be moved, turned, copied, deleted, undone and saved. See the [editor guide](WORLD-EDITOR.md#objects).
- **Dressed.** The bank has rocks, foam and overhanging turf. Lamps, fences, flower beds, carts, signs, bunting and bushes line the streets. The user approved the signpost, lane sign and harvest wagon on 2026-12-30. An arched timber bridge crosses the channel, with room to swim beneath it, and shoals of fish circle near the banks. [Shore and street review](../references/reviews/riverbend-street.html).
- **Lived in.** Ten villagers from the sprite sheet work the stalls, bake, sew, deliver, garden, draw maps, mend things and play music. They greet each other, talk to Rabbit and rest at night. [Townsfolk review](../references/reviews/townsfolk.html).
- **Expressive.** Rabbit, Pip and every villager share forty expressions. Villagers have moods, answer Rabbit, join dances, react to weather and carry umbrellas in the rain. Expressions have sounds. Friendship and moods are saved. [Guide](EXPRESSIONS.md), [review](../references/reviews/expressions.html).
- **Choosing.** Villagers pick what to do from what nearby objects offer, their needs and their character. Their daily rounds stay as habits. [Guide](VILLAGE-LIFE.md).
- **Fed.** Six ingredients, six dishes, a stove with a short stirring game, gifts, a tomato bed and one shared supper a day. A day now lasts 24 minutes, one minute to the hour. The dishes, tomato bed, outdoor kitchen and cooking card are proposals. [Review](../references/reviews/food.html).
- **Next.** Not chosen. Candidates are villagers remembering gifts and missed meals, and a first life goal: Bruno hosting a town supper.
- **Open.** The horizon bend warps deep buildings. Carts do not move, so only widths were checked. The ramps and lane are now 2.6 m clear at their narrowest. At 1080p on an M1 Pro the square, shops and lane take 13.1 to 15.5 ms of GPU time from the normal and high cameras, under the 16.7 ms for sixty frames a second. The kitchen adds up to 0.7 ms and a full supper takes 15.1 ms. There is little room to spare.

The studies are proposals. Additional biome studies are concepts, not playable districts.

## Project documents

- [Village life](VILLAGE-LIFE.md) covers decisions, needs, cooking and supper.
- [World editor guide](WORLD-EDITOR.md) covers controls, protected areas and saves.
- [Terrain art plan](CLIFF-ART-PLAN.md) and [visual standards](VISUAL-STANDARDS.md) define the visual checks.
- [Terrain design](TERRAIN-PLAN.md), [garden terrace](TERRACE.md) and [original river milestone](MILESTONE.md) preserve the earlier design decisions and acceptance criteria.
- [Art pipeline](../art/README.md) and [visual library](../references/README.md) index source assets and comparisons.

Update this page when a feature becomes playable, a validation step passes or a decision changes. Link the relevant gameplay evidence and keep future proposals separate.