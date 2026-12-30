# Milestone 1  |  The river clearing

Original milestone brief. See the [current roadmap](ROADMAP.md) for implementation status.

[Living design document](https://docs.google.com/document/d/1uEvyDQIj30m4YDfgBfr1MJrBJghaZ6D8a5TBXZ4Fv7s/edit?tab=t.0#heading=h.qdepk87wjj40) · sections 3, 7, 9, 10 and appendices A–B

Build one offline clearing that works at two camera heights. The starter measures 20 × 16 m. Keep that footprint adjustable until we can judge the rabbit against the cottage door and bench. The current layout tests movement and scale. The final composition needs a river bend, fire circle and open play space.

## Reference shots

| Approved image | What to build | Review at 16:9 |
| --- | --- | --- |
| Handcrafted River Island Village-1 | Curve a turquoise channel between layered rock banks. Put the cottage high left, a short timber bridge near centre and a waterfall behind it. | From aerial view, trace a continuous route from cottage to clearing. Keep banks, crossing and empty placement space distinct without outlines. |
| Rabbit's Cozy Village Campfire-2 | Keep the rabbit and rolled pack low left. Frame the stone fire ring with a canopy and lantern on the left and a log bench on the right. Leave a gap to see the water. | In follow view, check that ears clear the focal action, wood catches warm side light and the distant bank softens while faces stay sharp. |
| Red Panda's Playful Meadow Kickoff | Reserve a diagonal strip of worn earth for the ball, with the goal on the right and pale field marks. Cluster flowers, crates and picnic cloth at the edges. | Read the ball against the turf through its whole arc. Check the goal opening from both cameras and leave a clear run-up. |

## Build order and exit checks

1. **Check the blockout in Forward+.** Walk the perimeter, press against the cottage, switch cameras beside each tree and place benches near edges. Record obstructed views. Add camera obstruction handling and a safe shoreline. Replace silent placement failure with a footprint preview using the same shape query. Pass when walking, switching and undo work without losing sight of the player or overlapping props.
2. **Build the Blender kit.** Start with one bevelled turf lip, exposed stone course, corner, ramp and bridge. Test collision seams before repeating pieces. Replace the primitive cottage with a rounded doorway, scalloped roof and timber trim. Group leaf clumps into broad crowns. Give the rabbit large ears, small paws and a readable backpack. Check silhouettes in flat light before texturing.
3. **Light the three shots.** Establish shared matte clay, wood, grass and water materials. Use warm cream and terracotta against leaf greens. Add shallow edge foam, small ripples, contact shadows and a restrained fire glow. Keep aerial depth of field off. Save matching screenshots at 1280 × 720 with controls hidden. Record GPU, frame times and draw calls for each shot before setting a performance budget. Review beside the PNGs before approving the benchmark.
4. **Prove the first playset.** Extract placement to a scene-local service with stable instance IDs. Share the affordance component between a rigid ball and static props. A goal Area3D accepts kickable or throwable bodies and emits one score per crossing. Test a second tagged object, an untagged crate, re-entry and undo. Keep visual responses separate from scoring.
5. **Extend creation after the visual review.** Add the ten-archetype, ten-adjective subset with Appendix A validation. Resolve synonyms to definitions, keep mutable claims on instances and enforce the two-modifier cap. Test that manual and typed placement produce equivalent objects. Defer villager utility decisions, persistent snapshots and networking until these local contracts are stable.

The river pass now includes an editable Blender landscape, two walkable banks, a bridge, a cottage, vegetation, a distant cascade and animated water. See [art pipeline](../art/README.md). Materials, occlusion handling and performance profiling remain open. The seat component supports one action with two slots. Before adding nap or sit animations, define mutually exclusive reservations and release claims on interruption or removal.
