# River island art pipeline

Use Blender 4.5 LTS. The first build used portable 4.5.3 with Godot 4.4 Forward+. Run from the cozy-campfire project root, using the full executable paths if needed.

## Edit the scene

Open River.blend in Blender and use Material Preview. Each named mesh groups a set of related shapes. In Edit Mode, hover over one part and press L to select its connected geometry. Keep metre units, Z up and the lawn at Z = 0. Save the source, then run the following command.

```
blender -b art/River.blend --python-exit-code 1 -P art/export.py
```

Return to Godot and let it reimport. The GLB carries the landscape and its materials. Godot adds animated water, lights, player, camera and interactive props. Keep the .glb.import file under version control. Ignore game/.godot/.

## Regenerate from the procedural design

**Back up manual edits first.** The following command replaces River.blend, river.glb and layout.json. The builder uses a fixed random seed.

```
blender -b --factory-startup --python-exit-code 1 -P art/build.py
```

The builder emits shoreline points and obstacle rectangles in Blender XY. Godot maps them to X and negative Z. Manual mesh export preserves the existing layout file. When moving solid features, update their layout entries too. Bridge collision and the gaps in the bank barriers live in game/river.gd. Keep them aligned when moving the crossing. The distant waterfall plateau is scenery.

## Riverbend village

Village.blend holds the town hall, peach stall, fountain, flower cart, notice board, bakery, tailor, four homes, maple, six yard pieces, eight shore pieces, fifteen street pieces and the arched bridge, one top-level collection each. Export hand edits with the first command below. The second rebuilds the source and the models from village.py, village_stall.py, village_fountain.py, village_square.py, village_shops.py, village_homes.py, village_shore.py, village_street.py and village_bridge.py, and replaces manual edits. Shared shapes live in village_kit.py.

```
blender -b art/Village.blend --python-exit-code 1 -P art/export.py
blender -b --factory-startup --python-exit-code 1 -P art/village.py
```

Material names read HEX_FINISH. The number selects a finish in game/models/paint.gdshader. Finishes 13 and 14 are the fountain pool and jets, drawn by game/models/fountain.gdshader. Finish 23 is wet, mossy boulder stone and 24 is foam, drawn by game/models/foam.gdshader. The models go to game/models/riverbend/. Export also merges each model into one thinned mesh named shadow_0, which the game uses only for shadows. It is made on export and is not stored in the Blender file. The square itself is built in the game by game/terrain/plaza.gd.

## Verify

```
godot --headless --path game --import
godot --headless --path game --script res://tests/smoke.gd --fixed-fps 60 --quit-after 500
godot --path game --script res://tests/postcard.gd
```

Look for PASS island smoke. The last command writes follow.png and river.png in the project root. The overview uses a fixed review angle. Check player visibility behind trees and the cottage separately in gameplay. The second pass adds foliage variation, wood grain, stone shading and moving falls.

## River pass 2

The Blender palette names use Glaze plus a six-digit hex value. At runtime game/river.gd maps those names to paint.gdshader and falls.gdshader. Keep the names when editing materials. The cascade uses 4ccccd and the foam uses defefa. The river shader approximates shoreline distance with the same curve as the bank generator. Update the two shader bank calls if the island centres or radii change. The foam is stylized and does not simulate fluid physics.

Godot 4.4 and 4.8 stable both ran the Forward+ benchmark and the gameplay test. The Windows Godot 4.8 executable is in C:\Program Files\Godot. To launch from PowerShell without opening the editor, run the following from cozy-campfire after the initial import.

```powershell
& 'C:\Program Files\Godot\Godot_v4.8-stable_win64.exe' --path .\game
```


## Rabbit and cottage pass

Use Godot 4.8 stable with Forward+. The editable rabbit is in Rabbit.blend. Export the open file with export.py or run the following from the project root.

```
blender -b art/Rabbit.blend --python-exit-code 1 -P art/export.py
```

To regenerate the rabbit from scratch, run Blender in background mode with --factory-startup --python-exit-code 1 -P art/rabbit.py. This overwrites Rabbit.blend and rabbit.glb. The island builder remains separate. Keep the ten pattern collections and their pivot properties for Coat, Head, Eyes, ArmL/R, EarL/R, BootL/R and Satchel. For new pieces copy a nearby piece to retain its pivot and Bunny material. The rabbit_export.py helper groups evaluated pieces by pivot and role, excluding studio fibres. Keep the packed Bunny_Coat image and CoatMap UVs on the head. The Godot rabbit script moves those parts relative to their authored rest positions. The shared Godot skeleton carries rigid parts on named bone attachments. The rabbit shares Pip’s surface shaders. Run Godot with --script res://tests/bunny.gd to check the pivots, blink and imported materials.

Hearth and Hearth Trim contain the cottage details. The window and lantern colors use finish 5 in river.gd. The two porch lights, sunlight, rim light, fog and glow are in island.tscn. The postcard test now writes portrait.png and porch.png in addition to the two landscape views. These are review cameras. C switches the two playable camera modes.

## Campfire clearing

The Blender generator creates Firepit, Camp logs, Camp kit and Bark meshes in River.blend. The clearing centre is (-3.85, -3.13, 0) in Blender. The corresponding Campfire node in island.tscn holds the lights and campfire.gd builds the interaction shapes, moving flame meshes and ember MultiMesh. Keep the log and prop colliders in sync with any Blender layout edits. Tree collision centres come from layout.json.

The seated pose moves the visual model while keeping the player's standing spot reserved. Movement or F releases the seat. The T shortcut previews dusk independently of a world clock. Run tests/clearing.gd with Godot Movie Maker at 30 fps to recreate the 240-frame campfire shot. The postcard script captures campfire, dusk and trees alongside follow, river and portrait.

## Layered canopies and sprint preview

The LeafBlades mesh in River.blend uses curved, folded blades. Preserve the LeafUV map and mesh name when exporting. The leaves.gdshader material shades the veins and animates the tips. The branch crowns and fruit are generated by canopy() in build.py. The layout file remains unchanged.

Use tests/trail.gd at 60 fps for the side view of the sprint and jump. The animation blends from actual movement speed. Tune walk_speed, run_speed, jump_speed and gravity on Player.

## Swimming and sitting

Record tests/swim.gd at 30 fps in Godot Movie Maker for a river crossing and a campfire seating demonstration. The water surface shader receives swimmer position and paddle velocity from Player. The collision shapes for playable islands extend below the surface. Each exit checks the capsule against obstacles. The distant hills and waterfall use submerged barriers in river.gd.

The log owns the seat claim while Player animates its visual child relative to the standing collision body. The hop blends position, turn, limb poses and camera framing. Reversing the motion returns to the same spot.

## Meadow kit

Run build.py to generate the river and the individual kit meshes. The script calls catalog.py after saving the river. Panda.blend and panda.glb are maintained separately. The panda has separate tail and paw pivots. The kit GLBs live in game/models/kit. Their gameplay footprints are in game/island.gd.

## Character drafts and fur

Character-Sprite-Drafts.png is a 12-character visual-development sheet. Use it as an art reference for the next modelling passes. The live Rabbit and Panda meshes remain in Rabbit.blend and Panda.blend. The pair share shaders and have independent Blender sources.

## Commons villagers

The new Fox.blend, Bear.blend, Cat.blend and Owl.blend models are based on the character draft sheet. They reuse the animated Head, Tail, PawL/R and BootL/R pivot names. Export with export.py. The generator creates the third island, east bridge and these characters. Their personalities, schedule locations and initial population are configured in island.gd. villager.gd extends the shared movement, speech bubbles and pathfinding used by Pip.

## Riverbend townsfolk

Tilly, Marigold, Barley, Rowan, Fennel, Juniper, Bruno, Wren, Pebble and Atlas live in art/folk. Rebuild one with `blender -b --factory-startup --python-exit-code 1 -P art/townsfolk.py -- squirrel` (or sheep, dog, fox, raccoon, cat, bear, bird, penguin, owl). A rebuild overwrites hand edits. To keep hand edits, save the .blend and run art/export.py on it. figurine.py holds the shapes shared with Pip and felt_coat.py paints the heads. feathered.py builds the three birds and holds their beaks, wings and feather coats. felt_curls.py draws game/models/folk/felt_curls.png, the matted fibre texture that villagers and umbrellas share.

Each figure keeps Pip's pivots, part names and mouth targets, so chibi_rig.gd and motion.gd need no changes. To add one, give it a palette, head masses, a coat and clothes in townsfolk.py, list it in FOLK in chibi_rig.gd, and add a person with stops to game/riverbend/townsfolk.gd. game/tests/riverbend_folk.gd checks every stop.

pile.py bakes the loose fibres on every figure. The exporter also writes each coat as a PNG beside the GLB. Godot reads that PNG, so commit both. game/tests/coats.gd fails when they differ.

## Expression sounds

expression_sounds.py writes one WAV per expression to game/sounds/expressions. It needs Python with numpy, not Blender.

## Ground noise

game/terrain/ground_noise.exr holds the noise that garden.gdshader once computed per pixel. Redraw it by running game/tests/noise_bake.gd in a window.

## Expression pieces

expressions.py builds Expressions.blend and game/models/expressions.glb: closed eyes, brows, blush, tears and the symbols that float beside a head. Rebuild with `blender -b --factory-startup --python-exit-code 1 -P art/expressions.py`. The [expressions guide](../docs/EXPRESSIONS.md) says how each piece is used and how to add an expression.

## Villager portraits and tree grouping

The four commons villagers use sculpted cheek and snout profiles, a vertex-painted Coat attribute and curved mesh details for their eyes and smiles. The expressions are fixed. Keep the Coat layer connected to the head material named Glaze fffefd when editing the Blender files. The felt shader reads its vertex colors in Godot. The generator in portraits.py is called from catalog.py as part of build.py. Back up manual edits to River.blend and the four commons villager files before regenerating. Use export.py from an open Blender file to export only that model.

For the river, keep the same TreeNN suffix on each playable tree's bark, canopy and leaf meshes. The follow camera groups them by that suffix. Honey Cottage and Hearth meshes share the cottage fade. Background groves keep their original combined meshes.

Run res://tests/portraits.gd with a graphical Godot build for close-ups and a follow-camera shot. The staging positions are only used by the test.

## Pip the red panda

The head uses a 2048 x 1024 sRGB texture called Pip_Coat. The Blender master packs it and the GLB embeds it. Paint the packed image on the CoatMap UV layer to edit the markings, then pack the edited image and save before exporting. Keep the CoatMap node name. The Coat vertex attribute on the head guides the studio fibers. The face texture itself comes from pip_coat.py on a procedural rebuild. Godot imports the embedded map and uses objects/pip_coat.gdshader for the coat, muzzle and ear trim. The other materials still use objects/pip.gdshader.

Panda.blend is Pip's editable master in Blender 4.5. Each pattern piece has a pivot custom property naming its animation driver. Keep that property and the original scene axes. The Head and Tail carry the Coat color attribute. The seven groups are Body, Head, Tail, PawL, PawR, BootL and BootR. The four cameras are Hero, Front, Side and Rear. Select Hero and render with F12 for the reference angle.

The studio uses Cycles, procedural materials and fine hair curves. The pile collection is hidden in the editing viewport and visible during rendering. These curves are a snapshot of the surface. For a major change to the silhouette, regenerate the coat from the source or adjust the curves with the mesh. To edit solid dyes, keep the material's viewport diffuse color in sync with its shader color. The game exporter reads the diffuse color and the Coat layer.

From the project root, export the saved Blender file after making changes.

```
blender -b art/Panda.blend --python-exit-code 1 -P art/export.py
```

The exporter creates temporary meshes at the original animation pivots. It retains panel thickness, binding, pocket stitching, knit ribs, facial geometry and vertex dyes. It excludes cameras, lights, the floor, studio fibers and the tiny stockinette loops. Godot uses objects/pip.gdshader for fabric, fur and eye finishes. The reference sheet supplies a single view, so the back seam, hidden ear surfaces and undersides are interpretations. Pip defaults to the original joyful expression.

Only run this separate command to rebuild the authored Pip scene from the procedural design. It replaces Panda.blend and panda.glb, so save manual edits separately first. The ordinary island builder skips both files.

```
blender -b --factory-startup --python-exit-code 1 -P art/pip.py -- render all
godot --path game --headless --import
godot --path game --fixed-fps 60 --script res://tests/pip.gd --quit-after 410
```

The four Blender renders and gameplay captures go into Pip beside the art and game directories. Gameplay and Wave use the normal follow camera. GamePortrait and Seated use inspection cameras.

## Shared character rig in Godot 4.8

The editable Blender scenes keep their studio materials, hair, pattern pieces and authoring pivots. To export hand edits, save the scene and use art/export.py as above. Running a generator from scratch overwrites manual edits. Both export paths use character_export.py. A standalone GLB carries rigid parts and mouth morphs. Godot builds the Skeleton3D at runtime.

- Preserve the pivot custom property. The exporter uses names for default roles. Give renamed pieces the rig_part custom property to override the role. The exported name is <pivot>Slot<role>. Keep the 11 by 64 muzzle control loops in their original order for the three lip targets. The shirt hems extend under the removable layers during export.
- game/characters/chibi_rig.gd builds the hierarchy and maps head, eyes, brows, ears, tail, hands, limbs and clothes to BoneAttachment3D sockets. Bone names and parents match across both species. Rest offsets and the movement of ears and tails can vary. Hat, Face and HandR are attachment points for future accessories. Add fit data and equipped mesh roles when introducing a species. Do not duplicate character movement scripts for an outfit.
- game/characters/motion.gd blends poses. Controllers supply gait, speed, seat transition, swim and jump state. The player owns movement and Pip owns navigation. Motion alone does not change either character's physics. The four older commons villagers still use the original rigid meshes and are switched off.
- Find the rig through Player/Model.rig or Panda.rig. Use set_expression("surprised", 1.2), play_action("wave"), dress("rabbit") or equip("neck", "pip"). The default smile is happy. The two full looks are rabbit and pip. The overalls replace trousers and vest. Choosing a vest removes overalls. An empty optional slot removes the item. Full looks and individual changes are instance-local.
- World settings > Wardrobe opens the rotating preview. Outfit changes apply immediately. Island saves include validated wardrobe choices. Face and gesture previews are temporary.
- Run Godot with --headless --fixed-fps 60 --script res://tests/rig.gd from game. Run the same test without --headless for comparison images in Rig beside game. Also run tests/bunny.gd and tests/pip.gd before shipping. Check the collar and waistband with outer layers removed, seats, both sides of each full outfit, hand placement and head materials under gameplay lighting.

## Village art

art/village.py builds every Riverbend model and Village.blend. It runs the other village_*.py files in one shared namespace, so give new constants a name no other file uses. village_food.py holds the stove, table, tomato bed, ingredients and dishes. After a rebuild, check that models you did not mean to change are byte-identical to the committed ones.
