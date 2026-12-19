"""Generate a small original, royalty-free ambient loop without dependencies."""
import array
import math
import struct
import wave
from pathlib import Path

RATE = 22050
DURATION = 32.0
LENGTH = int(RATE * DURATION)
OUTPUT = Path(__file__).resolve().parents[1] / "assets/audio/roadside-theme-v1.wav"
SAMPLES = array.array("f", [0.0]) * LENGTH


def frequency(note: int) -> float:
    return 440.0 * 2.0 ** ((note - 69) / 12.0)


def add_pad(note: int, start: float, duration: float, volume: float) -> None:
    freq = frequency(note)
    start_sample = max(0, int(start * RATE))
    end_sample = min(LENGTH, int((start + duration) * RATE))
    for index in range(start_sample, end_sample):
        t = index / RATE - start
        fade_in = min(1.0, max(0.0, t / 1.5))
        fade_out = min(1.0, max(0.0, (duration - t) / 1.5))
        envelope = fade_in * fade_out
        phase = math.tau * freq * t
        tone = math.sin(phase) + 0.18 * math.sin(phase * 2.0) + 0.07 * math.sin(phase * 3.0)
        SAMPLES[index] += volume * envelope * tone


def add_pluck(note: int, start: float, volume: float) -> None:
    freq = frequency(note)
    duration = 2.6
    start_sample = max(0, int(start * RATE))
    end_sample = min(LENGTH, int((start + duration) * RATE))
    for index in range(start_sample, end_sample):
        t = index / RATE - start
        envelope = (1.0 - math.exp(-t * 28.0)) * math.exp(-t * 2.2)
        phase = math.tau * freq * t
        tone = math.sin(phase) + 0.28 * math.sin(phase * 2.0) + 0.10 * math.sin(phase * 3.0)
        SAMPLES[index] += volume * envelope * tone


# Soft, slow chords with a sparse, music-box-like melody.
CHORDS = [(48, 52, 55), (45, 48, 52), (41, 45, 48), (43, 47, 50)]
MELODIES = [
    (60, 64, 67, 72, 67, 64, 62, 64),
    (57, 60, 64, 69, 64, 60, 59, 60),
    (57, 60, 65, 69, 65, 60, 57, 60),
    (55, 59, 62, 67, 62, 59, 62, 67),
]
for chord_index, chord in enumerate(CHORDS):
    chord_start = chord_index * 8.0
    for note in chord:
        add_pad(note, chord_start - 0.7, 9.4, 0.035)
    for beat, note in enumerate(MELODIES[chord_index]):
        if beat == 6:
            continue
        start = chord_start + beat
        add_pluck(note, start, 0.10)
        add_pluck(note, start + 0.32, 0.018)

# Fade both loop endpoints to silence so restarting the WAV does not click.
peak = max(abs(value) for value in SAMPLES)
gain = 0.72 / peak if peak else 1.0
with wave.open(str(OUTPUT), "wb") as audio:
    audio.setnchannels(1)
    audio.setsampwidth(2)
    audio.setframerate(RATE)
    for index, sample in enumerate(SAMPLES):
        fade = min(1.0, index / (RATE * 0.8), (LENGTH - 1 - index) / (RATE * 1.4))
        value = max(-1.0, min(1.0, sample * gain * max(0.0, fade)))
        audio.writeframesraw(struct.pack("<h", round(value * 32767)))
print(f"Wrote {OUTPUT} ({DURATION:g} seconds)")
