import argparse
from pathlib import Path

from PIL import Image, ImageDraw

SCALE = 4
SIZE = 1024
CANVAS = SIZE * SCALE

TOP = (201, 28, 38)
BOTTOM = (92, 13, 20)
SAIL = (26, 18, 20)
SAIL_SHADE = (54, 38, 41)
HULL = (246, 238, 230)
HULL_SHADE = (220, 201, 180)
FLAG = (242, 182, 60)

BOAT = [
    (FLAG, [(0.5, 0.02), (0.5, 0.17), (0.66, 0.095)]),
    (SAIL, [(0.5, 0.14), (0.5, 0.62), (0.24, 0.62)]),
    (SAIL_SHADE, [(0.5, 0.14), (0.5, 0.62), (0.76, 0.62)]),
    (HULL, [(0.03, 0.52), (0.5, 0.66), (0.5, 0.97), (0.23, 0.97)]),
    (HULL_SHADE, [(0.97, 0.52), (0.5, 0.66), (0.5, 0.97), (0.77, 0.97)]),
]


def draw_icon(margin):
    gradient = Image.new("RGB", (1, CANVAS))
    for y in range(CANVAS):
        share = y / (CANVAS - 1)
        color = tuple(
            round(start + (end - start) * share)
            for start, end in zip(TOP, BOTTOM)
        )
        gradient.putpixel((0, y), color)
    gradient = gradient.resize((CANVAS, CANVAS))

    border = round(CANVAS * margin)
    side = CANVAS - 2 * border
    mask = Image.new("L", (CANVAS, CANVAS), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (border, border, CANVAS - border, CANVAS - border),
        radius=round(side * 0.225),
        fill=255,
    )
    icon = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    icon.paste(gradient, (0, 0), mask)

    width = side * 0.70
    height = width * 0.72
    left = (CANVAS - width) / 2
    top = (CANVAS - height) / 2 - side * 0.02
    painter = ImageDraw.Draw(icon)
    for color, points in BOAT:
        painter.polygon(
            [(left + x * width, top + y * height) for x, y in points],
            fill=color,
        )
    return icon.resize((SIZE, SIZE), Image.LANCZOS)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--project", type=Path, required=True)
    project = parser.parse_args().project

    mac_icon = draw_icon(margin=0.098)
    mac_folder = project / "macos/Runner/Assets.xcassets/AppIcon.appiconset"
    for size in (16, 32, 64, 128, 256, 512, 1024):
        resized = mac_icon.resize((size, size), Image.LANCZOS)
        resized.save(mac_folder / f"app_icon_{size}.png")

    windows_icon = draw_icon(margin=0.02)
    windows_icon.save(
        project / "windows/runner/resources/app_icon.ico",
        sizes=[(size, size) for size in (16, 24, 32, 48, 64, 128, 256)],
    )


if __name__ == "__main__":
    main()
