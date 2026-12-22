"""Draws the themed icon layer (icon/monochrome.png) and the Play icon (docs/store/graphics/icon-512.png)
with Pillow, from the same mark as the launcher icon."""
import os
from PIL import Image, ImageDraw

BG = (184, 58, 58, 255)
WHITE = (245, 245, 248, 255)
RED = (235, 80, 80, 255)
GOLD = (250, 220, 80, 255)
CLEAR = (0, 0, 0, 0)
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


def mark(d, s, flag, disc):
    u = s / 12.0
    d.rectangle([3.4 * u, 2.2 * u, 4.1 * u, 10.2 * u], fill=WHITE)
    left = 4.1 if flag != WHITE else 4.4
    d.polygon([(left * u, 2.6 * u), (9.4 * u, 2.6 * u), (8.0 * u, 4.6 * u), (9.4 * u, 6.6 * u), (left * u, 6.6 * u)], fill=flag)
    d.ellipse([5.4 * u, 3.6 * u, 7.0 * u, 5.6 * u], fill=disc)


def main():
    big = 2048
    icon = Image.new("RGBA", (big, big), BG)
    mark(ImageDraw.Draw(icon), big, RED, GOLD)
    out = os.path.join(ROOT, "docs", "store", "graphics")
    os.makedirs(out, exist_ok=True)
    icon.resize((512, 512), Image.LANCZOS).save(os.path.join(out, "icon-512.png"))
    # Android tints only the alpha, so gaps stand in for the colours.
    big = 1728
    inner = Image.new("RGBA", (int(big * 0.62), int(big * 0.62)), CLEAR)
    mark(ImageDraw.Draw(inner), inner.size[0], WHITE, CLEAR)
    mono = Image.new("RGBA", (big, big), CLEAR)
    o = (big - inner.size[0]) // 2
    mono.paste(inner, (o, o), inner)
    mono.resize((432, 432), Image.LANCZOS).save(os.path.join(ROOT, "icon", "monochrome.png"))


if __name__ == "__main__":
    main()
