---
name: campfire-review
description: "Use when making Cozy Campfire look like its reference art, and for concept sheets, visual benchmarks, art direction, material and lighting passes, animation review, or comparing Godot gameplay against approved references. Includes a Windows Godot test and capture helper."
---

# Visual Review

Find the project containing game/project.godot, art/ and references/. Read AGENTS.md, docs/VISUAL-STANDARDS.md and references/README.md. Check current user direction before carrying forward an older design. Preserve approved art, original captures, editable sources and unrelated changes.

## Establish the comparison

**Required:** follow [the matching loop](MATCHING.md). It sets how to choose the image, write targets, compare with [compare.py](scripts/compare.py) and decide when to stop. When reviewing work someone else made, do not accept a list of fixable differences as finished.

Inspect the relevant approved view and the current game. For content no image covers, create a proposed scene plus a detail or interaction view before modeling. Use image generation for concepts when available. Keep proposals clearly labeled. Store studies in references/concepts or references/drafts, unmodified Godot frames in references/gameplay by feature, and side-by-side HTML boards or comparisons in references/reviews. Never present a concept as an engine result.

Set a concrete target. Identify the most important silhouette, scale in rabbit heights, route or interaction, lighting direction and likely failure. Match camera, zoom, pose, time, season and weather across revisions. Save a baseline. Compare the largest difference first, correct it at the source, recapture after each significant pass and inspect again. Continue while a visible, fixable discrepancy remains. Keep a short record of what changed, tests and remaining gaps.

## Judge what the player sees

- At roughly 550 pixels wide, identify the actor, action, next destination and usable object. Also inspect full resolution for seams, texture stretching, floating supports and light leaks. Check normal gameplay and the highest and lowest views. For animation scrub contact and recovery, then watch at speed.
- Use tactile miniature materials with broad value separation plus fine surface detail. Separate fur, cloth, knit, wood, stone and leather under game lighting. Avoid flat cutout foliage or noisy fur masking the face. Test near occluders, seasonal variation, shadows and LOD while scrolling. Fade only foreground obstructions smoothly.
- Dawn stays clear, with a warm horizon, pale aqua sky and cooler shadows. Preserve neutral stones and fur. Avoid green ambient wash and heavy fog. Indoors, compare light pools against actual window locations, vary daylight by hour, preserve contact shadows and avoid washed-out textiles. Check roof beams, arches and door access.
- Small social gestures, visible errands and different destinations make a square feel busy. Keep an open event area, legible storefront signs, distinct yards and enough space for two villagers to pass a cart. Treat town concepts as proposals until approved.

## Run evidence checks

Use the bundled [Windows PowerShell runner](scripts/check.ps1) with a trusted project. Supply the absolute project root and Godot 4.8 console executable. It copies game without its cache to a fresh temporary directory, isolates APPDATA, imports assets and retains logs and captures in the printed results folder. Check disk space before repeat runs. A new copy is made each time. Test scripts execute project code. Review their paths and dependencies first.

From the skill folder in PowerShell, set $root and $engine to the two paths, then run `& ./scripts/check.ps1 -Project $root -Godot $engine -Tests rig,polish,social`. Add `-Render` and pick an image-producing test such as soul, terrace or home for visual evidence. Use `-Frames` for tests needing more than 4200 frames. Confirm the log names Forward+ and inspect the actual saved files. A zero exit code alone can hide assertions, parse errors or a timeout. Some capture-only scripts have no PASS marker. Investigate warnings instead of equating them with success.

On macOS or Linux use [check.sh](scripts/check.sh) instead: `scripts/check.sh PROJECT GODOT --jobs 4 smoke whole_scene`. Add `--render` for captures.

If running directly, use an isolated copy, import first, set a fresh save directory, then run Godot with `--path game --fixed-fps 60 --script res://tests/NAME.gd`. Add --headless for logic checks. Never overwrite the project’s baseline images with a test run. When shipping, verify the installed files and report which changes were staged, installed or pushed.
