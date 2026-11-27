#!/usr/bin/env python3
"""Build App Store screenshots from raw simulator captures.

Capture sources (one 6.9" iPhone, one 13" iPad) into /tmp/shots:
  phone|pad - 1-list, 2-seat, 3-editor, 4-insights  (.png)
then run: python3 Scripts/make-screenshots.py

Emits every iPhone/iPad size App Store Connect accepts, one folder per size,
so the folder name always matches the slot you drag into.
"""
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "AppStore", "Screenshots")
SHOTS = "/tmp/shots"
SF = "/System/Library/Fonts/SFNS.ttf"
TOP, MID, BOTTOM = (4, 33, 31), (6, 62, 56), (11, 139, 122)

SCREENS = [
    ("1-list", "Know what's due", "Your whole household, sorted by what needs replacing next."),
    ("2-seat", "Car seats expire", "Count down the stamp on the shell — not the day you bought it."),
    ("3-editor", "Set it once", "53 presets, or your own interval — days, weeks, months, years."),
    ("4-insights", "See the pattern", "What you've logged, month by month, plus what needs attention."),
]
SHEET_SCREENS = {"3-editor", "4-insights"}

# (folder, source prefix, canvas, source crop for sheets)
SIZES = [
    ("iPhone-1320x2868", "phone", (1320, 2868), 212),
    ("iPhone-1290x2796", "phone", (1290, 2796), 207),
    ("iPhone-1260x2736", "phone", (1260, 2736), 202),
    ("iPhone-1284x2778", "phone", (1284, 2778), 206),
    ("iPhone-1242x2688", "phone", (1242, 2688), 199),
    ("iPhone-1206x2622", "phone", (1206, 2622), 193),
    ("iPhone-1179x2556", "phone", (1179, 2556), 188),
    ("iPhoneDuo-1398x2034", "phone", (1398, 2034), 224),
    ("iPhoneDuo-2007x2853", "phone", (2007, 2853), 321),
    ("iPad-2064x2752", "pad", (2064, 2752), 860),
    ("iPad-2048x2732", "pad", (2048, 2732), 853),
]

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

def compose(src, out, canvas, title, subtitle, crop=0):
    W, H = canvas
    scale = W / 1320.0
    img = background(W, H)

    shot = Image.open(src).convert("RGB")
    if crop:
        shot = shot.crop((0, int(crop * scale), shot.width, shot.height))
    shot_w = int(W * 0.894)
    shot = shot.resize((shot_w, int(shot.height * shot_w / shot.width)), Image.LANCZOS)

    tsize, ssize = int(84 * scale), int(42 * scale)
    cap_top = int(150 * scale)
    radius = int(44 * scale)
    x = (W - shot_w) // 2
    y = cap_top + tsize + ssize + int(shot_w * 0.13)

    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        [x - 10, y + 18, x + shot_w + 10, y + shot.height], radius=radius, fill=(0, 0, 0, 150))
    img = Image.alpha_composite(img.convert("RGBA"),
                                shadow.filter(ImageFilter.GaussianBlur(max(12, W // 35)))).convert("RGB")
    img.paste(shot, (x, y), top_rounded_mask(shot.width, shot.height, radius))

    d = ImageDraw.Draw(img)
    for text, weight, yy, fill in ((title, "Bold", cap_top, (255, 255, 255)),
                                   (subtitle, "Regular", cap_top + tsize + int(34 * scale), (214, 240, 236))):
        f = font(int(tsize if weight == "Bold" else ssize), weight)
        tw = d.textlength(text, font=f)
        d.text(((W - tw) / 2, yy), text, font=f, fill=fill)
    img.save(out, optimize=True)
    return img.size

for folder, prefix, canvas, sheet_crop in SIZES:
    os.makedirs(os.path.join(OUT, folder), exist_ok=True)
    for slug, title, sub in SCREENS:
        src = f"{SHOTS}/{prefix}-{slug}.png"
        if not os.path.exists(src):
            raise SystemExit(f"missing capture: {src}")
        compose(src, os.path.join(OUT, folder, f"{slug}.png"), canvas, title, sub,
                sheet_crop if slug in SHEET_SCREENS else 0)
    print(f"{folder}: {len(SCREENS)} screenshots at {canvas[0]}x{canvas[1]}")
