import re
import subprocess
import tempfile
import wave

import numpy as np
import parselmouth
import sherpa_onnx

from build_audio import heard_score, syllables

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
MIDDLE_PITCH = 200
LOWEST_PITCH = 75
HIGHEST_PITCH = 500
TONE_WEIGHT = 1.5
PERFECT = 1 + TONE_WEIGHT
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


def right_shapes(samples, rate, tones, shift=0):
    sound = parselmouth.Sound(np.asarray(samples, dtype=float), rate)
    track = [(time, height + shift) for time, height in pitch_track(sound)]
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

    def score(self, sound, rate, shift=0):
        heard = self.listener.hear(sound, rate)
        words = max(
            heard_score(self.written, heard), heard_score(self.spoken, heard)
        )
        tones = self.tone_listener.hear(sound, rate, self.spoken)
        same = 0
        if len(tones) == len(self.tones):
            triples = zip(tones, self.tones, self.dictionary_tones)
            same = sum(tone in right for tone, *right in triples) / len(tones)
        shapes = right_shapes(sound, rate, self.tones, shift)
        total = words + TONE_WEIGHT * (same + shapes) / 2
        return total, heard, tones, shapes
