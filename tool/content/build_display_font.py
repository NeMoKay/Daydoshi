import argparse
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

LETTERS = "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя"
LATIN = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
SIGNS = "0123456789 \u00a0.,:;!?%+−-–—«»„“()/·…№"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    options = parser.parse_args()

    font = TTFont(options.source)
    settings = subset.Options()
    settings.hinting = False
    settings.layout_features = ["kern", "mark", "ccmp"]
    subsetter = subset.Subsetter(settings)
    subsetter.populate(text=LETTERS + LATIN + SIGNS)
    subsetter.subset(font)
    font.save(options.output)
    print(f"Знаков: {len(font.getBestCmap())}, размер: {options.output.stat().st_size // 1024} КБ")


if __name__ == "__main__":
    main()
