import argparse
import gzip
import hashlib
import math
import re
import sqlite3
from pathlib import Path

from word_source import COLLECTION_LEVEL, load_words

KIND_CODES = {
    "名": "n",
    "动": "v",
    "形": "a",
    "副": "d",
    "代": "r",
    "量": "c",
    "数": "u",
    "数量": "u",
    "连": "j",
    "介": "p",
    "助": "x",
    "叹": "i",
    "前缀": "k",
    "后缀": "k",
}
TIME_WORDS = set(
    "今天 明天 昨天 前天 后天 今年 明年 去年 前年 后年 现在 早上 上午 中午 下午 "
    "晚上 白天 星期日 星期天 以前 以后 刚才 最近 后来 周末 春天 夏天 秋天 冬天 平时 "
    "将来 今后 目前 当时 夜晚 早晨 暑假 寒假 年底 期末 新年 小时候 当天 同时 之前 之后 "
    "从前 今晚 有时 平常 最后 其后".split()
)
PLACE_WORDS = set(
    "里 上 下 外 前 后 边 旁边 里面 外面 上面 下面 前面 后面 外边 左边 右边 左 右 "
    "中间 附近 对面 周围 之间 之中 门口 那儿 这儿 那里 这里 那边 这边 身边 底下 东 南 "
    "西 北 中 内 路边 前方".split()
)
MODAL_WORDS = set("会 能 可以 想 要 应该 愿意 敢 该 能够 需要 打算 必须 可能".split())
QUESTION_WORDS = set(
    "谁 什么 哪 哪儿 哪里 哪个 哪些 几 多少 怎么 怎么样 为什么 怎样 怎么办".split()
)
PINYIN_FIXES = (
    ("yì ge", "yí ge"),
    ("Yì ge", "Yí ge"),
    ("Zùijìn", "Zuìjìn"),
    ("shēntǐ bùlì", "shēntǐ búlì"),
    ("Jiǎrú míngtiān bù xià yǔ", "Jiǎrú míngtiān bú xià yǔ"),
    ("miànlíngzhe", "miànlínzhe"),
    ("jiā lǐ wéiyì de", "jiā lǐ wéiyī de"),
    ("Xuéxiào tǒngyì ānpái", "Xuéxiào tǒngyī ānpái"),
    ("wěiba yǎo gè bù tíng", "wěiba yáo ge bù tíng"),
    ("Shù shang jiéle", "Shù shang jiēle"),
    ("yòu zhōng jiǎngle", "yòu zhòngjiǎng le"),
    ("wǒmen de xiǎng bànfǎ", "wǒmen děi xiǎng bànfǎ"),
    ("yǒu hěn zhǎng de lìshǐ", "yǒu hěn cháng de lìshǐ"),
    ("zhǒngzi zhǒng zài de lǐ", "zhǒngzi zhòng zài dì lǐ"),
    ("jiùle yì zhǐ shòushāng", "jiùle yì zhī shòushāng"),
    ("Tā de lǎopó shì", "Tā de lǎopo shì"),
    ("yàobú jiù wǎn", "yàobù jiù wǎn"),
    ("yīnliàng diào xiǎo", "yīnliàng tiáo xiǎo"),
    ("shí yuè yí rì", "shí yuè yī rì"),
    ("Èn, hǎo de", "Ǹg, hǎo de"),
    ("zǐnǚguo de xìngfú", "zǐnǚ guò de xìngfú"),
)
PHRASE_KINDS = {
    "主动": "ad",
    "平均": "ad",
    "半夜": "t",
    "白": "ad",
    "天上": "l",
    "打电话": "v",
    "做饭": "v",
    "下雨": "v",
    "打招呼": "v",
    "开玩笑": "v",
    "感兴趣": "v",
    "不同": "a",
    "常见": "a",
    "常用": "a",
    "有意思": "a",
    "没意思": "a",
    "不好意思": "a",
    "不客气": "i",
    "没关系": "i",
    "你好": "i",
    "只能": "m",
    "能否": "m",
    "此次": "t",
    "零下": "l",
    "十字路口": "n",
}
HOMOGRAPHS = ("早点",)
SCHEMA = """
DROP TABLE IF EXISTS story_variant_lines;
DROP TABLE IF EXISTS story_variants;
DROP TABLE IF EXISTS story_lines;
DROP TABLE IF EXISTS stories;
DROP TABLE IF EXISTS extra_words;
CREATE TABLE stories(
    id INTEGER PRIMARY KEY,
    list_id TEXT NOT NULL,
    title TEXT NOT NULL,
    title_translation TEXT NOT NULL,
    level INTEGER NOT NULL
);
CREATE TABLE story_lines(
    story_id INTEGER NOT NULL REFERENCES stories(id),
    position INTEGER NOT NULL,
    chinese TEXT NOT NULL,
    translation TEXT NOT NULL,
    PRIMARY KEY(story_id, position)
) WITHOUT ROWID;
CREATE TABLE story_variants(
    story_id INTEGER NOT NULL REFERENCES stories(id),
    number INTEGER NOT NULL,
    first_line INTEGER NOT NULL,
    last_line INTEGER NOT NULL,
    title TEXT NOT NULL,
    title_translation TEXT NOT NULL,
    PRIMARY KEY(story_id, number)
) WITHOUT ROWID;
CREATE TABLE story_variant_lines(
    story_id INTEGER NOT NULL REFERENCES stories(id),
    number INTEGER NOT NULL,
    position INTEGER NOT NULL,
    chinese TEXT NOT NULL,
    translation TEXT NOT NULL,
    PRIMARY KEY(story_id, number, position)
) WITHOUT ROWID;
CREATE TABLE extra_words(
    hanzi TEXT PRIMARY KEY,
    pinyin TEXT NOT NULL,
    kinds TEXT NOT NULL,
    gloss TEXT NOT NULL
) WITHOUT ROWID;
"""


def kinds_of(word):
    if "kinds" in word:
        return word["kinds"]
    if word["hanzi"] in PHRASE_KINDS:
        return PHRASE_KINDS[word["hanzi"]]
    codes = []
    for part in re.split(r"[、，（）]", word["pos"] or ""):
        code = KIND_CODES.get(part)
        if code and code not in codes:
            codes.append(code)
    special = (
        (TIME_WORDS, "t"),
        (PLACE_WORDS, "l"),
        (QUESTION_WORDS, "q"),
        (MODAL_WORDS, "m"),
    )
    for words, code in special:
        if word["hanzi"] in words:
            codes.insert(0, code)
    if word["hanzi"] == "得" and word["pinyin"] == "děi":
        codes = ["m"]
    return "".join(codes)


def read_stories(folder):
    stories = []
    for path in [*sorted(folder.glob("hsk*.txt")), folder / "added.txt"]:
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if not line.strip():
                continue
            parts = [part.strip() for part in line.lstrip("# ").split(" | ")]
            if line.startswith("#"):
                if len(parts) != 3:
                    raise ValueError(f"{path.name}:{number}: нужны три части")
                stories.append((*parts, []))
                continue
            if len(parts) != 2 or not all(parts):
                raise ValueError(f"{path.name}:{number}: нужны фраза и перевод")
            stories[-1][3].append(parts)
    return stories


def read_variants(folder):
    variants = {}
    for path in sorted(folder.glob("variants-*.txt")):
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            place = f"{path.name}:{number}"
            if not line.strip():
                continue
            if line.startswith("# "):
                name = line[2:].strip()
                if name in variants:
                    raise ValueError(f"{place}: список повторяется")
                variants[name] = []
                continue
            parts = [part.strip() for part in line.lstrip("= ").split(" | ")]
            if line.startswith("="):
                borders = [int(border) for border in parts[0].split("-")]
                if len(parts) not in (1, 3):
                    raise ValueError(f"{place}: нужны строки или строки и название")
                variants[name].append((borders[0], borders[-1], parts[1:], []))
                continue
            if len(parts) != 2 or not all(parts):
                raise ValueError(f"{place}: нужны фраза и перевод")
            variants[name][-1][3].append(parts)
    return variants


def check_variants(list_id, length, variants):
    ranges = sorted({(first, last) for first, last, _, _ in variants})
    previous = 0
    for first, last in ranges:
        if first <= previous or last < first or last > length:
            raise ValueError(f"{list_id}: строки {first}-{last} не подходят")
        previous = last
    for first, last, _, lines in variants:
        if not lines:
            raise ValueError(f"{list_id}: пустая замена строк {first}-{last}")


def read_glossary(path):
    lines = path.read_text(encoding="utf-8").splitlines()
    return [tuple(line.split(" | ")) for line in lines if line.strip()]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--hsk", type=Path, required=True)
    parser.add_argument("--work-dir", type=Path, required=True)
    parser.add_argument("--database", type=Path, required=True)
    options = parser.parse_args()

    unpacked = options.work_dir / "content-with-stories.db"
    unpacked.write_bytes(gzip.decompress(options.database.read_bytes()))
    db = sqlite3.connect(unpacked)
    db.executescript(SCHEMA)
    columns = {row[1] for row in db.execute("PRAGMA table_info(words)")}
    if "kinds" not in columns:
        db.execute("ALTER TABLE words ADD COLUMN kinds TEXT NOT NULL DEFAULT ''")

    for wrong, right in PINYIN_FIXES:
        db.execute(
            "UPDATE words SET example_pinyin = replace(example_pinyin, ?, ?)",
            (wrong, right),
        )

    words = load_words(options.hsk)
    for word in words:
        db.execute(
            "UPDATE words SET kinds = ? WHERE id = ?", (kinds_of(word), word["no"])
        )

    folder = Path(__file__).parent / "stories"
    known = {}
    for word in words:
        known[word["hanzi"]] = known.get(word["hanzi"], "") + kinds_of(word)
    for row in read_glossary(folder / "glossary.txt"):
        if row[0] not in known or row[0] in HOMOGRAPHS:
            db.execute("INSERT INTO extra_words VALUES(?, ?, ?, ?)", row)

    lists = {
        f"hsk{level}/{topic}"
        for level, topic in db.execute(
            "SELECT DISTINCT level, topic FROM word_topics "
            "JOIN words ON words.id = word_topics.word_id"
        )
    }
    lists |= {code for (code,) in db.execute("SELECT code FROM collections")}
    stories = read_stories(folder)
    named = [story[0] for story in stories]
    if sorted(named) != sorted(lists):
        raise ValueError(f"Списки не совпали: {set(named) ^ lists}")
    variants = read_variants(folder)
    if set(variants) - lists:
        raise ValueError(f"Лишние списки: {set(variants) - lists}")
    count = 0
    versions = 0
    for identifier, (list_id, title, translation, lines) in enumerate(stories, 1):
        level = int(list_id[3]) if list_id.startswith("hsk") else COLLECTION_LEVEL
        db.execute(
            "INSERT INTO stories VALUES(?, ?, ?, ?, ?)",
            (identifier, list_id, title, translation, level),
        )
        for position, (chinese, meaning) in enumerate(lines, 1):
            count += 1
            db.execute(
                "INSERT INTO story_lines VALUES(?, ?, ?, ?)",
                (identifier, position, chinese, meaning),
            )
        options_here = variants.get(list_id, [])
        check_variants(list_id, len(lines), options_here)
        choices = {}
        for number, (first, last, names, passage) in enumerate(options_here, 1):
            choices[first] = choices.get(first, 1) + 1
            db.execute(
                "INSERT INTO story_variants VALUES(?, ?, ?, ?, ?, ?)",
                (identifier, number, first, last, *(names or ("", ""))),
            )
            for position, (chinese, meaning) in enumerate(passage, 1):
                count += 1
                db.execute(
                    "INSERT INTO story_variant_lines VALUES(?, ?, ?, ?, ?)",
                    (identifier, number, position, chinese, meaning),
                )
        versions += math.prod(choices.values())
    db.commit()
    db.execute("VACUUM")
    db.close()

    packed = gzip.compress(unpacked.read_bytes(), compresslevel=9, mtime=0)
    options.database.write_bytes(packed)
    version = hashlib.sha256(packed).hexdigest()[:12]
    options.database.with_name("content_version.txt").write_text(version + "\n")
    print(f"Рассказов: {len(stories)}, вариантов: {versions}, предложений: {count}")


if __name__ == "__main__":
    main()
