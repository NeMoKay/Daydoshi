import json
from pathlib import Path

HSK_LEVELS = (1, 2, 3, 4, 5)
COLLECTION_LEVEL = 9
MARKS = str.maketrans({"，": ", ", "。": ".", "？": "?", "！": "!", "、": ", ", "；": "; ", "：": ": "})
FOLDER = Path(__file__).parent


def load_extra_words():
    return json.loads((FOLDER / "extra_words.json").read_text(encoding="utf-8"))


def load_words(path):
    official = json.loads(path.read_text(encoding="utf-8"))
    words = [word for word in official if word["level"] in HSK_LEVELS]
    words.extend(load_extra_words())
    for word in words:
        word["traditional"] = word["traditional"].replace("喫", "吃")
        pinyin = word["example_pinyin"].translate(MARKS)
        word["example_pinyin"] = " ".join(pinyin.split())
    return words


def load_collections(words):
    numbers = {}
    for word in words:
        numbers.setdefault(word["hanzi"], word["no"])
    collections = []
    for path in sorted((FOLDER / "collections").glob("*.txt")):
        for line in path.read_text(encoding="utf-8").splitlines():
            if line.startswith("# "):
                code, title = line[2:].split(" ", 1)
                collections.append((code, title, []))
            elif line.startswith("## "):
                code, title = line[3:].split(" ", 1)
                collections[-1][2].append((f"{collections[-1][0]}/{code}", title, []))
            elif line:
                hanzi = line.lstrip("=").split(" | ")[0]
                collections[-1][2][-1][2].append(numbers[hanzi])
    return collections
