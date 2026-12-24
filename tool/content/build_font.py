import argparse
import gzip
import sqlite3
import tempfile
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

from word_source import load_words

FAMILY = "Shilao Kai"
POSTSCRIPT = "ShilaoKai-Regular"


def gb2312_characters():
    characters = set()
    for high in range(0xB0, 0xF8):
        for low in range(0xA1, 0xFF):
            try:
                characters.add(bytes([high, low]).decode("gb2312"))
            except UnicodeDecodeError:
                continue
    return characters


def word_characters(path):
    characters = set()
    for word in load_words(path):
        for field in ("hanzi", "traditional", "example_zh"):
            characters.update(word[field])
    return characters


def sign_characters(path):
    characters = set()
    with tempfile.NamedTemporaryFile(suffix=".db") as raw:
        raw.write(gzip.decompress(path.read_bytes()))
        raw.flush()
        with sqlite3.connect(raw.name) as database:
            for parts, note in database.execute("SELECT parts, note FROM signs"):
                characters.update(parts, note)
    return {sign for sign in characters if sign > "\u2e7f"}


def rename(font):
    names = {1: FAMILY, 2: "Regular", 3: POSTSCRIPT, 4: FAMILY, 6: POSTSCRIPT}
    table = font["name"]
    table.names = [record for record in table.names if record.nameID in (0, 13, 14)]
    for identifier, value in names.items():
        table.setName(value, identifier, 3, 1, 0x409)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, required=True)
    parser.add_argument("--hsk", type=Path, required=True)
    parser.add_argument("--database", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    options = parser.parse_args()

    font = TTFont(options.source)
    settings = subset.Options()
    settings.hinting = False
    settings.layout_features = []
    settings.name_IDs = ["*"]
    subsetter = subset.Subsetter(settings)
    characters = gb2312_characters() | word_characters(options.hsk)
    text = "".join(characters | sign_characters(options.database))
    subsetter.populate(text=text + "，。！？、；：“”‘’（）《》…—· ")
    subsetter.subset(font)
    rename(font)
    font.save(options.output)
    print(f"Знаков: {len(font.getBestCmap())}, размер: {options.output.stat().st_size // 1024} КБ")


if __name__ == "__main__":
    main()
