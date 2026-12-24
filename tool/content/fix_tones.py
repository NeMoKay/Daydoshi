import argparse
import json
import re
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np
import parselmouth
import sherpa_onnx
from parselmouth.praat import call
from pypinyin import lazy_pinyin

from build_audio import (
    HSK_LEVELS,
    SPEAKER,
    Listener,
    first_halves,
    heard_score,
    open_voice,
    read_lexicon,
    save,
    syllables,
    trim,
    word_key,
    write_lexicon,
)

INITIALS = (
    "zh", "ch", "sh", "b", "p", "m", "f", "d", "t", "n", "l", "g", "k",
    "h", "j", "q", "x", "r", "z", "c", "s", "y", "w",
)
MARKS = {
    "a": "āáǎà",
    "e": "ēéěè",
    "i": "īíǐì",
    "o": "ōóǒò",
    "u": "ūúǔù",
    "ü": "ǖǘǚǜ",
}
SPEEDS = (0.85, 0.75, 0.95, 0.7, 0.8, 0.9, 1.0)
MIDDLE_PITCH = 200
LOWEST_PITCH = 75
HIGHEST_PITCH = 500
SHAPES = {
    "1": ((0, 10.6), (0.5, 10.6), (1, 10.4)),
    "2": ((0, 5.2), (0.35, 5.6), (0.7, 8.2), (1, 11.2)),
    "3": ((0, 5.0), (0.3, 2.2), (0.65, 1.2), (0.85, 2.2), (1, 4.2)),
    "4": ((0, 11.8), (0.25, 11.4), (0.65, 7.0), (1, 1.6)),
}
LOW_THIRD = ((0, 5.4), (0.4, 2.8), (1, 1.8))
NEUTRAL_START = {"1": 6.0, "2": 7.0, "3": 8.0, "4": 3.0}
TONE_WEIGHT = 1.5
NATURAL_BONUS = 0.1
PERFECT = 1 + TONE_WEIGHT
ENOUGH_TRIES = 7
NEUTRAL_LENGTH = 0.65
CHANGEABLE_TONES = {"不": "4", "一": "1"}
ALL_VARIANTS_LIMIT = 2
LINE_POINTS = 10
HIGH_LEVEL = 6.5
LOW_LEVEL = 5
FLAT_RANGE = 2.5
LEAST_RISE = 3
LEAST_FALL = 2.5
RISE_START = 8.5
FALL_START = 8.5
DIP_MIDDLE = 7


def phones(syllable, tone):
    text = syllable.replace("v", "ü")
    initial = next((sound for sound in INITIALS if text.startswith(sound)), "")
    finale = text[len(initial):]
    if tone in "1234":
        spots = [finale.index(vowel) for vowel in "aoe" if vowel in finale]
        if not spots:
            spots = [
                index
                for index, sign in reversed(list(enumerate(finale)))
                if sign in "iuü"
            ]
        if spots:
            spot = spots[0]
            mark = MARKS[finale[spot]][int(tone) - 1]
            finale = finale[:spot] + mark + finale[spot + 1:]
    return [part for part in (initial, finale) if part]


def tone_variants(expected):
    right = [(syllable, tone) for syllable, tone, _ in expected]
    if len(right) > ALL_VARIANTS_LIMIT:
        return [right] + [
            [*right[:index], (syllable, tone), *right[index + 1:]]
            for index, (syllable, right_tone) in enumerate(right)
            for tone in "12345"
            if tone != right_tone
        ]
    variants = [[]]
    for syllable, _ in right:
        variants = [
            [*variant, (syllable, tone)]
            for variant in variants
            for tone in "12345"
        ]
    return variants


class ToneListener:
    def __init__(self, folder, work_dir):
        lines = (folder / "tokens.txt").read_text(encoding="utf-8").splitlines()
        self.tokens = {line.split(" ")[0] for line in lines}
        keywords = work_dir / "keywords.txt"
        keywords.write_text("b uā b uā @x\n", encoding="utf-8")
        self.spotter = sherpa_onnx.KeywordSpotter(
            tokens=str(folder / "tokens.txt"),
            encoder=str(folder / "encoder.onnx"),
            decoder=str(folder / "decoder.onnx"),
            joiner=str(folder / "joiner.onnx"),
            keywords_file=str(keywords),
            num_threads=1,
            max_active_paths=16,
            keywords_score=1.0,
            keywords_threshold=0.02,
        )

    def hear(self, samples, rate, expected):
        lines = []
        for variant in tone_variants(expected):
            row = [part for pair in variant for part in phones(*pair)]
            if all(part in self.tokens for part in row):
                tones = "".join(tone for _, tone in variant)
                lines.append(f"{' '.join(row)} @{tones}")
        if not lines:
            return ""
        positions = np.arange(0, len(samples), rate / 16000)
        sound = np.interp(positions, np.arange(len(samples)), samples)
        padded = np.concatenate([np.zeros(6400), sound, np.zeros(12800)])
        stream = self.spotter.create_stream("/".join(lines))
        stream.accept_waveform(16000, padded.astype(np.float32))
        stream.input_finished()
        while self.spotter.is_ready(stream):
            self.spotter.decode_stream(stream)
            tones = self.spotter.get_result(stream)
            if tones:
                return tones
        return ""


def spoken_syllables(word):
    parts = syllables(word["pinyin_numbered"])
    surface = re.findall(r"\d", word["tone_sandhi_surface"] or "")
    if len(surface) != len(parts):
        return parts
    return [
        (syllable, "5" if tone == "0" else tone, erhua)
        for (syllable, _, erhua), tone in zip(parts, surface)
    ]


def pitch_track(sound):
    pitch = sound.to_pitch_ac(
        time_step=0.005, pitch_floor=LOWEST_PITCH, pitch_ceiling=HIGHEST_PITCH
    )
    heights = pitch.selected_array["frequency"]
    return [
        (time, 12 * np.log2(height / MIDDLE_PITCH))
        for time, height in zip(pitch.xs(), heights)
        if height > 0
    ]


def syllable_spans(sound, count, track):
    voiced = [time for time, _ in track]
    if len(voiced) < 10 * count:
        return None
    start, end = voiced[0], voiced[-1]
    intensity = sound.to_intensity(minimum_pitch=100, time_step=0.005)
    times = np.array(intensity.xs())
    level = np.convolve(intensity.values[0], np.ones(5) / 5, "same")
    length = (end - start) / count
    edges = [start]
    for index in range(1, count):
        middle = start + length * index
        zone = np.abs(times - middle) < length * 0.38
        if not zone.any():
            return None
        edges.append(float(times[zone][np.argmin(level[zone])]))
    edges.append(end)
    spans = []
    for left, right in zip(edges, edges[1:]):
        inside = [time for time in voiced if left <= time <= right]
        if len(inside) < 6:
            return None
        spans.append((inside[0], inside[-1]))
    return spans


def fits(tone, line):
    if tone == "1":
        level = min(np.median(line[2:5]), np.median(line[5:8]))
        change = abs(np.median(line[6:9]) - np.median(line[1:4]))
        return level >= HIGH_LEVEL and change < FLAT_RANGE
    if tone == "2":
        start = line[:6].min()
        return start <= RISE_START and line[-3:].max() - start >= LEAST_RISE
    if tone == "3":
        return line.min() <= LOW_LEVEL and np.median(line[2:6]) <= DIP_MIDDLE
    if tone == "4":
        start = line[:6].max()
        return start >= FALL_START and start - line[-4:].min() >= LEAST_FALL
    return True


def right_shapes(samples, rate, tones):
    sound = parselmouth.Sound(np.asarray(samples, dtype=float), rate)
    track = pitch_track(sound)
    spans = syllable_spans(sound, len(tones), track)
    if spans is None:
        return 0
    right = 0
    for tone, (start, end) in zip(tones, spans):
        inside = [point for point in track if start <= point[0] <= end]
        times, heights = zip(*inside)
        places = start + (end - start) * np.linspace(0.05, 0.95, LINE_POINTS)
        right += bool(fits(tone, np.interp(places, times, heights)))
    return right / len(tones)


def tone_points(tones, index):
    tone = tones[index]
    if tone == "5":
        level = NEUTRAL_START.get(tones[index - 1] if index else "", 6.0)
        return ((0, level), (1, level - 1.5))
    if tone == "3" and index < len(tones) - 1:
        return LOW_THIRD
    return SHAPES[tone]


def light(samples, rate):
    sound = parselmouth.Sound(np.asarray(samples, dtype=float), rate)
    manipulation = call(
        sound, "To Manipulation", 0.005, LOWEST_PITCH, HIGHEST_PITCH
    )
    durations = call("Create DurationTier", "short", 0, sound.duration)
    call(durations, "Add point", sound.duration / 2, NEUTRAL_LENGTH)
    call([manipulation, durations], "Replace duration tier")
    pitch = call(manipulation, "Extract pitch tier")
    call(pitch, "Remove points between", 0, sound.duration)
    for position, height in tone_points("5", 0):
        level = MIDDLE_PITCH * 2 ** (height / 12)
        call(pitch, "Add point", sound.duration * position, level)
    call([manipulation, pitch], "Replace pitch tier")
    result = call(manipulation, "Get resynthesis (overlap-add)")
    return trim(result.values[0], rate)


def with_tones(samples, rate, tones):
    sound = parselmouth.Sound(np.asarray(samples, dtype=float), rate)
    spans = syllable_spans(sound, len(tones), pitch_track(sound))
    if spans is None:
        return None
    manipulation = call(
        sound, "To Manipulation", 0.005, LOWEST_PITCH, HIGHEST_PITCH
    )
    tier = call("Create PitchTier", "tones", 0, sound.duration)
    for index, (start, end) in enumerate(spans):
        for position, height in tone_points(tones, index):
            moment = start + (end - start) * position
            call(tier, "Add point", moment, MIDDLE_PITCH * 2 ** (height / 12))
    call([manipulation, tier], "Replace pitch tier")
    result = call(manipulation, "Get resynthesis (overlap-add)")
    return result.values[0]


def candidates(voice, key):
    for speed in SPEEDS:
        for text in (f"{key}。", f"{key}，{key}。", f"{key}！"):
            audio = voice.generate(text, sid=SPEAKER, speed=speed)
            sound = np.array(audio.samples)
            if "，" in text:
                yield from first_halves(sound, audio.sample_rate)[:2]
            else:
                yield trim(sound, audio.sample_rate)


def read_sound(path):
    with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
        subprocess.run(
            ["afconvert", "-f", "WAVE", "-d", "LEI16", "-c", "1", path, raw.name],
            check=True,
        )
        with wave.open(raw.name, "rb") as source:
            rate = source.getframerate()
            data = source.readframes(source.getnframes())
    return np.frombuffer(data, dtype="<i2") / 32768, rate


class Judge:
    def __init__(self, listener, tone_listener, word):
        self.listener = listener
        self.tone_listener = tone_listener
        self.written = syllables(word["pinyin_numbered"])
        self.spoken = spoken_syllables(word)
        self.tones = "".join(tone for _, tone, _ in self.spoken)
        self.dictionary_tones = "".join(
            CHANGEABLE_TONES.get(sign, tone)
            for sign, (_, tone, _) in zip(word["hanzi"], self.written)
        ).ljust(len(self.tones), "5")

    def score(self, sound, rate):
        heard = self.listener.hear(sound, rate)
        words = max(
            heard_score(self.written, heard), heard_score(self.spoken, heard)
        )
        tones = self.tone_listener.hear(sound, rate, self.spoken)
        same = 0
        if len(tones) == len(self.tones):
            triples = zip(tones, self.tones, self.dictionary_tones)
            same = sum(tone in right for tone, *right in triples) / len(tones)
        shapes = right_shapes(sound, rate, self.tones)
        total = words + TONE_WEIGHT * (same + shapes) / 2
        return total, heard, tones, shapes


def plain_syllable(word):
    return syllables(word["pinyin_numbered"])[0][0]


def neutral_sound(voice, listener, word, key):
    wanted = plain_syllable(word)
    first = None
    for natural in candidates(voice, key):
        sound = light(natural, voice.sample_rate)
        heard = listener.hear(natural, voice.sample_rate)
        if first is None:
            first = (sound, heard)
        if lazy_pinyin(heard, v_to_u=False) == [wanted]:
            return sound, heard
    return first


def improve(voice, judge, key, best):
    for tried, natural in enumerate(candidates(voice, key), start=1):
        rate = voice.sample_rate
        options = [(natural, NATURAL_BONUS)]
        fixed = with_tones(natural, rate, judge.tones)
        if fixed is not None:
            options.append((fixed, 0))
        for sound, bonus in options:
            score, heard, tones, shapes = judge.score(sound, rate)
            if score + bonus > best[0]:
                best = (score + bonus, sound, heard, tones, shapes)
        if best[0] >= PERFECT:
            break
        if tried >= ENOUGH_TRIES and best[4] == 1 and best[0] >= TONE_WEIGHT:
            break
    return best


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--hsk", type=Path, required=True)
    parser.add_argument("--voice", type=Path, required=True)
    parser.add_argument("--listener", type=Path, required=True)
    parser.add_argument("--tone-listener", type=Path, required=True)
    parser.add_argument("--work-dir", type=Path, required=True)
    parser.add_argument("--source", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--part", type=int, default=0)
    parser.add_argument("--parts", type=int, default=1)
    options = parser.parse_args()

    all_words = json.loads(options.hsk.read_text(encoding="utf-8"))
    words = [word for word in all_words if word["level"] in HSK_LEVELS]
    work_dir = options.work_dir / f"tones-{options.part}"
    work_dir.mkdir(parents=True, exist_ok=True)
    options.output.mkdir(parents=True, exist_ok=True)
    lexicon = work_dir / "lexicon.txt"
    write_lexicon(lexicon, words, read_lexicon(options.voice / "lexicon-zh.txt"))
    voice = open_voice(options.voice, lexicon, 2)
    listener = Listener(options.listener, 1)
    tone_listener = ToneListener(options.tone_listener, work_dir)

    report = work_dir / "report.tsv"
    done = set()
    if report.exists():
        lines = report.read_text(encoding="utf-8").splitlines()
        done = {int(line.split("\t")[0]) for line in lines}
    selected = list(enumerate(words))[options.part :: options.parts]
    with report.open("a", encoding="utf-8") as log:
        for index, word in selected:
            if word["no"] in done:
                continue
            judge = Judge(listener, tone_listener, word)
            target = options.output / f"{word['no']}.m4a"
            if judge.tones == "5":
                found = neutral_sound(voice, listener, word, word_key(index))
                save(found[0], voice.sample_rate, target)
                row = [word["no"], word["hanzi"], 5, "", "", found[1], "", "", 1]
                log.write("\t".join(str(value) for value in row) + "\n")
                log.flush()
                continue
            sound, rate = read_sound(options.source / f"{word['no']}.m4a")
            before, heard, tones, shapes = judge.score(sound, rate)
            best = (before + NATURAL_BONUS, None, heard, tones, shapes)
            if before < PERFECT:
                best = improve(voice, judge, word_key(index), best)
            if best[1] is not None:
                save(best[1], voice.sample_rate, target)
            row = [word["no"], word["hanzi"], judge.tones, f"{before:.2f}"]
            row += [f"{best[0]:.2f}", *best[2:4], f"{best[4]:.2f}"]
            row.append(int(best[1] is not None))
            log.write("\t".join(str(value) for value in row) + "\n")
            log.flush()


if __name__ == "__main__":
    main()
