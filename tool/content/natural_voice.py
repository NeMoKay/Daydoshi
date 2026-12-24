import argparse
from dataclasses import dataclass
from pathlib import Path

import numpy as np
import onnxruntime
import parselmouth
from parselmouth.praat import call

from build_audio import (
    NASAL_SOUNDS,
    SPEAKER,
    Listener,
    frame_energy,
    heard_score,
    read_lexicon,
    save,
    syllable_sounds,
    word_phones,
)
from human_sound import read_list
from tone_check import (
    HIGHEST_PITCH,
    LOWEST_PITCH,
    MIDDLE_PITCH,
    PERFECT,
    Judge,
    ToneListener,
    pitch_track,
    syllable_spans,
)
from word_source import load_words

RATE = 24000
STEP = 600
STYLES = 510
STYLE_SIZE = 256
ENOUGH_TAKES = 1
GOOD_SHAPES = 0.5
HEAD = 0.22
TAIL = 0.24
FADE = 0.012
QUIET = 0.02
LEAD_IN = 0.04
CLOSURE_BEFORE = 0.05
CLOSURE_AFTER = 0.09
CLOSURE_FADE = 0.03
LIGHT_LENGTH = 0.6
LIGHT_STEPS = {"1": -8, "2": -3, "3": 2.5, "4": -7, "5": -1}
STEP_FREEDOM = 3
STEP_LIMIT = 5
LIGHT_ENOUGH = 0.85
LIGHT_LONGEST = 0.72
LIGHT_WANTED = 0.62
LIGHT_SHORTEST = 0.55
LIGHT_START = 0.02
LIGHT_JOIN = 0.012
FALSE_RISE = 1
PITCH_JUMP = 6
LOW_END = 0.1
LOW_END_FADE = 0.07
PARTICLE_FADE = 0.006
PARTICLE_FALL = 3
PARTICLE_HOSTS = {
    "的": "谁",
    "了": "来",
    "吗": "来",
    "们": "人",
    "呢": "人",
    "啊": "好",
    "地": "白",
    "得": "来",
    "过": "来",
    "着": "拿",
    "子": "房",
    "头": "石",
    "吧": "来",
}


@dataclass(frozen=True)
class Take:
    lead: tuple
    speed: float
    tail: tuple = ()

    @property
    def name(self):
        return f"{''.join(self.lead)}…{''.join(self.tail)} {self.speed}"


TAKES = (
    Take(("请", "说"), 0.85),
    Take(("老师", "说"), 0.85),
    Take(("听", "一", "听"), 0.85),
    Take(("我们", "再", "说"), 0.85),
    Take(("请", "说"), 0.78),
    Take(("请", "跟", "我", "读"), 0.85),
    Take(("请", "说"), 0.93),
    Take(("老师", "说"), 0.92),
    Take(("听", "一", "听"), 0.78),
    Take(("请", "说"), 0.7),
)
PARTICLE_TAKES = (
    Take((), 0.75, ("不", "对")),
    Take(("请", "说"), 0.75, ("不", "对")),
    Take((), 0.7, ("不", "多")),
    Take((), 0.8, ("对", "不", "对")),
)
LIGHT_TAKES = (
    Take((), 0.8, ("不", "对")),
    Take(("请", "说"), 0.85, ("不", "对")),
    Take((), 0.85, ("不", "多")),
    Take(("请", "说"), 0.85, ("对", "不", "对")),
    Take((), 0.9, ("对", "不", "对")),
    Take(("老师", "说"), 0.85, ("不", "对")),
    Take((), 0.75, ("不", "对")),
    Take(("请", "说"), 0.95, ("不", "多")),
    Take((), 0.7, ("对", "不", "对")),
    Take(("老师", "说"), 0.78, ("不", "多")),
)


class NaturalVoice:
    def __init__(self, folder, threads):
        self.tokens = {}
        for line in (folder / "tokens.txt").read_text(encoding="utf-8").splitlines():
            sign, number = line.rsplit(" ", 1)
            self.tokens[sign or " "] = int(number)
        self.lexicon = read_lexicon(folder / "lexicon-zh.txt")
        self.sounds = syllable_sounds(self.lexicon) | NASAL_SOUNDS
        settings = onnxruntime.SessionOptions()
        settings.intra_op_num_threads = threads
        self.model = onnxruntime.InferenceSession(
            str(folder / "model.onnx"), settings, providers=["CPUExecutionProvider"]
        )
        voices = np.fromfile(folder / "voices.bin", dtype=np.float32)
        self.styles = voices.reshape(-1, STYLES, 1, STYLE_SIZE)[SPEAKER]

    def numbers(self, phones):
        return [self.tokens[phone] for phone in phones.split()]

    def lead(self, words):
        numbers = []
        for word in words:
            pieces = [word] if word in self.lexicon else word
            for piece in pieces:
                numbers.extend(self.numbers(self.lexicon[piece]))
        return numbers

    def say(self, word, take, host=""):
        before = []
        if take.lead:
            before = [*self.lead(take.lead), self.tokens[","]]
        before += self.lead(host)
        middle = self.numbers(word_phones(word, self.sounds))
        after = self.lead(take.tail)
        row = [0, *before, *middle, *after, self.tokens["."], 0]
        sound, lengths = self.model.run(
            None,
            {
                "tokens": np.array([row], dtype=np.int64),
                "style": self.styles[min(len(row), STYLES - 1)],
                "speed": np.array([take.speed], dtype=np.float32),
            },
        )
        edges = np.cumsum(lengths) * STEP
        start = edges[len(before)]
        end = edges[len(before) + len(middle)]
        if host:
            return cut_particle(sound, int(start), int(end))
        return cut_out(sound, int(start), int(end), bool(after))


def last_quiet_frame(levels, border):
    quiet = np.where(levels < border)[0]
    return int(quiet[-1]) if len(quiet) else int(np.argmin(levels))


def pause_after(levels, size, first, end, border):
    late = min(len(levels), (end + int(TAIL * RATE)) // size)
    loud = np.where(levels[first:late] >= border)[0]
    return first + int(loud[-1]) + 4 if len(loud) else late


def closure_near(levels, size, place):
    early = max(0, place - int(CLOSURE_BEFORE * RATE)) // size
    late = min(len(levels), (place + int(CLOSURE_AFTER * RATE)) // size)
    return early + int(np.argmin(levels[early:late]))


def faded(part, fade_in, fade_out):
    result = part.astype(float)
    first, last = int(fade_in * RATE), int(fade_out * RATE)
    result[:first] *= np.linspace(0, 1, first)
    result[-last:] *= np.linspace(1, 0, last)
    return result


def cut_particle(sound, start, end):
    levels, size = frame_energy(sound, RATE)
    early = max(0, start - int(CLOSURE_BEFORE * RATE)) // size
    late = (start + int(CLOSURE_BEFORE * RATE)) // size
    first = early + int(np.argmin(levels[early:late]))
    last = closure_near(levels, size, end)
    return faded(sound[first * size : last * size], PARTICLE_FADE, CLOSURE_FADE)


def cut_out(sound, start, end, goes_on):
    levels, size = frame_energy(sound, RATE)
    border = levels[start // size : end // size].max() * QUIET
    early = max(0, start - int(HEAD * RATE)) // size
    first = early + last_quiet_frame(levels[early : start // size + 2], border)
    if goes_on:
        last = closure_near(levels, size, end)
    else:
        last = pause_after(levels, size, first, end, border)
    begin = max(0, first * size - int(LEAD_IN * RATE / 2))
    part = sound[begin : last * size]
    return faded(part, FADE, CLOSURE_FADE if goes_on else FADE)


def lowest_place(track, span):
    start, end = span
    early = start + (end - start) * 0.3
    inside = [point for point in track if early <= point[0] <= end]
    if not inside:
        return None
    usual = np.median([height for _, height in inside])
    inside = [point for point in inside if abs(point[1] - usual) < PITCH_JUMP]
    moment, height = min(inside, key=lambda point: point[1])
    return moment, height, inside[-1][1] - height


def without_rise(manipulation, moment, height, length):
    level = MIDDLE_PITCH * 2 ** (height / 12)
    tier = call(manipulation, "Extract pitch tier")
    call(tier, "Remove points between", moment, length)
    call(tier, "Add point", moment, level)
    call(tier, "Add point", length, level * 0.97)
    call([manipulation, tier], "Replace pitch tier")


def shorter(manipulation, start, end, share, length):
    tier = call("Create DurationTier", "light", 0, length)
    for moment, value in ((start, 1), (start, share), (end, share), (end, 1)):
        place = moment - 0.001 if moment == start and value == 1 else moment
        place = moment + 0.001 if moment == end and value == 1 else place
        call(tier, "Add point", place, value)
    call([manipulation, tier], "Replace duration tier")


def calm_ending(sound, tones):
    if tones[-1] == "4":
        return calm_fall(sound, tones)
    if len(tones) > 1 and tones[-1] == "5":
        return calm_light(sound, tones)
    return sound


def calm_fall(sound, tones):
    speech = parselmouth.Sound(np.asarray(sound, dtype=float), RATE)
    track = pitch_track(speech)
    spans = syllable_spans(speech, len(tones), track)
    found = lowest_place(track, spans[-1]) if spans else None
    if found is None or found[2] < FALSE_RISE:
        return sound
    moment, height, _ = found
    manipulation = call(
        speech, "To Manipulation", 0.01, LOWEST_PITCH, HIGHEST_PITCH
    )
    without_rise(manipulation, moment, height, speech.duration)
    changed = call(manipulation, "Get resynthesis (overlap-add)").values[0]
    end = int((moment + LOW_END) * RATE)
    return faded(joined(sound, changed, moment)[:end], 0, LOW_END_FADE)


def calm_light(sound, tones):
    speech = parselmouth.Sound(np.asarray(sound, dtype=float), RATE)
    track = pitch_track(speech)
    spans = syllable_spans(speech, len(tones), track)
    if spans is None:
        return sound
    start, end = spans[-1]
    found = lowest_place(track, spans[-1])
    full = [
        right - left for (left, right), tone in zip(spans, tones) if tone != "5"
    ]
    if not full or found is None:
        return sound
    moment, height, rise = found
    length = (end - start) / np.mean(full)
    share = max(LIGHT_SHORTEST, LIGHT_WANTED / length)
    is_long = length > LIGHT_LONGEST
    if not is_long and rise < FALSE_RISE:
        return sound
    manipulation = call(
        speech, "To Manipulation", 0.01, LOWEST_PITCH, HIGHEST_PITCH
    )
    begin = start + LIGHT_START
    if rise >= FALSE_RISE:
        without_rise(manipulation, moment, height, speech.duration)
    if is_long:
        shorter(manipulation, begin, end, share, speech.duration)
    changed = call(manipulation, "Get resynthesis (overlap-add)").values[0]
    return joined(sound, changed, begin if is_long else min(begin, moment))


def joined(before, after, moment):
    place, size = int(moment * RATE), int(LIGHT_JOIN * RATE)
    result = after.copy()
    result[: place - size] = before[: place - size]
    share = np.linspace(0, 1, size)
    left = before[place - size : place]
    right = after[place - size : place]
    result[place - size : place] = left * (1 - share) + right * share
    return result


def middle_height(track, span):
    start, end = span
    edge = (end - start) * 0.2
    inside = [height for time, height in track if start + edge <= time <= end - edge]
    return float(np.mean(inside)) if inside else None


def lightness(sound, tones):
    speech = parselmouth.Sound(np.asarray(sound, dtype=float), RATE)
    track = pitch_track(speech)
    spans = syllable_spans(speech, len(tones), track)
    if spans is None:
        return 0
    worst = 1
    for place, tone in enumerate(tones):
        if tone != "5" or place == 0:
            continue
        before, light = spans[place - 1], spans[place]
        heights = middle_height(track, before), middle_height(track, light)
        if None in heights:
            return 0
        length = (light[1] - light[0]) / (before[1] - before[0])
        step = heights[1] - heights[0] - LIGHT_STEPS[tones[place - 1]]
        long = max(0, length / LIGHT_LENGTH - 1)
        far = max(0, abs(step) - STEP_FREEDOM) / STEP_LIMIT
        worst = min(worst, 1 - long, 1 - far)
    return max(0, worst)


def good(judge, word, heard, tones, shapes):
    if heard_score(judge.spoken, heard) == 0 and heard != word["hanzi"]:
        return False
    if shapes < GOOD_SHAPES and heard != word["hanzi"]:
        return False
    said = tones.ljust(len(judge.tones))
    return all(
        right == "5" or tone == right or tone == written == "3"
        for right, written, tone in zip(judge.tones, judge.dictionary_tones, said)
    )


def best_take(voice, judge, word):
    is_light = "5" in judge.tones[1:]
    best = None
    for tried, take in enumerate(LIGHT_TAKES if is_light else TAKES, start=1):
        sound = calm_ending(voice.say(word, take), judge.tones)
        score, heard, tones, shapes = judge.score(sound, RATE)
        settled = good(judge, word, heard, tones, shapes)
        light = round(lightness(sound, judge.tones), 2) if is_light else 1
        rank = (settled, light if light < LIGHT_ENOUGH else 1, score)
        if best is None or rank > best[0]:
            best = (rank, sound, heard, tones, shapes, light, take.name)
        if tried >= ENOUGH_TAKES and best[0][0] and best[0][1] == 1:
            break
        if score >= PERFECT and rank[1] == 1:
            break
    return best


def fall_of(sound):
    track = pitch_track(parselmouth.Sound(sound, RATE))
    if len(track) < 12:
        return -1, 0
    heights = [height for _, height in track]
    third = len(heights) // 3
    fall = np.mean(heights[:third]) - np.mean(heights[third : 2 * third + 1])
    return float(fall), track[-1][0] - track[0][0]


def best_particle(voice, word):
    best = None
    for take in PARTICLE_TAKES:
        sound = voice.say(word, take, PARTICLE_HOSTS[word["hanzi"]])
        fall, length = fall_of(sound)
        rank = (fall >= PARTICLE_FALL, length)
        if best is None or rank > best[0]:
            best = (rank, sound, round(fall, 1), round(length, 2), take.name)
    return best


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--hsk", type=Path, required=True)
    parser.add_argument("--voice", type=Path, required=True)
    parser.add_argument("--listener", type=Path, required=True)
    parser.add_argument("--tone-listener", type=Path, required=True)
    parser.add_argument("--work-dir", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--only", type=Path)
    parser.add_argument("--part", type=int, default=0)
    parser.add_argument("--parts", type=int, default=1)
    parser.add_argument("--threads", type=int, default=2)
    options = parser.parse_args()

    recorded = read_list(Path(__file__).parent / "voice" / "recordings.txt")
    words = [word for word in load_words(options.hsk) if word["no"] not in recorded]
    if options.only:
        chosen = {int(line) for line in options.only.read_text().split()}
        words = [word for word in words if word["no"] in chosen]
    work_dir = options.work_dir / f"natural-{options.part}"
    work_dir.mkdir(parents=True, exist_ok=True)
    options.output.mkdir(parents=True, exist_ok=True)
    voice = NaturalVoice(options.voice, options.threads)
    listener = Listener(options.listener, 1)
    tone_listener = ToneListener(options.tone_listener, work_dir)

    report = work_dir / "report.tsv"
    done = set()
    if report.exists():
        lines = report.read_text(encoding="utf-8").splitlines()
        done = {int(line.split("\t")[0]) for line in lines}
    with report.open("a", encoding="utf-8") as log:
        for word in words[options.part :: options.parts]:
            if word["no"] in done:
                continue
            judge = Judge(listener, tone_listener, word)
            if judge.tones == "5":
                rank, sound, *details = best_particle(voice, word)
            else:
                rank, sound, *details = best_take(voice, judge, word)
            save(sound, RATE, options.output / f"{word['no']}.m4a")
            row = [word["no"], word["hanzi"], judge.tones, f"{rank[-1]:.2f}"]
            row += [int(rank[0]), *details]
            log.write("\t".join(str(value) for value in row) + "\n")
            log.flush()


if __name__ == "__main__":
    main()
