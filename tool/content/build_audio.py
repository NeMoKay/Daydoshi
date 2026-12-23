import argparse
import json
import re
import subprocess
import wave
from pathlib import Path

import numpy as np
import sherpa_onnx
from pypinyin import Style, lazy_pinyin, pinyin

HSK_LEVELS = (1, 2, 3, 4)
SPEAKER = 11
WORD_SPEEDS = (0.85, 0.8, 0.95, 0.75, 1.0)
EXAMPLE_SPEEDS = (0.9, 0.85, 1.0)
LOUDNESS = 0.11
PEAK = 0.95
BIT_RATE = 40000
KEY_LEAD = "龘"
KEY_START = 0x4E00
NASAL_SOUNDS = {"ng": "ㄣ"}
CHINESE = re.compile(r"[\u4e00-\u9fff]")


def syllables(numbered):
    text = re.split(r"[/,]", numbered.lower())[0]
    text = text.replace("ü", "v").replace("u:", "v")
    return re.findall(r"([a-z]+)([1-5])(r(?![a-z]))?", re.sub(r"[^a-z0-9]", "", text))


def read_lexicon(path):
    lexicon = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        word, _, phones = line.partition(" ")
        lexicon.setdefault(word, phones)
    return lexicon


def syllable_sounds(lexicon):
    votes = {}
    for word, phones in lexicon.items():
        if len(word) > 2 or not all(CHINESE.match(sign) for sign in word):
            continue
        sounds = [group.strip() for group in re.split(r"[1-5]", phones) if group.strip()]
        readings = lazy_pinyin(word, v_to_u=False)
        if len(sounds) != len(readings) or "R" in phones:
            continue
        for syllable, sound in zip(readings, sounds):
            counts = votes.setdefault(syllable.replace("ü", "v"), {})
            counts[sound] = counts.get(sound, 0) + 1
    return {
        syllable: max(counts, key=counts.get)
        for syllable, counts in votes.items()
    }


def word_phones(word, sounds):
    parts = syllables(word["pinyin_numbered"])
    tones = [part[1] for part in parts]
    surface = [tone for tone in re.findall(r"\d", word["tone_sandhi_surface"] or "")]
    if len(surface) == len(tones):
        tones = [("5" if tone == "0" else tone) for tone in surface]
    phones = []
    for (syllable, _, erhua), tone in zip(parts, tones):
        phones.append(sounds[syllable])
        if erhua:
            phones.append("R")
        phones.append(tone)
    return " ".join(phones)


def word_key(index):
    return KEY_LEAD + chr(KEY_START + index)


def write_lexicon(path, words, lexicon):
    sounds = syllable_sounds(lexicon) | NASAL_SOUNDS
    lines = []
    known = set()
    for index, word in enumerate(words):
        phones = word_phones(word, sounds)
        lines.append(f"{word_key(index)} {phones}")
        if len(word["hanzi"]) > 1 and word["hanzi"] not in known:
            known.add(word["hanzi"])
            lines.append(f"{word['hanzi']} {phones}")
    lines.extend(
        f"{word} {phones}" for word, phones in lexicon.items() if word not in known
    )
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def open_voice(folder, lexicon, threads):
    kokoro = sherpa_onnx.OfflineTtsKokoroModelConfig(
        model=str(folder / "model.onnx"),
        voices=str(folder / "voices.bin"),
        tokens=str(folder / "tokens.txt"),
        data_dir=str(folder / "espeak-ng-data"),
        lexicon=str(lexicon),
    )
    model = sherpa_onnx.OfflineTtsModelConfig(kokoro=kokoro, num_threads=threads)
    return sherpa_onnx.OfflineTts(sherpa_onnx.OfflineTtsConfig(model=model))


class Listener:
    def __init__(self, folder, threads):
        self.recognizer = sherpa_onnx.OfflineRecognizer.from_zipformer_ctc(
            model=str(folder / "model.int8.onnx"),
            tokens=str(folder / "tokens.txt"),
            num_threads=threads,
        )

    def hear(self, samples, rate):
        positions = np.arange(0, len(samples), rate / 16000)
        sound = np.interp(positions, np.arange(len(samples)), samples)
        padded = np.concatenate([np.zeros(6400), sound, np.zeros(9600)])
        stream = self.recognizer.create_stream()
        stream.accept_waveform(16000, padded.astype(np.float32))
        self.recognizer.decode_stream(stream)
        return "".join(CHINESE.findall(stream.result.text))


def heard_score(expected, heard):
    readings = pinyin(heard, style=Style.TONE3, heteronym=True, neutral_tone_with_five=True)
    if len(readings) != len(expected):
        return 0
    score = 1
    for (syllable, tone, _), options in zip(expected, readings):
        plain = {option.rstrip("12345").replace("ü", "v") for option in options}
        if syllable not in plain:
            return 0
        exact = {option.replace("ü", "v") for option in options}
        if tone != "5" and syllable + tone not in exact:
            score = 0.5
    return score


def frame_energy(samples, rate):
    size = int(rate * 0.01)
    frames = len(samples) // size
    cut = samples[: frames * size].reshape(frames, size)
    return np.sqrt(np.mean(cut**2, axis=1)), size


def trim(samples, rate):
    energy, size = frame_energy(samples, rate)
    if len(energy) == 0 or energy.max() == 0:
        return samples
    loud = np.where(energy > energy.max() * 0.03)[0]
    start = max(0, (loud[0] - 5) * size)
    end = min(len(samples), (loud[-1] + 9) * size)
    result = samples[start:end].copy()
    fade = min(int(rate * 0.012), len(result) // 2)
    result[:fade] *= np.linspace(0, 1, fade)
    result[-fade:] *= np.linspace(1, 0, fade)
    return result


def first_halves(samples, rate):
    sound = trim(samples, rate)
    energy, size = frame_energy(sound, rate)
    smooth = np.convolve(energy, np.ones(5) / 5, "same")
    start, end = int(len(smooth) * 0.3), int(len(smooth) * 0.7)
    lows = [
        index
        for index in range(start, end)
        if smooth[index] == smooth[max(0, index - 6) : index + 7].min()
    ]
    lows.sort(key=lambda index: smooth[index])
    return [trim(sound[: index * size], rate) for index in lows[:3]]


def say_word(voice, listener, key, expected):
    best = (-1, None)
    for speed in WORD_SPEEDS:
        pair = voice.generate(f"{key}，{key}。", sid=SPEAKER, speed=speed)
        rate = pair.sample_rate
        options = first_halves(np.array(pair.samples), rate)
        single = voice.generate(f"{key}。", sid=SPEAKER, speed=speed)
        options.append(trim(np.array(single.samples), rate))
        for option in options:
            score = heard_score(expected, listener.hear(option, rate))
            if score > best[0]:
                best = (score, option)
            if score == 1:
                return best
    return best


def say_example(voice, listener, text):
    expected = lazy_pinyin("".join(CHINESE.findall(text)))
    best = (-1, None)
    for speed in EXAMPLE_SPEEDS:
        audio = voice.generate(text, sid=SPEAKER, speed=speed)
        sound = trim(np.array(audio.samples), audio.sample_rate)
        heard = lazy_pinyin(listener.hear(sound, audio.sample_rate))
        same = sum(left == right for left, right in zip(expected, heard))
        score = same / max(len(expected), len(heard), 1)
        if score > best[0]:
            best = (score, sound)
        if score == 1:
            break
    return best


def save(samples, rate, target):
    level = np.sqrt(np.mean(samples**2))
    gain = min(LOUDNESS / max(level, 1e-6), PEAK / max(np.abs(samples).max(), 1e-6))
    data = (samples * gain * 32767).astype("<i2")
    raw = target.with_suffix(".wav")
    with wave.open(str(raw), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(rate)
        output.writeframes(data.tobytes())
    command = ["afconvert", "-f", "m4af", "-d", "aac", "-b", str(BIT_RATE), str(raw), str(target)]
    subprocess.run(command, check=True)
    raw.unlink()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--hsk", type=Path, required=True)
    parser.add_argument("--voice", type=Path, required=True)
    parser.add_argument("--listener", type=Path, required=True)
    parser.add_argument("--work-dir", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--part", type=int, default=0)
    parser.add_argument("--parts", type=int, default=1)
    parser.add_argument("--limit", type=int)
    options = parser.parse_args()

    all_words = json.loads(options.hsk.read_text(encoding="utf-8"))
    words = [word for word in all_words if word["level"] in HSK_LEVELS]
    lexicon_path = options.work_dir / f"lexicon-{options.part}.txt"
    write_lexicon(lexicon_path, words, read_lexicon(options.voice / "lexicon-zh.txt"))
    voice = open_voice(options.voice, lexicon_path, 2)
    listener = Listener(options.listener, 1)
    rate = voice.sample_rate
    for folder in ("words", "examples"):
        (options.output / folder).mkdir(parents=True, exist_ok=True)

    report = options.work_dir / f"audio-{options.part}.tsv"
    selected = list(enumerate(words))[options.part :: options.parts][: options.limit]
    with report.open("a", encoding="utf-8") as log:
        for index, word in selected:
            target = options.output / "words" / f"{word['no']}.m4a"
            if not target.exists():
                expected = syllables(word["pinyin_numbered"])
                score, sound = say_word(voice, listener, word_key(index), expected)
                save(sound, rate, target)
                log.write(f"word\t{word['no']}\t{word['hanzi']}\t{score}\n")
            target = options.output / "examples" / f"{word['no']}.m4a"
            if not target.exists():
                score, sound = say_example(voice, listener, word["example_zh"])
                save(sound, rate, target)
                log.write(f"example\t{word['no']}\t{word['example_zh']}\t{score:.2f}\n")
            log.flush()


if __name__ == "__main__":
    main()
