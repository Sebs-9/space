"""Render the original score for the 33-second Caldera Accord cinematic."""
import argparse
import wave

import numpy as np


RATE = 48000
DURATION = 33
TAU = 2.0 * np.pi


def note(midi):
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def smooth(x, start, end):
    phase = np.clip((x - start) / (end - start), 0.0, 1.0)
    return phase * phase * (3.0 - 2.0 * phase)


def score():
    clock = np.arange(DURATION * RATE) / RATE
    mix = np.zeros((clock.size, 2), dtype=np.float64)
    rng = np.random.default_rng(737)

    def add(start, length, generator, pan=0.0):
        first = int(start * RATE)
        count = min(int(length * RATE), len(clock) - first)
        time = np.arange(count) / RATE
        signal = generator(time)
        gains = np.sqrt([(1 - pan) * 0.5, (1 + pan) * 0.5])
        mix[first:first + count] += signal[:, None] * gains

    def ensemble(time, midi, length, phase):
        frequency = note(midi)
        beat = np.sin(TAU * (frequency * time + 0.075 * np.sin(time * 1.9 + phase)))
        beat += 0.52 * np.sin(TAU * frequency * 1.004 * time + phase)
        beat += 0.17 * np.sin(TAU * frequency * 2.0 * time + phase * 0.5)
        envelope = smooth(time, 0.0, 1.2) * (1.0 - smooth(time, length - 2.1, length))
        return beat * envelope * 0.050

    chords = [
        (0.0, 9.9, (38, 50, 57, 65)),
        (7.5, 6.6, (34, 46, 53, 60)),
        (12.4, 8.0, (36, 48, 55, 63)),
        (20.8, 8.0, (38, 50, 57, 64)),
        (26.9, 6.1, (38, 45, 57, 62)),
    ]
    for start, length, pitches in chords:
        for index, pitch in enumerate(pitches):
            add(start, length, lambda t, p=pitch, l=length, i=index: ensemble(t, p, l, i * 1.1),
                pan=(-0.40, -0.18, 0.25, 0.44)[index])

    def impact(time, energy):
        sub = np.sin(TAU * (39.0 * time + 32.0 * (1 - np.exp(-time * 4.5)) / 4.5))
        air = np.sin(TAU * 91.0 * time) * 0.25 + rng.normal(0, 0.14, time.size)
        return (sub * 0.7 + air) * smooth(time, 0.0, 0.019) * np.exp(-time * 2.1) * energy

    for start, strength in [(4.62, 0.23), (9.2, 0.24), (12.95, 0.43), (16.25, 0.20), (21.30, 0.29), (27.4, 0.23)]:
        add(start, 2.7, lambda t, energy=strength: impact(t, energy))

    def sweep(time, length, pitch):
        envelope = np.sin(np.pi * time / length) ** 1.6
        phase = TAU * (pitch * time + 6.0 * time ** 2)
        anchors = rng.normal(0.0, 0.52, size=round(length * 800) + 3)
        breath = np.interp(time * 800, np.arange(anchors.size), anchors)
        return (np.sin(phase) * 0.078 + breath * 0.11 + np.sin(phase * 1.69) * 0.041) * envelope

    for start, length, pitch, pan in [
        (2.9, 2.0, 31.0, -0.5), (7.2, 4.45, 32.0, 0.35),
        (11.9, 1.30, 65.0, -0.4), (19.05, 2.30, 25.0, 0.28), (25.1, 2.95, 45.0, -0.35),
    ]:
        add(start, length, lambda t, l=length, p=pitch: sweep(t, l, p), pan)

    def ping(time, midi):
        freq = note(midi)
        carrier = np.sin(TAU * freq * time) + 0.26 * np.sin(TAU * freq * 2.01 * time)
        return carrier * smooth(time, 0.0, 0.02) * np.exp(-time * 1.77) * 0.067

    for start, midi, pan in [(4.8, 62, -0.21), (6.4, 69, 0.18), (8.0, 65, -0.10),
                              (21.8, 62, -0.25), (24.1, 69, 0.21), (28.1, 65, -0.12),
                              (29.9, 62, 0.10)]:
        add(start, 2.8, lambda t, pitch=midi: ping(t, pitch), pan)

    fade = smooth(clock, 0.0, 0.35) * (1.0 - smooth(clock, 31.9, 33.0))
    mix *= fade[:, None]
    peak = np.max(np.abs(mix))
    return (np.clip(mix / peak * 0.83, -1.0, 1.0) * 32767).astype("<i2")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output")
    args = parser.parse_args()
    with wave.open(args.output, "wb") as stream:
        stream.setnchannels(2)
        stream.setsampwidth(2)
        stream.setframerate(RATE)
        stream.writeframes(score().tobytes())


if __name__ == "__main__":
    main()
