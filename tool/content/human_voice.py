import argparse
import subprocess
import tempfile
from multiprocessing import Pool
from pathlib import Path

import numpy as np
import parselmouth

from build_audio import save
from human_sound import (
    FRAME,
    frame_levels,
    last_syllable,
    loud_enough,
    read_list,
    read_wave,
    softened,
    spoken_part,
    without_rumble,
)
from tone_check import pitch_track
from word_source import load_words

RATE = 24000
FOLDERS = {
    "words": ("96k/hsk", "cmn-{}.mp3"),
    "endings": ("96k/hsk", "cmn-{}.mp3"),
    "syllables": ("64k/syllabs", "cmn-{}.mp3"),
}
SILENCE = 0.02
VOICE = 0.04
KEPT_SILENCE = 0.05
GAP_BEFORE = 0.1
GAP_BEFORE_BREATHY = 0.17
GAP_AFTER = 0.09
BREATHY_STARTS = ("p", "t", "k", "c", "q")


def source_path(options, source, name):
    if source == "commons":
        return options.commons / name
    folder, pattern = FOLDERS[source]
    return options.recordings / folder / pattern.format(name)


def read_recording(path):
    with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
        command = ["afconvert", "-f", "WAVE", "-d", f"LEI16@{RATE}", "-c", "1"]
        subprocess.run([*command, str(path), raw.name], check=True)
        return read_wave(raw.name)[0]


def frames_until_silence(levels, border, gap):
    quiet = 0
    for place, level in enumerate(levels):
        quiet = quiet + 1 if level < border else 0
        if quiet >= gap / FRAME:
            return place + 1 - quiet
    return len(levels)


def only_word(sound, rate, breathy):
    levels, size = frame_levels(sound, rate)
    speech = parselmouth.Sound(np.asarray(sound, dtype=float), rate)
    frames = [int(time / FRAME) for time, _ in pitch_track(speech)]
    voiced = [
        frame
        for frame in frames
        if frame < len(levels) and levels[frame] > levels.max() * VOICE
    ]
    if not voiced:
        return sound
    border = levels.max() * SILENCE
    gap = GAP_BEFORE_BREATHY if breathy else GAP_BEFORE
    before = frames_until_silence(levels[: voiced[0]][::-1], border, gap)
    after = frames_until_silence(levels[voiced[-1] + 1 :], border, GAP_AFTER)
    kept = int(KEPT_SILENCE / FRAME)
    start = max(0, voiced[0] - before - kept)
    end = min(len(levels), voiced[-1] + 1 + after + kept)
    if start == 0 and end == len(levels):
        return sound
    return softened(sound[start * size : end * size], rate)


def build(job):
    path, source, breathy, target = job
    sound = without_rumble(read_recording(path), RATE)
    part = last_syllable if source == "endings" else spoken_part
    word = only_word(part(sound, RATE), RATE, breathy)
    save(loud_enough(word), RATE, target)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--hsk", type=Path, required=True)
    parser.add_argument("--recordings", type=Path, required=True)
    parser.add_argument("--commons", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--processes", type=int, default=4)
    options = parser.parse_args()

    options.output.mkdir(parents=True, exist_ok=True)
    chosen = read_list(Path(__file__).parent / "voice" / "recordings.txt")
    breathy = {
        word["no"]: word["pinyin_numbered"].startswith(BREATHY_STARTS)
        for word in load_words(options.hsk)
    }
    jobs = [
        (
            source_path(options, source, name),
            source,
            breathy[number],
            options.output / f"{number}.m4a",
        )
        for number, (source, name) in chosen.items()
    ]
    lost = [str(path) for path, *_ in jobs if not path.exists()]
    if lost:
        raise FileNotFoundError(f"Нет записей: {', '.join(lost[:10])}")
    with Pool(options.processes) as pool:
        pool.map(build, jobs, chunksize=20)
    print(f"Живых записей: {len(jobs)}")


if __name__ == "__main__":
    main()
