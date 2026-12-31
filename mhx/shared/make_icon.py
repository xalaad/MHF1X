"""Draws MHX's icon, the game's carved disc before a network, into mhx/windows/icon.ico and the website. python mhx/shared/make_icon.py

The disc is the game's own picture, which export_web.py takes from your ISO."""
from math import cos, pi, sin
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
DISC = ROOT / "web/public/game/carving.webp"
S, MID = 1024, 512
GOLD, PALE, LINK = "#f0d35a", "#fff6c4", "#8fe07a"
# Every size has its own drawing: (from this size up, nodes, how far out, line, node, the disc's radius, the rim)
FORMS = ((96, 8, 398, 13, 40, 300, 22), (40, 6, 402, 30, 66, 312, 30), (0, 4, 520, 0, 120, 400, 0))


def layer():
    image = Image.new("RGBA", (S, S))
    return image, ImageDraw.Draw(image)


def ground(rim):
    """A green plate with rounded corners, lit in the middle, with a gold rim."""
    plate = Image.composite(Image.new("RGBA", (S, S), "#2a8a45"), Image.new("RGBA", (S, S), "#0a2412"), Image.radial_gradient("L").resize((S, S)).point(lambda v: 255 - v))
    d = ImageDraw.Draw(plate)
    if rim:
        d.rounded_rectangle((10, 10, S - 10, S - 10), 200, outline=GOLD, width=rim)
    mask = Image.new("L", (S, S))
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, S - 1, S - 1), 210, fill=255)
    plate.putalpha(mask)
    return plate


def network(count, out, line, node):
    """Places around the disc, each joined with its neighbours and the one after them."""
    image, d = layer()
    at = [(MID + out * cos(2 * pi * i / count - pi / 2 + pi / count), MID + out * sin(2 * pi * i / count - pi / 2 + pi / count)) for i in range(count)]
    for i in range(count):
        for step, colour in ((2, "#4fae5a"), (1, LINK)):
            if line:
                d.line((at[i], at[(i + step) % count]), fill=colour, width=line)
    glow = image.filter(ImageFilter.GaussianBlur(16))
    glow.alpha_composite(image)
    d = ImageDraw.Draw(glow)
    for i, (x, y) in enumerate(at):
        for r, colour in ((node + 12, "#0a2412"), (node, GOLD if i % 2 else LINK), (node * .45, PALE)):
            d.ellipse((x - r, y - r, x + r, y + r), fill=colour)
    return glow


def disc(radius):
    picture = Image.open(DISC).convert("RGBA").resize((2 * radius, 2 * radius), Image.LANCZOS)
    alpha = picture.getchannel("A")
    bright = ImageEnhance.Contrast(ImageEnhance.Color(ImageEnhance.Brightness(picture.convert("RGB")).enhance(2.1)).enhance(1.15)).enhance(1.25).convert("RGBA")
    bright.putalpha(alpha)
    image, d = layer()
    r = radius + 26
    d.ellipse((MID - r, MID - r + 18, MID + r, MID + r + 18), fill="#000000b0")
    image = image.filter(ImageFilter.GaussianBlur(18))
    d = ImageDraw.Draw(image)
    d.ellipse((MID - r + 6, MID - r + 6, MID + r - 6, MID + r - 6), fill=GOLD)
    d.ellipse((MID - radius, MID - radius, MID + radius, MID + radius), fill="#5c3315")
    image.alpha_composite(bright, (MID - radius, MID - radius))
    return image


def icon(size):
    _, count, out, line, node, radius, rim = next(form for form in FORMS if size >= form[0])
    image = ground(rim)
    web = network(count, out, line, node)
    web.putalpha(ImageChops.multiply(web.getchannel("A"), image.getchannel("A")))
    image.alpha_composite(web)
    image.alpha_composite(disc(radius))
    return image.resize((size, size), Image.LANCZOS)


if __name__ == "__main__":
    sizes = [icon(n) for n in (256, 128, 64, 48, 40, 32, 24, 20, 16)]
    sizes[0].save(ROOT / "mhx/windows/icon.ico", append_images=sizes[1:], sizes=[i.size for i in sizes])
    icon(256).save(ROOT / "web/public/screens/mhx-icon.png", optimize=True)
