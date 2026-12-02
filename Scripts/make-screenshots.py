#!/usr/bin/env python3
"""Build App Store screenshots from raw simulator captures.

Capture sources (one 6.9" iPhone, one 13" iPad) into /tmp/shots:
  phone|pad - 1-list, 2-seat, 3-add, 4-insights, 5-premium  (.png)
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
TOP, MID, BOTTOM = (12, 14, 30), (38, 46, 120), (86, 98, 224)

# slug, eyebrow, title lines, accent word, subtitle, chips [(text, dot colour, x, y)] (x,y = fraction of canvas)
SCREENS = [
    ("1-list", "REMINDERS", ["Know what's", "due next"], "due next",
     "Your whole household, sorted by what needs replacing.",
     [("3 overdue", (226, 73, 90), 0.64, 0.385)]),
    ("2-seat", "EXPIRY DATES", ["Car seats", "expire too"], "expire too",
     "Count down the stamp on the shell, not the purchase date.",
     [("Overdue by 61 days", (226, 73, 90), 0.58, 0.40)]),
    ("3-add", "50+ PRESETS", ["Add in", "one tap"], "one tap",
     "Filters, brushes, batteries and more, or set your own.",
     [("Every 3 months", (79, 91, 224), 0.60, 0.395)]),
    ("4-insights", "INSIGHTS", ["See the", "pattern"], "pattern",
     "What you've replaced, month by month, and what's next.",
     [("On track", (47, 182, 127), 0.64, 0.40)]),
]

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

def background(W0, H0, variant):
    f0 = 4
    w, h = W0 // f0, H0 // f0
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
    img = strip.resize((w, h), Image.BICUBIC).convert("RGBA")
    # soft colour blooms, position alternates per screen
    for (cx, cy, r, col, a) in (
            (0.85 if variant % 2 else 0.15, 0.30, 0.55, (126, 131, 232), 120),
            (0.20 if variant % 2 else 0.80, 0.78, 0.60, (76, 192, 222), 70)):
        g = Image.new("L", (w, h), 0)
        ImageDraw.Draw(g).ellipse([w * (cx - r / 2), h * (cy - r / 3), w * (cx + r / 2), h * (cy + r / 3)], fill=a)
        g = g.filter(ImageFilter.GaussianBlur(w // 7))
        img = Image.composite(Image.new("RGBA", (w, h), col + (255,)), img, g)
    # fine concentric rings behind the phone
    ring = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    rd = ImageDraw.Draw(ring)
    cx, cy = w * (0.5), h * 0.58
    for i in range(1, 6):
        r = w * (0.34 + i * 0.16)
        rd.ellipse([cx - r, cy - r, cx + r, cy + r], outline=(255, 255, 255, 16), width=max(1, w // 400))
    return Image.alpha_composite(img, ring).resize((W0, H0), Image.BICUBIC)

def shadow_layer(size, box, radius, blur, alpha, offset=0):
    sh = Image.new("RGBA", size, (0, 0, 0, 0))
    x0, y0, x1, y1 = box
    ImageDraw.Draw(sh).rounded_rectangle([x0, y0 + offset, x1, y1 + offset], radius=radius, fill=(0, 0, 0, alpha))
    return sh.filter(ImageFilter.GaussianBlur(blur))

def glass(img, box, radius, fill, outline, width):
    lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(lay).rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)
    img.alpha_composite(lay)

def draw_chip(img, text, dot, x, y, scale):
    d = ImageDraw.Draw(img)
    f = font(int(46 * scale), "Bold")
    tw = d.textlength(text, font=f)
    padx, h = int(34 * scale), int(104 * scale)
    w = int(tw + padx * 2 + 52 * scale)
    box = (x, y, x + w, y + h)
    img.alpha_composite(shadow_layer(img.size, box, h // 2, int(26 * scale), 120, int(14 * scale)))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle(box, radius=h // 2, fill=(255, 255, 255, 255))
    r = int(15 * scale)
    d.ellipse([x + padx, y + h // 2 - r, x + padx + 2 * r, y + h // 2 + r], fill=dot + (255,))
    d.text((x + padx + 2 * r + int(18 * scale), y + h // 2), text, font=f, fill=(20, 24, 50), anchor="lm")

def wipe_error(im):
    px = im.load()
    w, h = im.size
    rows = []
    for y in range(h - 1, int(h * 0.45), -1):
        hit = sum(1 for x in range(int(w * 0.2), int(w * 0.8), 3)
                  if px[x, y][0] > 120 and px[x, y][2] > 80 and px[x, y][0] - px[x, y][1] > 40)
        if hit > 3:
            rows.append(y)
            if len(rows) > 1 and rows[-2] - y > 12:
                rows.pop()
                break
    if rows:
        for y in range(min(rows) - 8, max(rows) + 9):
            c = px[3, y]
            for x in range(w):
                px[x, y] = c
    return im

def compose(src, out, canvas, spec, idx, is_pad):
    slug, eyebrow, lines, accent, sub, chips = spec
    W, H = canvas
    scale = W / 1320.0
    img = background(W, H, idx)
    d = ImageDraw.Draw(img)

    # eyebrow pill
    ef = font(int(34 * scale), "Bold")
    ew = d.textlength(eyebrow, font=ef) + int(70 * scale)
    eh = int(72 * scale)
    ex, ey = (W - ew) / 2, int(150 * scale)
    glass(img, [ex, ey, ex + ew, ey + eh], eh // 2, (255, 255, 255, 34), (255, 255, 255, 90), max(2, int(2 * scale)))
    d.text((W / 2, ey + eh / 2), eyebrow, font=ef, fill=(214, 220, 255), anchor="mm")

    # title: line 1 gradient-filled white, accent line on a gradient highlight pill
    tsize = int(128 * scale)
    tf = font(tsize, "Heavy")
    ty = ey + eh + int(50 * scale)
    for ln in lines:
        tw = d.textlength(ln, font=tf)
        if ln == accent:
            padx, pady = int(56 * scale), int(14 * scale)
            bx0, bx1 = (W - tw) / 2 - padx, (W + tw) / 2 + padx
            by0, by1 = ty - pady, ty + int(tsize * 1.12) + pady
            bw, bh = int(bx1 - bx0), int(by1 - by0)
            grad = Image.new("RGBA", (bw, bh))
            gp = grad.load()
            for gx in range(bw):
                k = gx / max(1, bw - 1)
                c = tuple(int((61, 73, 225)[i] + ((76, 192, 222)[i] - (61, 73, 225)[i]) * k) for i in range(3))
                for gy in range(bh):
                    gp[gx, gy] = c + (255,)
            gm = Image.new("L", (bw, bh), 0)
            ImageDraw.Draw(gm).rounded_rectangle([0, 0, bw - 1, bh - 1], radius=bh // 3, fill=255)
            img.alpha_composite(shadow_layer(img.size, (int(bx0), int(by0), int(bx1), int(by1)), bh // 3,
                                             int(30 * scale), 150, int(16 * scale)))
            img.paste(grad, (int(bx0), int(by0)), gm)
            d = ImageDraw.Draw(img)
            glass(img, [bx0, by0, bx1, by1], bh // 3, None, (255, 255, 255, 110), max(2, int(3 * scale)))
            d.text((W / 2, ty + int(tsize * 0.04)), ln, font=tf, fill=(255, 255, 255), anchor="ma")
            ty = by1 + int(8 * scale)
        else:
            tm = Image.new("L", (W, int(tsize * 1.3)), 0)
            ImageDraw.Draw(tm).text((W / 2, 0), ln, font=tf, fill=255, anchor="ma")
            gr = Image.new("RGBA", tm.size)
            gpx = gr.load()
            for gy in range(tm.height):
                k = min(1, gy / (tsize * 1.1))
                c = tuple(int((255, 255, 255)[i] + ((190, 200, 255)[i] - 255) * k) for i in range(3))
                for gx in range(0, tm.width):
                    gpx[gx, gy] = c + (255,)
            img.paste(gr, (0, int(ty)), tm)
            d = ImageDraw.Draw(img)
            ty += int(tsize * 1.24)
    # subtitle in a glass card with a sparkle badge
    sf = font(int(42 * scale), "Medium")
    sw_t = d.textlength(sub, font=sf)
    ch = int(112 * scale)
    cw = int(min(W * 0.92, sw_t + 190 * scale))
    cx0, cy0 = (W - cw) // 2, int(ty + 40 * scale)
    sbox = (cx0, cy0, cx0 + cw, cy0 + ch)
    glass(img, sbox, ch // 2, (255, 255, 255, 30), (255, 255, 255, 90), max(2, int(2 * scale)))
    d = ImageDraw.Draw(img)
    br = int(30 * scale)
    bcx, bcy = cx0 + int(26 * scale) + br, cy0 + ch // 2
    d.ellipse([bcx - br, bcy - br, bcx + br, bcy + br], fill=(126, 131, 232, 255))
    q = int(16 * scale); d.polygon([(bcx, bcy - q), (bcx + q // 3, bcy - q // 3), (bcx + q, bcy), (bcx + q // 3, bcy + q // 3), (bcx, bcy + q), (bcx - q // 3, bcy + q // 3), (bcx - q, bcy), (bcx - q // 3, bcy - q // 3)], fill=(255, 255, 255))
    d.text((bcx + br + int(24 * scale), bcy), sub, font=sf, fill=(236, 239, 255), anchor="lm")
    top = cy0 + ch + int(70 * scale)

    # device
    shot = Image.open(src).convert("RGB")
    if slug == "5-premium":
        shot = wipe_error(shot)
    sw = int((0.86 if is_pad else 0.80) * W)
    shot = shot.resize((sw, int(shot.height * sw / shot.width)), Image.LANCZOS)
    bez = int(0.020 * sw)
    sr = int(sw * (0.045 if is_pad else 0.125))
    fx, fy = (W - sw) // 2 - bez, top
    frame_box = (fx, fy, fx + sw + 2 * bez, fy + shot.height + 2 * bez + 400)
    img.alpha_composite(shadow_layer(img.size, frame_box, sr + bez, int(W / 22), 190, int(40 * scale)))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle(frame_box, radius=sr + bez, fill=(10, 11, 22, 255))
    d.rounded_rectangle([fx + 3, fy + 3, frame_box[2] - 3, frame_box[3]], radius=sr + bez - 3,
                        outline=(110, 118, 170, 255), width=max(3, int(4 * scale)))
    m = Image.new("L", shot.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, shot.width, shot.height + sr], radius=sr, fill=255)
    img.paste(shot.convert("RGBA"), (fx + bez, fy + bez), m)
    if not is_pad:
        iw, ih = int(sw * 0.282), int(sw * 0.082)
        ix = fx + bez + (sw - iw) // 2
        iy = fy + bez + int(sw * 0.027)
        ImageDraw.Draw(img).rounded_rectangle([ix, iy, ix + iw, iy + ih], radius=ih // 2, fill=(0, 0, 0, 255))

    for text, dot, cx, cy in chips:
        draw_chip(img, text, dot, int(W * cx), fy + int(sw * 0.34), scale)
    img.convert("RGB").save(out, optimize=True)
    return img.size

for folder, prefix, canvas, _ in SIZES:
    os.makedirs(os.path.join(OUT, folder), exist_ok=True)
    for i, spec in enumerate(SCREENS):
        src = f"{SHOTS}/{prefix}-{spec[0]}.png"
        if not os.path.exists(src):
            raise SystemExit(f"missing capture: {src}")
        compose(src, os.path.join(OUT, folder, f"{spec[0]}.png"), canvas, spec, i, prefix == "pad")
    print(f"{folder}: {len(SCREENS)} screenshots at {canvas[0]}x{canvas[1]}")
