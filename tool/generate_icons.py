#!/usr/bin/env python3
"""Generates the original Talking Cat app icons with Pillow.

Draws an original orange kitten face (ears, cream muzzle, blue eyes,
pink nose, whiskers, forehead stripes) on a teal-to-green gradient.
Everything is drawn at 4x and downscaled with LANCZOS for smoothness.

Outputs into assets/icon/:
  ic_launcher_{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}.png          48..192
  ic_launcher_round_{...}.png                                same, circular
  ic_launcher_foreground_{...}.png                           108..432,
      transparent adaptive-icon foreground, face in the safe zone
"""
import math
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "icon")
SS = 4  # supersampling factor

DENSITIES = ["mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi"]
LAUNCHER_SIZES = [48, 72, 96, 144, 192]
FOREGROUND_SIZES = [108, 162, 216, 324, 432]

TEAL = (13, 178, 190)
GREEN = (74, 205, 120)
ORANGE = (249, 154, 58)
ORANGE_DARK = (214, 110, 30)
CREAM = (255, 243, 222)
PINK = (249, 130, 160)
PINK_DARK = (226, 92, 128)
BLUE = (43, 132, 216)
BLUE_DARK = (24, 78, 150)
BROWN = (92, 52, 28)
WHITE = (255, 255, 255)


def gradient(size):
    """Vertical teal -> green gradient, slightly diagonal."""
    small = Image.new("RGB", (1, 256))
    for y in range(256):
        t = y / 255.0
        small.putpixel(
            (0, y),
            tuple(round(TEAL[i] + (GREEN[i] - TEAL[i]) * t) for i in range(3)),
        )
    img = small.resize((size, size), Image.BILINEAR).convert("RGBA")
    # Soft lighter bubbles in the corners for a playful feel.
    overlay = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    for cx, cy, r in [(0.10, 0.14, 0.13), (0.90, 0.10, 0.09),
                      (0.88, 0.88, 0.15), (0.08, 0.90, 0.08)]:
        d.ellipse(
            [(cx - r) * size, (cy - r) * size, (cx + r) * size, (cy + r) * size],
            fill=(255, 255, 255, 42),
        )
    return Image.alpha_composite(img, overlay)


def draw_cat(img, cx, cy, w):
    """Draws the kitten face centred at (cx, cy); w = head width in px.

    The full face (ear tips to chin) spans roughly 0.98 * w vertically,
    centred on cy.
    """
    d = ImageDraw.Draw(img, "RGBA")
    u = w / 100.0  # one unit = 1% of head width

    def pt(x, y):
        return (cx + x * u, cy + y * u)

    def box(x0, y0, x1, y1):
        return [cx + x0 * u, cy + y0 * u, cx + x1 * u, cy + y1 * u]

    outline = max(2, round(2.2 * u))

    # ---- ears (behind the head) -------------------------------------
    for side in (-1, 1):
        ear = [pt(side * 46, -18), pt(side * 40, -52), pt(side * 12, -38)]
        d.polygon(ear, fill=ORANGE, outline=ORANGE_DARK, width=outline)
        inner = [pt(side * 39, -24), pt(side * 36, -44), pt(side * 20, -35)]
        d.polygon(inner, fill=PINK)
        # ear tuft
        d.line([pt(side * 40, -52), pt(side * 44, -58)],
               fill=ORANGE_DARK, width=outline)

    # ---- head --------------------------------------------------------
    d.ellipse(box(-50, -42, 50, 46), fill=ORANGE,
              outline=ORANGE_DARK, width=outline)

    # ---- forehead stripes -------------------------------------------
    for x, length in [(-16, 13), (0, 16), (16, 13)]:
        d.line([pt(x, -40), pt(x, -40 + length)],
               fill=ORANGE_DARK, width=max(2, round(4.5 * u)))
    # cheek stripes
    for side in (-1, 1):
        for dy in (2, 12):
            d.line([pt(side * 48, dy), pt(side * 38, dy + 3)],
                   fill=ORANGE_DARK, width=max(2, round(3.5 * u)))

    # ---- cream muzzle ------------------------------------------------
    d.ellipse(box(-27, 8, 27, 44), fill=CREAM)
    d.ellipse(box(-13, 30, 13, 47), fill=CREAM)  # chin

    # ---- blush --------------------------------------------------------
    for side in (-1, 1):
        d.ellipse(box(side * 36 - 8, 12, side * 36 + 8, 23),
                  fill=(255, 170, 190))

    # ---- eyes (big blue, with highlights) ----------------------------
    for side in (-1, 1):
        ex = side * 21
        d.ellipse(box(ex - 11, -20, ex + 11, 8), fill=WHITE,
                  outline=BROWN, width=max(2, round(2 * u)))
        d.ellipse(box(ex - 8.5, -17, ex + 8.5, 5), fill=BLUE)
        d.ellipse(box(ex - 8.5, -17, ex + 8.5, -4), fill=(30, 95, 175))
        d.ellipse(box(ex - 4, -11, ex + 4, 3), fill=(28, 24, 34))  # pupil
        d.ellipse(box(ex - 5.5, -15, ex - 0.5, -9), fill=WHITE)
        d.ellipse(box(ex + 2.5, -3, ex + 5.5, 0), fill=WHITE)
        # upper eyelid line + lashes
        d.arc(box(ex - 12, -22, ex + 12, 6), start=185, end=355,
              fill=BROWN, width=max(2, round(3 * u)))
        for a in (-38, -14, 12):
            rad = math.radians(a - 90)
            x0 = ex + 11.5 * math.cos(rad)
            y0 = -7 + 14 * math.sin(rad)
            x1 = ex + 15 * math.cos(rad)
            y1 = -7 + 17.5 * math.sin(rad)
            d.line([pt(x0, y0), pt(x1, y1)], fill=BROWN,
                   width=max(2, round(2.4 * u)))

    # ---- nose + mouth --------------------------------------------------
    nose = [pt(-7, 15), pt(7, 15), pt(0, 23)]
    d.polygon(nose, fill=PINK_DARK)
    d.ellipse(box(-7.5, 12.5, 7.5, 19), fill=PINK)
    d.ellipse(box(-4.5, 13.5, -0.5, 16.5), fill=(255, 205, 220))
    d.line([pt(0, 22), pt(0, 27)], fill=BROWN, width=max(2, round(2.2 * u)))
    # little "w" mouth
    d.arc(box(-13, 20, 0, 34), start=15, end=165, fill=BROWN,
          width=max(2, round(2.6 * u)))
    d.arc(box(0, 20, 13, 34), start=15, end=165, fill=BROWN,
          width=max(2, round(2.6 * u)))
    # tiny tongue peeking out
    d.pieslice(box(-6, 26, 6, 40), start=0, end=180, fill=PINK)

    # ---- whiskers -------------------------------------------------------
    for side in (-1, 1):
        for dy, tilt in [(-4, -5), (2, 0), (8, 6)]:
            d.line(
                [pt(side * 24, 20 + dy), pt(side * 52, 20 + dy + tilt)],
                fill=WHITE,
                width=max(2, round(2.0 * u)),
            )


def render(size, kind):
    """kind: 'launcher' (rounded square), 'round' (circle),
    'foreground' (transparent adaptive foreground)."""
    s = size * SS
    if kind == "foreground":
        img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        # Face inside the adaptive-icon safe zone (central ~61% circle):
        # head width 54% of canvas, ears/chin within the circle too.
        draw_cat(img, s / 2, s * 0.52, s * 0.54)
    else:
        img = gradient(s)
        draw_cat(img, s / 2, s * 0.53, s * 0.74)
        mask = Image.new("L", (s, s), 0)
        md = ImageDraw.Draw(mask)
        if kind == "round":
            md.ellipse([0, 0, s, s], fill=255)
        else:
            md.rounded_rectangle([0, 0, s - 1, s - 1],
                                 radius=round(s * 0.22), fill=255)
        img.putalpha(mask)
    return img.resize((size, size), Image.LANCZOS)


def main():
    os.makedirs(OUT, exist_ok=True)
    written = []
    for density, size, fg_size in zip(DENSITIES, LAUNCHER_SIZES,
                                      FOREGROUND_SIZES):
        jobs = [
            (f"ic_launcher_{density}.png", render(size, "launcher")),
            (f"ic_launcher_round_{density}.png", render(size, "round")),
            (f"ic_launcher_foreground_{density}.png",
             render(fg_size, "foreground")),
        ]
        for name, img in jobs:
            path = os.path.join(OUT, name)
            img.save(path, "PNG", optimize=True)
            written.append((name, img.size, os.path.getsize(path)))
    for name, size, nbytes in written:
        print(f"{name:38s} {size[0]}x{size[1]:<5d} {nbytes} bytes")
    print(f"{len(written)} icons written to {OUT}")


if __name__ == "__main__":
    main()
