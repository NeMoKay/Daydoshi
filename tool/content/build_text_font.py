import argparse
from pathlib import Path

from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

FAMILY = "Daydoshi Sans"
WEIGHTS = {"Regular": 340, "Medium": 500, "Bold": 680}
WEIGHT_CLASSES = {"Regular": 400, "Medium": 500, "Bold": 700}
GAP = 60
PINYIN = {
    "ǐ": ("ı", "ˇ"),
    "ǒ": ("o", "ˇ"),
    "ǔ": ("u", "ˇ"),
    "ǖ": ("ü", "¯"),
    "ǘ": ("ü", "´"),
    "ǚ": ("ü", "ˇ"),
    "ǜ": ("ü", "`"),
    "ń": ("n", "´"),
    "ň": ("n", "ˇ"),
    "ǹ": ("n", "`"),
}


def bounds(font, glyph_name):
    glyph = font["glyf"][glyph_name]
    glyph.recalcBounds(font["glyf"])
    return glyph.xMin, glyph.yMin, glyph.xMax, glyph.yMax


def draw(font, pen, glyph_name, dx, dy):
    recording = DecomposingRecordingPen(font.getGlyphSet())
    font.getGlyphSet()[glyph_name].draw(recording)
    for command, points in recording.value:
        moved = [None if point is None else (point[0] + dx, point[1] + dy) for point in points]
        getattr(pen, command)(*moved)


def add_pinyin(font):
    cmap = font.getBestCmap()
    sample = cmap[ord("ǎ")]
    letter_top = bounds(font, cmap[ord("a")])[3]
    caron_bottom = letter_top + GAP
    for letter, (base, mark) in PINYIN.items():
        if ord(letter) in cmap:
            continue
        base_name = cmap[ord(base)]
        mark_name = cmap[ord(mark)]
        base_box = bounds(font, base_name)
        mark_box = bounds(font, mark_name)
        dx = (base_box[0] + base_box[2] - mark_box[0] - mark_box[2]) / 2
        dy = max(caron_bottom, base_box[3] + GAP) - mark_box[1]
        pen = TTGlyphPen(font.getGlyphSet())
        draw(font, pen, base_name, 0, 0)
        draw(font, pen, mark_name, round(dx), round(dy))
        name = f"uni{ord(letter):04X}"
        font.setGlyphOrder(font.getGlyphOrder() + [name])
        font["glyf"][name] = pen.glyph()
        font["hmtx"][name] = (font["hmtx"][base_name][0], bounds(font, name)[0])
        for table in font["cmap"].tables:
            if table.isUnicode():
                table.cmap[ord(letter)] = name
    return sample


def rename(font, style):
    names = {1: FAMILY, 2: style, 3: f"{FAMILY} {style}", 4: f"{FAMILY} {style}", 6: f"DaydoshiSans-{style}"}
    for record in list(font["name"].names):
        if record.nameID in names:
            record.string = names[record.nameID]
        elif record.nameID in {16, 17, 21, 22, 25}:
            font["name"].names.remove(record)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    options = parser.parse_args()
    for style, weight in WEIGHTS.items():
        font = TTFont(options.source)
        axes = {"CRSV": 0, "SHRP": 0, "slnt": 0, "wght": weight}
        font = instantiateVariableFont(font, axes)
        add_pinyin(font)
        rename(font, style)
        font["OS/2"].usWeightClass = WEIGHT_CLASSES[style]
        path = options.output / f"DaydoshiSans-{style}.ttf"
        font.save(path)
        print(path.name, path.stat().st_size // 1024, "КБ")


if __name__ == "__main__":
    main()
