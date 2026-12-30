# Matching the reference art

Required for any Cozy Campfire work that changes what the player sees. The goal is a Godot frame that could sit beside the reference image and look like the same world. Passing tests and "it reads clearly" are separate, lower bars.

## 1. Open the art

Find the subject in [references/TARGETS.md](../../references/TARGETS.md) and open every image in its row at full size with your image viewer. Reading the filename or the description is not enough. If the row lists only proposals (rank 3), also open one rank 1 image that shows the same materials. Then open a crop of just your subject.

If an image already covers the subject, that image is the reference. Make a new labelled proposal only for designs no image shows.

## 2. Write the targets before building

List 8 to 12 things you can see in the image and could check in a capture. Cover each group:

- **Shape:** outline, the largest masses, how far edges bow, sag or bulge
- **Proportion:** ratios measured in pixels on the reference, such as roof to wall or post width to post height, and size against Rabbit
- **Parts:** what is there and how many, such as stripes, scallops, tile rows, spokes
- **Surface:** what each material does up close, such as woven strips, wool fibres, carved grain
- **Colour:** one reference pixel per main material
- **Contrast:** where the darkest darks sit, such as seams between planks, gaps under goods and grain. Engine renders of this game tend to come out paler and flatter than the art, wood above all
- **Setting:** contact shadow, planting at the base, light direction

Write "awning ends in one deep round scallop per stripe, as long as half the stripe width". Do not write "cozy striped awning".

## 3. Capture and compare

Take a baseline capture first. Add a review camera that matches the reference's angle and crop, and keep it fixed for every pass. Match time of day and weather. Then run:

```
python3 skills/campfire-review/scripts/compare.py REFERENCE CAPTURE -o OUT.png \
  --ref-box X,Y,W,H --cap-box X,Y,W,H --patch "timber:REFX,REFY:CAPX,CAPY"
```

Box both images tightly around the subject. Open OUT.png and mark every target **match**, **close** or **miss**, naming what differs. Check the grey row for missing darks. For colours, compare similarly lit spots. Look into a hue gap over 10 degrees or a lightness gap over 10 points.

## 4. Fix the biggest difference, then repeat

Order the misses by how much they change the picture: outline and proportion, then large colour areas, then missing parts, then surface, then small detail. Fix the top ones at their source, recapture with the same camera and compare again. Small detail never makes up for a wrong outline.

After your last fix, give the comparison image to a fresh agent if you can start one. Ask only: "List the ten most visible differences between left and right, largest first." Do not share your own verdict. Fix what it finds that belongs to your subject. If you cannot start one, answer that question yourself from the image, not from memory of the code.

Finally check the normal gameplay camera and the high view. Matching a close-up is no use if the player never sees it.

## 5. When to stop

Finished means no target is a **miss**, except where one of these blocks it:

- a tool or source that is not available here
- a gameplay rule, such as a clear path, the fixed camera heading or readable faces
- a decision that belongs to the user

Name the blocker beside each remaining miss. **A difference you can describe and could fix is work to do, not a note for the report.** If you must stop earlier, say "partial" and list what is unfixed. Never call it done.

| Thought | What to do |
| --- | --- |
| "It reads clearly as a stall, good enough for the demo" | Readable is the minimum. Check the targets. |
| "I'll list the missing weave under remaining differences" | You know how to add it. Add it. |
| "I compared by eye" | Run compare.py and open the result. |
| "The tests pass" | Tests cannot see. Riverbend passed with its clock tower out of view. |
| "They want it soon" | Fix the largest miss first, then report "partial" honestly. |
| "It matches the rest of the game" | The game has known gaps. Match the art. |

## 6. Report

Give the images you opened, the target list with its final marks, the number of passes, the last comparison image, and each remaining miss with its blocker. Save unmodified captures under references/gameplay and the comparison under references/reviews. Never edit or replace reference art.
