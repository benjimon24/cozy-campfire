#!/usr/bin/env python3
"""Put a reference and a Godot capture side by side at equal subject height.

compare.py REFERENCE CAPTURE -o OUT.png [--ref-box X,Y,W,H] [--cap-box X,Y,W,H] [--patch NAME:RX,RY:CX,CY]...

Boxes crop each image to the same subject. Coordinates are pixels in the original files.
Rows in OUT: full size, 550-pixel preview, grey values.
Each --patch prints the median colour of a 13-pixel square at one point in each image. Needs Pillow.
"""
import argparse
import colorsys
from pathlib import Path
from PIL import Image, ImageDraw


def box(text):
    x, y, w, h = map(int, text.split(","))
    return x, y, x + w, y + h


def patch(text):
    name, a, b = text.split(":")
    return name, tuple(map(int, a.split(","))), tuple(map(int, b.split(",")))


def load(path, crop):
    image = Image.open(path).convert("RGB")
    if crop:
        if crop[0] < 0 or crop[1] < 0 or crop[2] > image.width or crop[3] > image.height:
            raise SystemExit(f"Box {crop} is outside {path}, which is {image.width} x {image.height}")
        image = image.crop(crop)
    return image


def tall(image, height):
    return image.resize((max(1, round(image.width * height / image.height)), height), Image.LANCZOS)


def median(path, point):
    x, y = point
    image = Image.open(path).convert("RGB")
    if not (6 <= x < image.width - 6 and 6 <= y < image.height - 6):
        raise SystemExit(f"Patch {point} is outside {path}, which is {image.width} x {image.height}")
    raw = image.crop((x - 6, y - 6, x + 7, y + 7)).tobytes()
    return tuple(sorted(raw[k::3])[len(raw) // 6] for k in range(3))


def describe(rgb):
    h, l, s = colorsys.rgb_to_hls(*(c / 255 for c in rgb))
    return "#%02x%02x%02x hue %3d light %2d sat %2d" % (*rgb, h * 360, l * 100, s * 100)


p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
p.add_argument("reference", type=Path)
p.add_argument("capture", type=Path)
p.add_argument("-o", "--out", type=Path, required=True)
p.add_argument("--ref-box", type=box)
p.add_argument("--cap-box", type=box)
p.add_argument("--patch", type=patch, action="append", default=[])
a = p.parse_args()
if a.out.resolve() in (a.reference.resolve(), a.capture.resolve()):
    raise SystemExit("OUT must not overwrite an input")

pair = [load(a.reference, a.ref_box), load(a.capture, a.cap_box)]
full = [tall(i, 640) for i in pair]
small = [i.resize((550, max(1, round(i.height * 550 / i.width))), Image.LANCZOS) for i in pair]
grey = [tall(i, 320).convert("L").convert("RGB") for i in pair]
rows = [("full size", full), ("550-pixel preview", small), ("grey values", grey)]
gap, band = 12, 22
width = max(sum(i.width for i in r) + gap for _, r in rows)
sheet = Image.new("RGB", (width, sum(max(i.height for i in r) + band for _, r in rows)), "white")
draw, y = ImageDraw.Draw(sheet), 0
for label, row in rows:
    draw.text((4, y + 5), f"REFERENCE | {label}", fill="black")
    draw.text((row[0].width + gap + 4, y + 5), "GODOT", fill="black")
    sheet.paste(row[0], (0, y + band))
    sheet.paste(row[1], (row[0].width + gap, y + band))
    y += band + max(i.height for i in row)
sheet.save(a.out)
print(f"Wrote {a.out}")
for name, r, c in a.patch:
    print(f"{name}\n  reference {describe(median(a.reference, r))}\n  godot     {describe(median(a.capture, c))}")
