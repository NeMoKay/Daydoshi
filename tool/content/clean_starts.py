import argparse
from multiprocessing import Pool
from pathlib import Path

import numpy as np
import parselmouth

from build_audio import Listener, save
from human_sound import read_list
from tone_check import pitch_track, read_sound
from word_source import load_words

STEP = 0.005
WINDOW = 0.02
VOICE_LOW = 90
VOICE_HIGH = 1000
START = 0.2
LONGEST_PAUSE = 0.25
FALL_AFTER = 4
QUIETEST = 24
RISE_AFTER = 6
LOUDER_AFTER = 3
FALL_SHARE = 0.75
FADE = 0.008
RUN_GAP = 0.018
RUN_POINTS = 3
RUN_LENGTH = 0.02
RUN_START = 0.15
RUN_END = 0.17
RUN_TAIL = 0.012
NEAR_BURST = 0.04
NEAR_RUN = 0.07
SOFT_STOPS = ("b", "d", "g")
NOISY_STARTS = (*SOFT_STOPS, "p", "t", "k", "z", "c", "s", "j", "q", "x", "f", "h")

listener = None


def voice_levels(sound, rate):
    size = int(WINDOW * rate)
    window = np.hanning(size)
    pitches = np.fft.rfftfreq(size, 1 / rate)
    voiced = (pitches > VOICE_LOW) & (pitches < VOICE_HIGH)
    levels = []
    for start in range(0, max(1, len(sound) - size), int(STEP * rate)):
        waves = np.abs(np.fft.rfft(sound[start : start + size] * window))
        levels.append(10 * np.log10(np.sum(waves[voiced] ** 2) + 1e-9))
    padded = np.pad(np.array(levels), 1, mode="edge")
    return np.convolve(padded, np.ones(3) / 3, "valid")


def early_burst(levels):
    loudest = levels.max()
    peak = 0
    for index in range(1, min(int(START / STEP), len(levels))):
        if levels[index] > levels[peak]:
            peak = index
        elif levels[index] < levels[peak] - FALL_AFTER and levels[peak] > loudest - QUIETEST:
            return peak, index
    return None


def pause_after(levels, peak, start):
    quietest = start
    for index in range(start, min(len(levels), start + int(LONGEST_PAUSE / STEP))):
        louder = levels[index] > levels[peak] + LOUDER_AFTER
        if levels[index] < levels[quietest]:
            quietest = index
        elif louder and levels[index] > levels[quietest] + RISE_AFTER:
            return quietest
    return None


def burst_before_word(sound, rate):
    levels = voice_levels(sound, rate)
    burst = early_burst(levels)
    if burst is None:
        return None
    peak, start = burst
    quietest = pause_after(levels, peak, start)
    if quietest is None:
        return None
    border = levels[peak] - (levels[peak] - levels[quietest]) * FALL_SHARE
    end = next(index for index in range(peak, quietest + 1) if levels[index] <= border)
    return peak * STEP, (end + WINDOW / STEP / 2) * STEP


def first_voiced_run(times):
    run = []
    for time in times:
        if run and time - run[-1] > RUN_GAP:
            if len(run) >= RUN_POINTS or run[-1] - run[0] >= RUN_LENGTH:
                return run[0], run[-1], time
            run = []
        run.append(time)
    return None


def remnant_end(sound, rate, first_sound):
    burst = burst_before_word(sound, rate)
    if burst is None:
        return None
    peak, end = burst
    times = [time for time, _ in pitch_track(parselmouth.Sound(sound, rate))]
    if first_sound in SOFT_STOPS:
        near = [time for time in times if abs(time - peak) < NEAR_BURST]
        return end if len(near) >= RUN_POINTS else None
    run = first_voiced_run(times)
    if run is None:
        return None
    first, last, following = run
    early = first <= RUN_START and last <= RUN_END
    same = abs(peak - (first + last) / 2) <= NEAR_RUN
    if early and same and following - last >= RUN_LENGTH:
        return min(end, last + RUN_TAIL)
    return None


def prepare(listener_path):
    global listener
    listener = Listener(listener_path, 1)


def clean(job):
    path, hanzi, first_sound = job
    samples, rate = read_sound(path)
    sound = np.asarray(samples, dtype=float)
    end = remnant_end(sound, rate, first_sound)
    if end is None:
        return None
    word = sound[int(end * rate) :].copy()
    fade = int(FADE * rate)
    word[:fade] *= np.linspace(0, 1, fade)
    if listener.hear(word, rate) not in (hanzi, listener.hear(sound, rate)):
        return None
    save(word, rate, path)
    return hanzi


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--hsk", type=Path, required=True)
    parser.add_argument("--listener", type=Path, required=True)
    parser.add_argument("--words", type=Path, required=True)
    parser.add_argument("--processes", type=int, default=3)
    options = parser.parse_args()

    recorded = read_list(Path(__file__).parent / "voice" / "recordings.txt")
    jobs = [
        (options.words / f"{word['no']}.m4a", word["hanzi"], word["pinyin_numbered"][0])
        for word in load_words(options.hsk)
        if word["no"] not in recorded and word["pinyin_numbered"].startswith(NOISY_STARTS)
    ]
    with Pool(options.processes, initializer=prepare, initargs=(options.listener,)) as pool:
        cleaned = [hanzi for hanzi in pool.map(clean, jobs, chunksize=20) if hanzi]
    print(f"Убран обрывок перед словом: {len(cleaned)} ({' '.join(cleaned)})")


if __name__ == "__main__":
    main()
