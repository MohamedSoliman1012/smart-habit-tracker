#!/usr/bin/env python3
"""Draw the two demo avatars used by scripts/seed_demo.js.

Generated art, no third-party image and nobody's likeness: a soft gradient
with the account's initials. Run it again to regenerate the same files.
"""
from PIL import Image, ImageDraw, ImageFont
import os

SIZE = 256
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'demo')


def gradient(c1, c2, size=SIZE):
    img = Image.new('RGB', (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * size - 2)
            px[x, y] = tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))
    return img


def rounded(img, radius=48):
    mask = Image.new('L', img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, img.size[0], img.size[1]],
                                           radius=radius, fill=255)
    out = Image.new('RGBA', img.size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


def font(size):
    for path in [
        '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
        '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf',
    ]:
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def make(name, initials, c1, c2):
    img = rounded(gradient(c1, c2))
    draw = ImageDraw.Draw(img)
    f = font(104)
    box = draw.textbbox((0, 0), initials, font=f)
    draw.text(((SIZE - (box[2] - box[0])) / 2 - box[0],
               (SIZE - (box[3] - box[1])) / 2 - box[1]),
              initials, font=f, fill=(255, 255, 255, 255))
    path = os.path.join(OUT, name)
    img.save(path, 'PNG', optimize=True)
    print('wrote', path, os.path.getsize(path), 'bytes')


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    make('avatar_demo1.png', 'MS', (0x0F, 0x9E, 0x8F), (0x1E, 0x5F, 0xA8))
    make('avatar_demo2.png', 'NA', (0xF2, 0x8B, 0x4B), (0xC2, 0x3B, 0x7A))
