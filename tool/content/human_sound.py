import wave

import numpy as np

FRAME = 0.01
LOUDNESS = 0.11
PEAK = 0.95
LEAD = 0.05
TAIL = 0.08
FADE = 0.015
LONGEST_PAUSE = 0.16
CLICK_LENGTH = 0.05
WEAK_PART = 0.06
RUMBLE = 70


def read_list(path):
    rows = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        number, source, name = line.split("\t")
        rows[int(number)] = (source, name)
    return rows


def read_wave(path):
    with wave.open(str(path), "rb") as source:
        rate = source.getframerate()
        data = source.readframes(source.getnframes())
    return np.frombuffer(data, dtype="<i2") / 32768, rate


def without_rumble(sound, rate):
    padded = np.concatenate([sound, np.zeros(rate // 5)])
    waves = np.fft.rfft(padded)
    pitches = np.fft.rfftfreq(len(padded), 1 / rate)
    kept = 1 / (1 + (RUMBLE / np.maximum(pitches, 1)) ** 4)
    return np.fft.irfft(waves * kept, len(padded))[: len(sound)]


def frame_levels(sound, rate):
    size = int(rate * FRAME)
    frames = len(sound) // size
    cut = sound[: frames * size].reshape(frames, size)
    return np.sqrt(np.mean(cut**2, axis=1)), size


def noise_level(levels):
    quiet = np.sort(levels)[: max(3, len(levels) // 10)]
    return float(np.median(quiet))


def loud_groups(levels):
    noise = noise_level(levels)
    border = max(noise * 3.5, levels.max() * 0.012)
    loud = np.where(levels > border)[0]
    groups = []
    for index in loud:
        if groups and index - groups[-1][1] <= LONGEST_PAUSE / FRAME:
            groups[-1][1] = index
        else:
            groups.append([index, index])
    return groups


def spoken_part(sound, rate):
    levels, size = frame_levels(sound, rate)
    groups = loud_groups(levels)
    if not groups:
        return sound
    powers = [float((levels[a : b + 1] ** 2).sum()) for a, b in groups]
    best = max(powers)
    kept = [
        (start, end)
        for (start, end), power in zip(groups, powers)
        if power > best * WEAK_PART and (end - start + 1) * FRAME > CLICK_LENGTH
    ]
    if not kept:
        kept = [tuple(groups[powers.index(best)])]
    start = max(0, int(kept[0][0] * size - LEAD * rate))
    end = min(len(sound), int((kept[-1][1] + 1) * size + TAIL * rate))
    return softened(sound[start:end], rate)


def softened(sound, rate):
    part = sound.copy()
    fade = min(int(rate * FADE), len(part) // 3)
    part[:fade] *= np.linspace(0, 1, fade)
    part[-fade:] *= np.linspace(1, 0, fade)
    return part


def last_syllable(sound, rate):
    part = spoken_part(sound, rate)
    levels, size = frame_levels(part, rate)
    smooth = np.convolve(levels, np.ones(3) / 3, "same")
    start, end = int(len(smooth) * 0.42), int(len(smooth) * 0.72)
    border = start + int(np.argmin(smooth[start:end]))
    piece = part[border * size :].copy()
    fade = int(rate * FADE / 3)
    piece[:fade] *= np.linspace(0, 1, fade)
    return piece


def loud_enough(sound):
    strong = np.abs(sound) > np.abs(sound).max() * 0.05
    level = np.sqrt(np.mean(sound[strong] ** 2)) if strong.any() else 1e-6
    gain = min(LOUDNESS * 1.25 / level, PEAK / max(np.abs(sound).max(), 1e-6))
    return sound * gain

