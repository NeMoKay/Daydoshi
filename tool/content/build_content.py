import argparse
import gzip
import hashlib
import json
import re
import sqlite3
import unicodedata
from pathlib import Path

HSK_LEVELS = (1, 2, 3, 4)
MAX_SENSES = 6
MAX_SENSE_LENGTH = 160

MIN_TOPIC_WORDS = 4

GRAMMAR_LABELS = {
    "гл",
    "глагол",
    "сущ",
    "существительное",
    "прил",
    "наречие",
    "нареч",
    "собств",
    "предлог",
    "союз",
    "мест",
    "местоимение",
    "частица",
    "счётн",
    "сл",
    "числ",
    "междом",
    "усл",
    "вм",
    "см",
}

SCHEMA = """
CREATE TABLE words(
    id INTEGER PRIMARY KEY,
    hanzi TEXT NOT NULL,
    traditional TEXT NOT NULL,
    pinyin TEXT NOT NULL,
    level INTEGER NOT NULL,
    gloss TEXT NOT NULL,
    example_zh TEXT NOT NULL,
    example_pinyin TEXT NOT NULL,
    example_translation TEXT NOT NULL
);
CREATE TABLE topics(
    code TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    position INTEGER NOT NULL
);
CREATE TABLE word_topics(
    word_id INTEGER NOT NULL REFERENCES words(id),
    topic TEXT NOT NULL REFERENCES topics(code),
    PRIMARY KEY(word_id, topic)
) WITHOUT ROWID;
CREATE TABLE dictionary(
    id INTEGER PRIMARY KEY,
    simplified TEXT NOT NULL UNIQUE,
    traditional TEXT NOT NULL,
    pinyin TEXT NOT NULL,
    gloss TEXT NOT NULL,
    level INTEGER
);
CREATE TABLE dictionary_pinyin(
    reading TEXT NOT NULL,
    dictionary_id INTEGER NOT NULL REFERENCES dictionary(id),
    PRIMARY KEY(reading, dictionary_id)
) WITHOUT ROWID;
CREATE INDEX dictionary_traditional ON dictionary(traditional);
CREATE VIRTUAL TABLE dictionary_search USING fts5(
    gloss,
    content='',
    tokenize='unicode61 remove_diacritics 0'
);
CREATE TABLE strokes(
    hanzi TEXT PRIMARY KEY,
    outlines TEXT NOT NULL,
    medians TEXT NOT NULL
) WITHOUT ROWID;
CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL);
"""


def plain_pinyin(text):
    decomposed = unicodedata.normalize("NFD", text.lower()).replace("u\u0308", "v")
    letters = [ch for ch in decomposed if "a" <= ch <= "z"]
    return "".join(letters)


def pinyin_readings(text):
    readings = []
    for part in re.split(r"[,;/]", text):
        reading = plain_pinyin(part)
        for variant in (reading, reading.replace("v", "u")):
            if variant and variant not in readings:
                readings.append(variant)
    return readings


def clean_markup(text):
    text = re.sub(r"\[ref\](.*?)\[/ref\]", r"\1", text)
    text = re.sub(r"\[/?[a-z*!'][^\]]*\]", "", text)
    text = text.replace("\\[", "[").replace("\\]", "]")
    text = re.sub(r"\s+", " ", text)
    return text.strip(" ;")


def is_heading(sense):
    words = re.findall(r"[а-яё]+", sense.lower())
    meaningful = [word for word in words if word not in GRAMMAR_LABELS and len(word) > 1]
    return not meaningful


def merge_senses(own, extracted):
    merged = []
    known = set()
    for sense in own + extracted:
        key = sense.lower().replace("ё", "е")
        if key not in known:
            known.add(key)
            merged.append(sense)
    return merged


def extract_senses(body):
    body = re.sub(r"\[\*\].*?\[/\*\]", "", body)
    body = re.sub(r"\[ex\].*?\[/ex\]", "", body)
    segments = re.findall(r"\[m\d?\](.*?)\[/m\]", body) or [body]
    senses = []
    for segment in segments:
        sense = clean_markup(segment)
        sense = re.sub(r"^(\d+|[а-я])\)\s*", "", sense)
        if is_heading(sense):
            continue
        if len(sense) > MAX_SENSE_LENGTH:
            sense = sense[:MAX_SENSE_LENGTH].rsplit(" ", 1)[0].rstrip(",;") + "…"
        if sense not in senses:
            senses.append(sense)
        if len(senses) == MAX_SENSES:
            break
    return senses


def read_cedict(path):
    entries = {}
    pattern = re.compile(r"^(\S+) (\S+) \[([^\]]+)\]")
    with gzip.open(path, "rt", encoding="utf-8") as source:
        for line in source:
            match = pattern.match(line)
            if match:
                traditional, simplified, _ = match.groups()
                entries.setdefault(simplified, traditional.replace("喫", "吃"))
    return entries


def read_bkrs(path, wanted):
    entries = {}
    head = None
    lines = []
    with gzip.open(path, "rt", encoding="utf-8-sig") as source:
        for raw in source:
            line = raw.rstrip("\n")
            if not line.strip():
                if head in wanted and len(lines) >= 2:
                    entries[head] = (lines[0], " ".join(lines[1:]))
                head = None
                lines = []
            elif line[0] != " " and head is None:
                head = line.strip()
            else:
                lines.append(line.strip())
    return entries


def read_translations(folder):
    translations = {}
    for path in sorted(folder.glob("*.txt")):
        for line in path.read_text(encoding="utf-8").splitlines():
            number, hanzi, gloss = line.split(" ", 2)
            translations[int(number)] = (hanzi, gloss)
    return translations


def read_examples(folder):
    examples = {}
    for path in sorted(folder.glob("*.txt")):
        for line in path.read_text(encoding="utf-8").splitlines():
            number, text = line.split(" ", 1)
            examples[int(number)] = text
    return examples


def read_characters(path, words):
    characters = {
        item["char"] for item in json.loads(path.read_text(encoding="utf-8"))
    }
    for word in words:
        characters.update(word["hanzi"])
    return characters


def write_strokes(db, path, characters):
    count = 0
    with path.open(encoding="utf-8") as source:
        for line in source:
            item = json.loads(line)
            if item["character"] not in characters:
                continue
            medians = ";".join(
                " ".join(f"{x},{y}" for x, y in median) for median in item["medians"]
            )
            db.execute(
                "INSERT INTO strokes VALUES(?, ?, ?)",
                (item["character"], ";".join(item["strokes"]), medians),
            )
            count += 1
    return count


def read_topics(path, words):
    topics = []
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("# "):
            code, title = line[2:].split(" ", 1)
            topics.append((code, title, []))
        elif line.strip():
            for token in line.split():
                topics[-1][2].extend(find_words(token, words))
    return topics


def find_words(token, words):
    hanzi, _, number = token.partition("#")
    found = [
        word
        for word in words
        if hanzi in (word["hanzi"], word["hanzi_official"])
        and (not number or word["no"] == int(number))
    ]
    if not found:
        raise ValueError(f"В теме указано неизвестное слово: {token}")
    return found


def write_topics(db, topics):
    for position, (code, title, words) in enumerate(topics):
        db.execute("INSERT INTO topics VALUES(?, ?, ?)", (code, title, position))
        for level in HSK_LEVELS:
            numbers = {word["no"] for word in words if word["level"] == level}
            if len(numbers) >= MIN_TOPIC_WORDS:
                db.executemany(
                    "INSERT INTO word_topics VALUES(?, ?)",
                    [(number, code) for number in sorted(numbers)],
                )


def write_words(db, words, translations, examples):
    for word in words:
        hanzi, gloss = translations[word["no"]]
        if hanzi != word["hanzi_official"]:
            raise ValueError(f"Перевод {word['no']} относится к другому слову: {hanzi}")
        db.execute(
            "INSERT INTO words VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?)",
            (
                word["no"],
                word["hanzi"],
                word["traditional"],
                word["pinyin"],
                word["level"],
                gloss,
                word["example_zh"],
                word["example_pinyin"],
                examples[word["no"]],
            ),
        )


def write_dictionary(db, cedict, bkrs, words, translations):
    levels = {}
    own_glosses = {}
    for word in words:
        levels.setdefault(word["hanzi"], word["level"])
        own_glosses.setdefault(word["hanzi"], []).append(translations[word["no"]][1])
    traditional_forms = dict(cedict)
    for word in words:
        traditional_forms.setdefault(word["hanzi"], word["traditional"])
    identifier = 0
    for simplified in sorted(bkrs, key=lambda item: (levels.get(item, 9), len(item), item)):
        pinyin, body = bkrs[simplified]
        senses = merge_senses(own_glosses.get(simplified, []), extract_senses(body))
        readings = pinyin_readings(pinyin)
        if not senses or not readings:
            continue
        identifier += 1
        gloss = "\n".join(senses)
        db.execute(
            "INSERT INTO dictionary VALUES(?, ?, ?, ?, ?, ?)",
            (
                identifier,
                simplified,
                traditional_forms[simplified],
                re.sub(r"\s*[;,]\s*", ", ", pinyin),
                gloss,
                levels.get(simplified),
            ),
        )
        db.execute(
            "INSERT INTO dictionary_search(rowid, gloss) VALUES(?, ?)",
            (identifier, gloss.lower().replace("ё", "е")),
        )
        for reading in readings:
            db.execute(
                "INSERT OR IGNORE INTO dictionary_pinyin VALUES(?, ?)",
                (reading, identifier),
            )
    return identifier


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--hsk", type=Path, required=True)
    parser.add_argument("--cedict", type=Path, required=True)
    parser.add_argument("--bkrs", type=Path, required=True)
    parser.add_argument("--characters", type=Path, required=True)
    parser.add_argument("--strokes", type=Path, required=True)
    parser.add_argument("--work-dir", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    options = parser.parse_args()

    all_words = json.loads(options.hsk.read_text(encoding="utf-8"))
    words = [word for word in all_words if word["level"] in HSK_LEVELS]
    translations = read_translations(Path(__file__).parent / "ru")
    cedict = read_cedict(options.cedict)
    wanted = set(cedict) | {word["hanzi"] for word in words}
    bkrs = read_bkrs(options.bkrs, wanted)

    database_path = options.work_dir / "content.db"
    database_path.unlink(missing_ok=True)
    db = sqlite3.connect(database_path)
    db.executescript(SCHEMA)
    write_words(db, words, translations, read_examples(Path(__file__).parent / "examples"))
    characters = read_characters(options.characters, words)
    stroke_count = write_strokes(db, options.strokes, characters)
    write_topics(db, read_topics(Path(__file__).parent / "topics.txt", words))
    dictionary_size = write_dictionary(db, cedict, bkrs, words, translations)
    db.execute("INSERT INTO meta VALUES('dictionary_size', ?)", (str(dictionary_size),))
    db.execute("INSERT INTO dictionary_search(dictionary_search) VALUES('optimize')")
    db.commit()
    db.execute("VACUUM")
    db.close()

    packed = gzip.compress(database_path.read_bytes(), compresslevel=9, mtime=0)
    options.output.write_bytes(packed)
    version = hashlib.sha256(packed).hexdigest()[:12]
    options.output.with_name("content_version.txt").write_text(version + "\n")
    print(
        f"Слов HSK: {len(words)}, статей словаря: {dictionary_size}, "
        f"иероглифов с чертами: {stroke_count}, "
        f"база: {database_path.stat().st_size // 1024} КБ, "
        f"сжато: {len(packed) // 1024} КБ"
    )


if __name__ == "__main__":
    main()
