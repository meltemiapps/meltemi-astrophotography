#!/usr/bin/env python3
"""Puts pictures side by side: sheet.py <out.png> <height> <picture>..."""
import sys
from PIL import Image
out, h, *files = sys.argv[1:]; h = int(h)
ims = [Image.open(f).convert("RGB") for f in files]; ims = [i.resize((round(i.width * h / i.height), h), Image.LANCZOS) for i in ims]
gap = 24; s = Image.new("RGB", (sum(i.width for i in ims) + gap * (len(ims) + 1), h + 2 * gap), (9, 30, 52)); x = gap
for i in ims: s.paste(i, (x, gap)); x += i.width + gap
s.save(out)
