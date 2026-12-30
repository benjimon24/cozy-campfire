"""Tiling wool strokes for the villagers' felt: python3 art/felt_curls.py

The sprite sheet covers fur and cloth in short curled fibres, some lighter and
some darker than the dye. pip.gdshader and pip_coat.gdshader lay this over the
base colour. Mid grey leaves the dye alone. One tile spans half a metre.
"""
import math, pathlib, random
from PIL import Image, ImageDraw, ImageFilter

SIZE, OVER = 512, 2
rng = random.Random(31)
side = SIZE * OVER
sheet = Image.new('L', (side, side), 128)
draw = ImageDraw.Draw(sheet)
for i in range(3400):
    x, y = rng.uniform(0, side), rng.uniform(0, side)
    turn, bend = rng.uniform(0, math.tau), rng.uniform(-.17, .17)
    drift = rng.uniform(-.012, .012)
    path = [(x, y)]
    for step in range(rng.randint(9, 20)):
        x += math.cos(turn) * 5.5
        y += math.sin(turn) * 5.5
        turn += bend
        bend += drift
        path.append((x, y))
    tone = rng.choice((rng.randint(158, 226), rng.randint(158, 226), rng.randint(52, 98)))
    for dx in (-side, 0, side):
        for dy in (-side, 0, side):
            draw.line([(px + dx, py + dy) for px, py in path], fill=tone, width=rng.choice((4, 5)), joint='curve')
# Blur across the seam, then keep the middle tile.
wide = Image.new('L', (side * 3, side * 3))
for i in range(9):
    wide.paste(sheet, (i % 3 * side, i // 3 * side))
wide = wide.crop((side // 2, side // 2, side * 5 // 2, side * 5 // 2)).filter(ImageFilter.GaussianBlur(1.3))
tile = wide.crop((side // 2, side // 2, side * 3 // 2, side * 3 // 2)).resize((SIZE, SIZE), Image.LANCZOS)
mean = sum(tile.getdata()) / SIZE ** 2
tile = tile.point(lambda v: max(0, min(255, round(v + 128 - mean))))
out = pathlib.Path(__file__).resolve().parents[1] / 'game/models/folk/felt_curls.png'
tile.save(out)
print('wrote', out, 'mean', round(mean))
