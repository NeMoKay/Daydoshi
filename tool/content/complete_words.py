import argparse
import gzip
import json
import re
import unicodedata
from pathlib import Path

from pypinyin import Style, lazy_pinyin
from pypinyin import pinyin as all_readings

FIRST_EXTRA_ID = 20001
FIRST_COLLECTION_ID = 30001
COLLECTION_LEVEL = 9
EXTRA_LEVELS = (1, 2, 3, 4, 5)
LONGEST_WORD = 7
CHINESE = re.compile(r"[\u4e00-\u9fff]")
MARKS = {"\u0304": "1", "\u0301": "2", "\u030c": "3", "\u0300": "4"}
CLOSING = "，。！？、；：”’）》"
LATIN = str.maketrans(
    {
        "，": ",",
        "。": ".",
        "！": "!",
        "？": "?",
        "、": ",",
        "；": ";",
        "：": ":",
        "“": "“",
        "”": "”",
    }
)
DIGITS = "一二三四五六七八九十百千万"
NUMBERS = "一二两三四五六七八九十百千万零几半"
READINGS = {
    "的": "de",
    "了": "le",
    "着": "zhe",
    "过": "guò",
    "地": "dì",
    "得": "de",
    "还": "hái",
    "都": "dōu",
    "长": "cháng",
    "行": "xíng",
    "好": "hǎo",
    "会": "huì",
    "要": "yào",
    "为": "wèi",
    "和": "hé",
    "跟": "gēn",
    "只": "zhǐ",
    "种": "zhǒng",
    "把": "bǎ",
    "给": "gěi",
    "在": "zài",
    "看": "kàn",
    "倒": "dào",
    "便": "biàn",
    "干": "gàn",
    "少": "shǎo",
    "当": "dāng",
    "教": "jiāo",
    "正": "zhèng",
    "空": "kōng",
    "里": "lǐ",
    "上": "shàng",
    "谁": "shéi",
}
SEPARATE = {"穿着", "家用", "别看"}


def tone_of(syllable):
    for sign in unicodedata.normalize("NFD", syllable):
        if sign in MARKS:
            return MARKS[sign]
    return "5"


def first_tone(pinyin):
    for sign in unicodedata.normalize("NFD", pinyin):
        if sign in MARKS:
            return MARKS[sign]
    return "5"


def plain(syllable):
    letters = unicodedata.normalize("NFD", syllable.lower()).replace("u\u0308", "v")
    return "".join(sign for sign in letters if "a" <= sign <= "z")


def set_tone(syllable, tone):
    marks = {number: mark for mark, number in MARKS.items()}
    letters = [
        sign for sign in unicodedata.normalize("NFD", syllable) if sign not in MARKS
    ]
    for index, sign in enumerate(letters):
        if sign.lower() in "aeiou":
            letters.insert(index + 1, marks[tone])
            break
    return unicodedata.normalize("NFC", "".join(letters))


def read_cedict(path):
    entries = {}
    votes = {}
    pattern = re.compile(r"^(\S+) (\S+) \[([^\]]+)\]")
    with gzip.open(path, "rt", encoding="utf-8") as source:
        for line in source:
            match = pattern.match(line)
            if match:
                traditional, simplified, _ = match.groups()
                entries.setdefault(simplified, traditional)
                for simple, full in zip(simplified, traditional):
                    counts = votes.setdefault(simple, {})
                    counts[full] = counts.get(full, 0) + 1
    for simple, counts in votes.items():
        entries[simple] = max(counts, key=counts.get)
    return entries


def read_fixes(path):
    fixes = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        hanzi, pinyin, *traditional = line.split(" | ")
        fixes[hanzi] = (pinyin, *traditional)
    return fixes


class Reader:
    def __init__(self, words, cedict):
        self.cedict = cedict
        self.readings = {}
        for word in words:
            pinyin = re.split(r"\s*[/,]\s*", word["pinyin"])[0]
            self.readings.setdefault(word["hanzi"], []).append(pinyin)

    def add(self, hanzi, pinyin):
        self.readings[hanzi] = [pinyin]

    def split(self, text):
        best = {0: (0, [])}
        for start in range(len(text)):
            if start not in best:
                continue
            cost, parts = best[start]
            for length in range(1, min(LONGEST_WORD, len(text) - start) + 1):
                part = text[start : start + length]
                if length > 1 and (part not in self.readings or part in SEPARATE):
                    continue
                total = cost + 1 + (0.6 if length == 1 else 0) - 0.01 * length * length
                end = start + length
                if end not in best or total < best[end][0]:
                    best[end] = (total, [*parts, part])
        return best[len(text)][1]

    def syllables(self, text):
        return lazy_pinyin(text, style=Style.TONE)

    def word_pinyin(self, hanzi):
        known = self.readings.get(hanzi)
        if known:
            return known[0]
        return "".join(self.syllables(hanzi))

    def traditional(self, hanzi):
        if hanzi in self.cedict:
            return self.cedict[hanzi]
        result = ""
        start = 0
        while start < len(hanzi):
            for length in range(min(LONGEST_WORD, len(hanzi) - start), 0, -1):
                part = hanzi[start : start + length]
                if part in self.cedict or length == 1:
                    result += self.cedict.get(part, part)
                    start += length
                    break
        return result

    def sentence(self, text):
        tokens = []
        for piece in re.findall(r"[\u4e00-\u9fff]+|[^\u4e00-\u9fff]+", text):
            if CHINESE.match(piece):
                tokens.extend(self._read(piece))
            else:
                tokens.append((piece, piece))
        self._soften(tokens)
        return self._join(tokens)

    def _read(self, piece):
        parts = self._separate(self.split(piece))
        sounds = self.syllables(piece)
        position = 0
        tokens = []
        for index, part in enumerate(parts):
            guess = sounds[position : position + len(part)]
            position += len(part)
            following = parts[index + 1] if index + 1 < len(parts) else ""
            previous = parts[index - 1] if index else ""
            tokens.append((part, self._choose(part, guess, previous, following)))
        return tokens

    def _separate(self, parts):
        result = []
        for part in parts:
            if part == "个人" and result and result[-1][-1] in NUMBERS + "这那哪每":
                result.extend(["个", "人"])
            else:
                result.append(part)
        return result

    def _choose(self, part, guess, previous, following):
        known = self.readings.get(part, [])
        if part == "地" and previous and following and len(previous) > 1:
            return "de"
        if part == "只" and previous and previous[-1] in NUMBERS + "这那每":
            return "zhī"
        if part == "得" and not previous:
            return "děi"
        if part in READINGS:
            return READINGS[part]
        if len(set(known)) == 1:
            return known[0]
        for option in known:
            if plain(option) == plain("".join(guess)):
                if tone_of(option) == tone_of("".join(guess)):
                    return option
        return known[0] if known else "".join(guess)

    def _soften(self, tokens):
        for index, (part, _) in enumerate(tokens):
            before = tokens[index - 1][0] if index else ""
            if part == "个" and before and before[-1] in NUMBERS + "这那哪每":
                tokens[index] = ("个", "ge")
        for index, (part, pinyin) in enumerate(tokens):
            following = tokens[index + 1] if index + 1 < len(tokens) else ("", "")
            previous = tokens[index - 1][0] if index else ""
            if not CHINESE.match(following[0] or ""):
                continue
            tone = first_tone(following[1])
            if part == "不":
                tokens[index] = (part, "bú" if tone == "4" else "bù")
            elif part == "一" and not previous.endswith(("第", "星期", "月")):
                soft = tone == "4" or following[0][0] == "个"
                tokens[index] = (part, "yí" if soft else "yì")

    def _join(self, tokens):
        text = ""
        for index, (part, pinyin) in enumerate(tokens):
            if not CHINESE.match(part):
                text = text.rstrip() if part[0] in CLOSING else text
                text += part.translate(LATIN)
                if part[-1] not in "“‘（《":
                    text += " "
                continue
            previous = tokens[index - 1][0] if index else ""
            following = tokens[index + 1][0] if index + 1 < len(tokens) else ""
            if self._is_glued(previous, part, following):
                text = text.rstrip()
                if part in NUMBERS and pinyin[0] in "ēéěèāáǎàōóǒò":
                    text += "’"
            text += pinyin + " "
        text = re.sub(r"\s+([,.!?;:”])", r"\1", text.strip())
        return re.sub(
            r"(^|[.!?:]\s*“?|[.!?]\s+)([a-zāáǎàēéěèōóǒò])",
            lambda match: match.group(1) + match.group(2).upper(),
            text,
        )

    def _is_glued(self, previous, part, following):
        if not CHINESE.match(previous):
            return False
        if part == "了":
            return bool(CHINESE.match(following))
        if part in ("着", "们"):
            return True
        if part == "过":
            return previous not in ("天", "年")
        return part in DIGITS and previous in DIGITS


def divide(letters, choices):
    if not choices:
        return [] if not letters else None
    for option in choices[0]:
        if letters.startswith(option):
            rest = divide(letters[len(option) :], choices[1:])
            if rest is not None:
                return [option, *rest]
    return None


def syllable_list(hanzi, pinyin):
    letters = plain(pinyin)
    choices = [
        sorted({plain(option) for option in options}, key=len, reverse=True)
        for options in all_readings(list(hanzi), style=Style.TONE, heteronym=True)
    ]
    options = divide(letters, choices)
    if options is None and hanzi.endswith("儿"):
        options = divide(letters[:-1], choices[:-1])
    if options is None:
        raise ValueError(f"{hanzi}: {pinyin} не делится на слоги")
    marks = unicodedata.normalize("NFD", pinyin)
    result = []
    position = 0
    for option in options:
        taken = ""
        tone = "5"
        while len(taken) < len(option) or (
            position < len(marks) and unicodedata.combining(marks[position])
        ):
            sign = marks[position]
            position += 1
            if sign in MARKS:
                tone = MARKS[sign]
            elif "a" <= sign.lower() <= "z":
                taken += sign.lower()
        result.append((option, tone))
    return result


def numbered(syllables, erhua):
    text = "".join(syllable + tone for syllable, tone in syllables)
    return text + ("r" if erhua else "")


def surface(hanzi, syllables):
    tones = [tone for _, tone in syllables]
    for index in range(len(tones) - 1):
        if hanzi[index] == "不" and tones[index] in "24":
            tones[index] = "2" if tones[index + 1] == "4" else "4"
        elif hanzi[index] == "一" and tones[index] in "124":
            if index == 0 or hanzi[index - 1] not in "第期":
                tones[index] = "2" if tones[index + 1] == "4" else "4"
    for index in range(len(tones) - 1):
        if tones[index] == "3" and tones[index + 1] == "3":
            tones[index] = "2"
    return "-".join(tones)


def read_lines(folder):
    for level in EXTRA_LEVELS:
        path = folder / "extra" / f"hsk{level}.txt"
        for line in path.read_text(encoding="utf-8").splitlines():
            yield level, line.split(" | ")
    for path in sorted((folder / "collections").glob("*.txt")):
        for line in path.read_text(encoding="utf-8").splitlines():
            if line and line[0] not in "#=":
                yield COLLECTION_LEVEL, [*line.split(" | "), None]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--hsk", type=Path, required=True)
    parser.add_argument("--cedict", type=Path, required=True)
    options = parser.parse_args()

    folder = Path(__file__).parent
    official = json.loads(options.hsk.read_text(encoding="utf-8"))
    reader = Reader(official, read_cedict(options.cedict))
    fixes = read_fixes(folder / "readings.txt")
    target = folder / "extra_words.json"
    known = {}
    if target.exists():
        for word in json.loads(target.read_text(encoding="utf-8")):
            known[word["hanzi"]] = word["no"]
    for hanzi, (pinyin, *_) in fixes.items():
        reader.add(hanzi, pinyin)
    lines = list(read_lines(folder))
    for _, (hanzi, kinds, *_) in lines:
        pinyin = fixes[hanzi][0] if hanzi in fixes else None
        if pinyin is None and hanzi not in reader.readings:
            pinyin = "".join(
                reader._choose(part, lazy_pinyin(part, style=Style.TONE), "", "")
                for part in reader.split(hanzi)
            )
        if kinds == "e":
            pinyin = pinyin or reader.word_pinyin(hanzi)
            pinyin = pinyin[0].upper() + pinyin[1:]
        if pinyin is not None:
            reader.add(hanzi, pinyin)
        if len(fixes.get(hanzi, ())) > 1:
            reader.cedict[hanzi] = fixes[hanzi][1]

    counters = {False: FIRST_EXTRA_ID, True: FIRST_COLLECTION_ID}
    used = set(known.values())
    words = []
    for level, (hanzi, kinds, gloss, example, translation, topic) in lines:
        collected = level == COLLECTION_LEVEL
        while counters[collected] in used:
            counters[collected] += 1
        number = known.get(hanzi, counters[collected])
        used.add(number)
        pinyin = reader.word_pinyin(hanzi)
        syllables = syllable_list(hanzi, pinyin)
        erhua = len(syllables) < len(hanzi)
        words.append(
            {
                "no": number,
                "hanzi": hanzi,
                "hanzi_official": hanzi,
                "traditional": reader.traditional(hanzi),
                "pinyin": pinyin,
                "pinyin_numbered": numbered(syllables, erhua),
                "tone_sandhi_surface": surface(hanzi, syllables),
                "level": level,
                "kinds": kinds,
                "gloss": gloss,
                "topic": topic,
                "example_zh": example,
                "example_pinyin": reader.sentence(example),
                "example_ru": translation,
            }
        )
    target.write_text(
        json.dumps(words, ensure_ascii=False, indent=1) + "\n", encoding="utf-8"
    )
    print(f"Дополнительных слов: {len(words)}")


if __name__ == "__main__":
    main()
