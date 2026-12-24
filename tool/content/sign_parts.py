import json
import re
import unicodedata

PAIRS = "⿰⿱⿴⿵⿶⿷⿸⿹⿺⿻"
TRIPLES = "⿲⿳"
UNKNOWN = "？"
UNMARKED = "."
MOST_PARTS = 6
STROKE_LIKE = "丶丿乚亅丨乙乛丷⺀丄亠冂凵帀冋一二八十乂卜丁冖厂几匕"
SHORT_FORMS = {
    "言": "讠",
    "水": "氵",
    "心": "忄",
    "手": "扌",
    "金": "钅",
    "食": "饣",
    "糸": "纟",
    "衣": "衤",
    "示": "礻",
    "犬": "犭",
    "肉": "⺼",
    "月": "⺼",
    "刀": "刂",
    "人": "亻",
    "火": "灬",
    "竹": "⺮",
    "艸": "艹",
    "玉": "王",
}
SOUND_HINT = re.compile(r"(\S) (?:also )?provides the (?:meaning and )?pronun")
INITIALS = (
    "zh", "ch", "sh", "b", "p", "m", "f", "d", "t", "n", "l", "g", "k",
    "h", "j", "q", "x", "r", "z", "c", "s", "y", "w",
)
DRY_INITIALS = ("zh", "ch", "sh", "r", "z", "c", "s")
SOFT_INITIALS = ("j", "q", "x")
FULL_FINALES = {"iou": "iu", "uei": "ui", "uen": "un"}
RHYMES = (
    ("a", "ia", "ua"),
    ("ai", "uai"),
    ("ao", "iao"),
    ("an", "uan"),
    ("ian", "üan"),
    ("ang", "iang", "uang"),
    ("ou", "iu"),
    ("ei", "ui"),
    ("en", "un"),
    ("eng", "ueng"),
    ("ong", "iong"),
    ("o", "uo"),
    ("ie", "üe"),
)
SAME_SOUND = 2
CLOSE_SOUND = 1
FAR_SOUND = 0
KEEP = "="
NOTHING = "-"


def leaves(decomposition):
    found = []

    def read(index, path):
        sign = decomposition[index]
        count = 2 if sign in PAIRS else 3 if sign in TRIPLES else 0
        index += 1
        if count == 0:
            found.append((sign, path))
        for branch in range(count):
            index = read(index, [*path, branch])
        return index

    read(0, [])
    return found


def stroke_marks(matches, shown):
    marks = []
    for match in matches or []:
        places = [
            index
            for index, (_, path) in enumerate(shown)
            if match is not None and path[: len(match)] == match
        ]
        marks.append(str(places[0]) if places else UNMARKED)
    return "".join(marks)


def shown_parts(found, meaning, sound, note):
    if len(found) < 2 or len(found) > MOST_PARTS:
        return []
    shown = [
        (part, path)
        for part, path in found
        if part != UNKNOWN
        and (part not in STROKE_LIKE or part in (meaning, sound) or part in note)
    ]
    is_told = any(part in note for part, _ in shown)
    if len(shown) < 2 and not (meaning or sound or is_told):
        return []
    return shown


def bare(reading):
    text = unicodedata.normalize("NFD", reading.lower())
    letters = "".join(
        letter for letter in text if "a" <= letter <= "z" or letter == "\u0308"
    )
    return unicodedata.normalize("NFC", letters)


def finale(reading):
    initial = next((sound for sound in INITIALS if reading.startswith(sound)), "")
    rest = reading[len(initial):]
    if initial in DRY_INITIALS and rest == "i":
        return "dry i"
    if initial in SOFT_INITIALS or initial == "y":
        if rest.startswith("u"):
            return "ü" + rest[1:]
    if initial == "y" and not rest.startswith("i"):
        rest = "i" + rest
    if initial == "w" and rest != "u":
        rest = "u" + rest
    return FULL_FINALES.get(rest, rest)


def rhyme(reading):
    ending = finale(reading)
    for group in RHYMES:
        if ending in group:
            return group[0]
    return ending


def likeness(first, second):
    left, right = bare(first), bare(second)
    if left == right:
        return SAME_SOUND
    if rhyme(left) == rhyme(right):
        return CLOSE_SOUND
    return FAR_SOUND


def closest_reading(sign_readings, part_readings):
    pairs = [
        (likeness(own, other), -place, other)
        for own in sign_readings[:2]
        for place, other in enumerate(part_readings)
    ]
    if not pairs:
        return "", FAR_SOUND
    best = max(pairs)
    return best[2], best[0]


def fitting(part, parts):
    if part in parts:
        return part
    short = SHORT_FORMS.get(part)
    return short if short in parts else ""


def roles(row, parts):
    origin = row.get("etymology") or {}
    meaning = origin.get("semantic") or ""
    sound = origin.get("phonetic") or ""
    if origin.get("type") != "pictophonetic":
        hint = SOUND_HINT.search(origin.get("hint") or "")
        sound = hint.group(1) if hint else ""
        others = [part for part in parts if part not in (sound, UNKNOWN)]
        meaning = others[0] if sound and len(others) == 1 else ""
    return fitting(meaning, parts), fitting(sound, parts)


def corrected(pair, correction, parts):
    if correction is None:
        return pair
    result = []
    for found, change in zip(pair, correction.split()):
        value = {KEEP: found, NOTHING: ""}.get(change, change)
        if value and value not in parts:
            raise ValueError(f"Части {value} нет среди {''.join(parts)}")
        result.append(value)
    return tuple(result)


def read_lines(path):
    texts = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        sign, text = line.split(" ", 1)
        if sign in texts:
            raise ValueError(f"Знак {sign} описан дважды в {path.name}")
        texts[sign] = text.strip()
    return texts


def write_sign_parts(db, path, folder, characters):
    lines = path.read_text(encoding="utf-8").splitlines()
    rows = {row["character"]: row for row in map(json.loads, lines)}
    names = read_lines(folder / "parts.txt")
    notes = read_lines(folder / "notes.txt")
    corrections = read_lines(folder / "roles.txt")
    lost = sorted(set(notes) - set(characters))
    if lost:
        raise ValueError(f"Подсказки к знакам, которых нет в базе: {''.join(lost)}")
    used = set()
    count = 0
    for sign in sorted(characters):
        row = rows.get(sign)
        if row is None:
            continue
        found = leaves(row["decomposition"])
        note = notes.get(sign, "")
        leaf_parts = [part for part, _ in found]
        meaning, sound = corrected(
            roles(row, leaf_parts), corrections.get(sign), leaf_parts
        )
        other = rows.get(sound, {}).get("pinyin", []) if sound else []
        reading, close = closest_reading(row["pinyin"], other)
        if not reading:
            sound = ""
        shown = shown_parts(found, meaning, sound, note)
        parts = [part for part, _ in shown]
        if not parts:
            meaning, sound, reading, close = "", "", "", FAR_SOUND
        if not parts and not note:
            continue
        db.execute(
            "INSERT INTO signs VALUES(?, ?, ?, ?, ?, ?, ?, ?)",
            (
                sign,
                "".join(parts),
                stroke_marks(row.get("matches"), shown) if parts else "",
                meaning,
                sound,
                reading,
                close,
                note,
            ),
        )
        used.update(parts)
        count += 1
    db.executemany(
        "INSERT INTO sign_parts VALUES(?, ?)",
        sorted((part, name) for part, name in names.items() if part in used),
    )
    nameless = sorted(used - set(names))
    return count, nameless
