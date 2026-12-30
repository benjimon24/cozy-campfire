# Garden terrace · first playable milestone

[Current roadmap](ROADMAP.md)

From the commons between the football meadow and Shell Cove, walk north between the flower bed and cherry tree at X 30. Cross the rope bridge. The steps and the grassy incline reach the same 1.5 m lawn. Sit on the log with E. Pip visits when Rabbit is on the terrace and can join an available log when his routine allows.

In outdoor build mode (Ctrl), click **Terrace** to move the camera there. This does not teleport Rabbit. Open **Tiles** and choose a finish. Drag to paint half-metre cells on either flat lawn. **Restore** restores the generated path or grass. Release to commit one stroke, Z to undo, Esc to cancel and return to props. Choose an object to return to placement. Save island and Load latest include ground edits.

## Scope and checks

This is an authored 20 × 16 m garden with fixed connectors. It is the first milestone of [the terrain plan](TERRAIN-PLAN.md). The old island still uses bank polygons. The [world editor](WORLD-EDITOR.md) now supports sculpting and painting on eligible island ground and placing new stairs and ramps. The patch uses a small paint texture and shared ground queries. The placement footprint test is intentionally conservative near rails. It does not guarantee every route remains open after placing furniture.

The [review board](../references/reviews/terrace.html) compares the proposal and actual gameplay. Review the approach, high view, paving and shared seat. The concept is provisional.

## Reproduce

From the project root, rebuild the trim with Blender 4.5 LTS using `blender -b -P art/terrace.py`. This regenerates art/Terrace.blend and game/terrain/trim.glb, so preserve manual edits before rebuilding. Import in Godot 4.8. Run `godot --headless --path game --fixed-fps 60 --script res://tests/terrace.gd --quit-after 3700` and look for PASS terrace. Omit --headless to capture images. Test snapshots use a dedicated user directory.

The editor now writes v3 snapshots and reads v1 and v2. Version 2 snapshots store a terrace-1 layout identifier and sparse finish IDs. V1 files remain readable and receive default garden fixtures. Prior builds do not load v2. Keep a v1 snapshot when testing older builds.
