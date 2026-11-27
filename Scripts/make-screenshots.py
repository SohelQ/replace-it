#!/usr/bin/env python3
"""Build App Store screenshots from raw simulator captures.

1. Capture on a 6.9" iPhone and a 13" iPad:
     xcrun simctl launch <udid> com.jupy.replaceit -demo                      # list
     xcrun simctl launch <udid> com.jupy.replaceit -demo -demo-open "Car seat"
     xcrun simctl launch <udid> com.jupy.replaceit -demo -demo-add -demo-edit hvac-filter
     xcrun simctl launch <udid> com.jupy.replaceit -demo -demo-insights
   saving them as /tmp/shots/{phone,pad}-{1-list,2-seat,3-editor,4-insights}.png
2. Run this script: python3 Scripts/make-screenshots.py
Outputs to AppStore/Screenshots/{6.9-inch,iPad-13-inch}/ at the exact pixel
sizes App Store Connect requires.
"""
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHOTS = "/tmp/shots"
SF = "/System/Library/Fonts/SFNS.ttf"
TOP, MID, BOTTOM = (4, 33, 31), (6, 62, 56), (11, 139, 122)

def font(size, weight="Bold"):
    f = ImageFont.truetype(SF, size)
    try:
        f.set_variation_by_name(weight)
    except Exception:
        pass
    return f

def background(w, h):
    strip = Image.new("RGB", (1, 512))
    px = strip.load()
    for y in range(512):
        t = y / 511
        if t < 0.55:
            k = t / 0.55
            c = tuple(int(TOP[i] + (MID[i] - TOP[i]) * k) for i in range(3))
        else:
            k = (t - 0.55) / 0.45
            c = tuple(int(MID[i] + (BOTTOM[i] - MID[i]) * k) for i in range(3))
        px[0, y] = c
    bg = strip.resize((w, h), Image.BICUBIC)
    glow = Image.new("L", (w, h), 0)
    ImageDraw.Draw(glow).ellipse([w * 0.05, h * 0.18, w * 0.95, h * 0.78], fill=90)
    glow = glow.filter(ImageFilter.GaussianBlur(w // 8))
    return Image.composite(Image.new("RGB", (w, h), (38, 220, 205)), bg,
                           glow.point(lambda v: int(v * 0.55)))

def top_rounded_mask(w, h, r):
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, w, h + r], radius=r, fill=255)
    return m

def compose(src, out, canvas, shot_w, title, subtitle, cap_top, tsize, ssize, radius, crop=0):
    W, H = canvas
    img = background(W, H)
    shot = Image.open(src).convert("RGB")
    if crop:
        shot = shot.crop((0, crop, shot.width, shot.height))
    shot = shot.resize((shot_w, int(shot.height * shot_w / shot.width)), Image.LANCZOS)
    x, y = (W - shot_w) // 2, cap_top + tsize + ssize + int(shot_w * 0.13)

    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        [x - 10, y + 18, x + shot_w + 10, y + shot.height], radius=radius, fill=(0, 0, 0, 150))
    img = Image.alpha_composite(img.convert("RGBA"),
                                shadow.filter(ImageFilter.GaussianBlur(38))).convert("RGB")
    img.paste(shot, (x, y), top_rounded_mask(shot.width, shot.height, radius))

    d = ImageDraw.Draw(img)
    for text, f, yy, fill in ((title, font(tsize, "Bold"), cap_top, (255, 255, 255)),
                              (subtitle, font(ssize, "Regular"), cap_top + tsize + 34, (214, 240, 236))):
        tw = d.textlength(text, font=f)
        d.text(((W - tw) / 2, yy), text, font=f, fill=fill)
    img.save(out, optimize=True)

SCREENS = [
    ("1-list", "Know what's due", "Your whole household, sorted by what needs replacing next."),
    ("2-seat", "Car seats expire", "Count down the stamp on the shell — not the day you bought it."),
    ("3-editor", "Set it once", "53 presets, or your own interval — days, weeks, months, years."),
    ("4-insights", "See the pattern", "What you've logged, month by month, plus what needs attention."),
]
SHEET_CROPS = {"3-editor": 750, "4-insights": 750}   # skip the dimmed backdrop above sheets

for slug, title, sub in SCREENS:
    compose(f"{SHOTS}/phone-{slug}.png",
            f"{ROOT}/AppStore/Screenshots/6.9-inch/{slug}.png",
            (1320, 2868), 1180, title, sub, 150, 84, 42, 44,
            (sheet_crop_phone := 212) if slug in SHEET_CROPS else 0)
    compose(f"{SHOTS}/pad-{slug}.png",
            f"{ROOT}/AppStore/Screenshots/iPad-13-inch/{slug}.png",
            (2064, 2752), 1760, title, sub, 165, 108, 52, 52,
            110 + (SHEET_CROPS.get(slug, 0) ))
print("screenshots written to AppStore/Screenshots/")
