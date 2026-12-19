"""Create the prototype's original sound effects without external dependencies."""
import array
import math
import random
import struct
import sys
import wave
from pathlib import Path

RATE = 22050
OUTPUT = Path(__file__).resolve().parents[1] / "assets/audio/effects"
OUTPUT.mkdir(parents=True, exist_ok=True)


def write(name, duration, fn, looping=False):
    rng = random.Random(2026 + sum(map(ord, name)))
    count = int(RATE * duration)
    samples = array.array("f")
    state = {"noise": 0.0, "phase": 0.0}
    for index in range(count):
        t = index / RATE
        noise = rng.uniform(-1.0, 1.0)
        state["noise"] += 0.12 * (noise - state["noise"])
        value = fn(t, noise, state)
        if not looping:
            value *= min(1.0, t / 0.008, (duration - t) / 0.025)
        samples.append(value)
    peak = max((abs(x) for x in samples), default=0.0)
    gain = 0.65 / peak if peak else 1.0
    with wave.open(str(OUTPUT / (name + ".wav")), "wb") as audio:
        audio.setnchannels(1)
        audio.setsampwidth(2)
        audio.setframerate(RATE)
        for value in samples:
            audio.writeframesraw(struct.pack("<h", round(max(-1.0, min(1.0, value * gain)) * 32767)))


def door(t, noise, state):
    state["phase"] += math.tau * (100 + 45 * t + 8 * math.sin(t * 12)) / RATE
    creak = math.sin(state["phase"]) * math.exp(-((t - 0.32) / 0.24) ** 2)
    latch = math.exp(-t * 45) + 0.65 * math.exp(-max(0, t - 0.55) * 50) * (t >= 0.55)
    return 0.35 * creak + 0.7 * state["noise"] * latch + 0.15 * noise * latch


def car_door(t, noise, state):
    # Latch, short movement, and a muffled metallic close.
    hit = math.exp(-t * 35) + 1.3 * math.exp(-max(0, t - 0.34) * 22) * (t >= 0.34)
    ring = math.sin(math.tau * 260 * t) * math.exp(-max(0, t - 0.34) * 15) * (t >= 0.34)
    return hit * (0.65 * state["noise"] + 0.12 * noise + 0.3 * math.sin(math.tau * 105 * t)) + 0.15 * ring


def staircase(t, noise, state, ascending):
    result = 0.0
    for offset in [0.0, 0.20, 0.40]:
        d = t - offset
        if d >= 0:
            result += math.exp(-d * 18) * (0.5 * math.sin(math.tau * (115 if ascending else 85) * d) + 0.6 * state["noise"] + 0.1 * noise)
    state["phase"] += math.tau * ((135 + 55 * t) if ascending else (175 - 55 * t)) / RATE
    return result + 0.17 * math.sin(state["phase"]) * math.exp(-((t - 0.31) / 0.23) ** 2)


def stairs_up(t, noise, state):
    return staircase(t, noise, state, True)


def stairs_down(t, noise, state):
    return staircase(t, noise, state, False)


def zombie_step(t, noise, state):
    impact = math.exp(-t * 15) * (0.55 * math.sin(math.tau * 78 * t) + 0.5 * state["noise"])
    drag = math.exp(-((t - 0.17) / 0.1) ** 2) * (0.3 * state["noise"] + 0.05 * noise)
    return impact + drag


def footstep(t, noise, state):
    return 0.65 * math.sin(math.tau * 72 * t) * math.exp(-t * 24) + 0.45 * state["noise"] * math.exp(-t * 18) + 0.10 * noise * math.exp(-t * 30)


def pickup(t, noise, state):
    result = 0.0
    for start, freq in [(0.0, 440), (0.09, 660)]:
        d = t - start
        if d >= 0:
            result += (math.sin(math.tau * freq * d) + 0.22 * math.sin(math.tau * freq * 2 * d)) * math.exp(-d * 8) * (1 - math.exp(-d * 80))
    return result


def upgrade(t, noise, state):
    result = 0.0
    for start, freq in [(0.0, 330), (0.12, 440), (0.24, 550), (0.38, 660)]:
        d = t - start
        if d >= 0:
            result += math.sin(math.tau * freq * d) * math.exp(-d * 4) * (1 - math.exp(-d * 60))
    return result


def sit(t, noise, state):
    return 0.65 * state["noise"] * math.exp(-((t - 0.12) / 0.1) ** 2) + 0.15 * math.sin(math.tau * 95 * t) * math.exp(-t * 16)


def zombie(t, noise, state):
    # Irregular vocal pulses excite resonances in a rough, breathy throat.
    pitch = 78 + 7 * math.sin(t * 4.7) + 3 * math.sin(t * 19.0)
    state["phase"] += math.tau * pitch / RATE
    pulse = sum(math.sin(state["phase"] * n) / n for n in range(1, 15))
    excitation = pulse * (0.72 + 0.28 * math.sin(t * 31)) + 0.75 * noise
    voice = 0.0
    for i, (freq, decay, level) in enumerate(((340, 0.975, 0.7), (950, 0.94, 0.35), (1650, 0.90, 0.16))):
        # Two-pole resonator approximates the changing shape of a vocal tract.
        key = "formant_%d" % i
        previous, older = state.get(key, (0.0, 0.0))
        current = excitation * (1 - decay) + 2 * decay * math.cos(math.tau * freq / RATE) * previous - decay * decay * older
        state[key] = (current, previous)
        voice += current * level
    envelope = min(1.0, t / 0.18) * min(1.0, (1.35 - t) / 0.30)
    return envelope * (voice + 0.22 * state["noise"])


def swing(t, noise, state):
    envelope = math.exp(-((t - 0.12) / 0.07) ** 2)
    return envelope * (noise - state["noise"]) * 0.55


def impact(t, noise, state):
    return math.exp(-t * 20) * (0.75 * math.sin(math.tau * 82 * t) + 0.5 * state["noise"] + 0.18 * noise)


def engine_start(t, noise, state):
    # Key/solenoid click, starter cranking, then combustion catching.
    click = math.exp(-t * 65) * (noise * 0.8 + state["noise"])
    crank_time = max(0.0, t - 0.07)
    crank_gate = min(1.0, crank_time / 0.04) * max(0.0, min(1.0, (0.65 - t) / 0.12))
    state["crank_phase"] = state.get("crank_phase", 0.0) + math.tau * (7.5 + 3.5 * min(crank_time / 0.5, 1.0)) / RATE
    chug = (0.5 + 0.5 * math.sin(state["crank_phase"])) ** 2
    starter = math.sin(math.tau * (155 * t + 35 * t * t)) + 0.4 * math.sin(math.tau * 310 * t)
    crank = crank_gate * (0.34 * starter * (0.45 + 0.55 * chug) + chug * (0.9 * state["noise"] + 0.18 * noise))
    catch_time = max(0.0, t - 0.49)
    catch_gate = min(1.0, catch_time / 0.1) * max(0.0, min(1.0, (0.95 - t) / 0.25))
    state["phase"] += math.tau * (48 + 22 * min(catch_time / 0.3, 1.0)) / RATE
    motor = sum(math.sin(state["phase"] * n) / n for n in range(1, 6))
    # A rising, buzzy rev gives the ignition an unmistakable cartoon flourish.
    state["rev_phase"] = state.get("rev_phase", 0.0) + math.tau * (95 + 140 * min(catch_time / 0.35, 1.0)) / RATE
    rev = sum(math.sin(state["rev_phase"] * n) / n for n in range(1, 7))
    return click * 0.45 + crank + catch_gate * (0.55 * motor + 0.65 * rev + 0.3 * state["noise"])


def engine(t, noise, state):
    # Exaggerated puttering pulses and bright exhaust buzz. Integer-cycle
    # frequencies keep the two-second loop seamless.
    pulse = (0.5 + 0.5 * math.sin(math.tau * 12 * t)) ** 3
    exhaust = sum(math.sin(math.tau * 90 * n * t) / n for n in range(1, 8))
    body = math.sin(math.tau * 60 * t) + 0.5 * math.sin(math.tau * 120 * t)
    return (0.35 + 0.65 * pulse) * (0.8 * exhaust + 0.45 * body)


for name, duration, fn, looping in [
    ("door", 0.7, door, False), ("car_door", 0.6, car_door, False),
    ("stairs_up", 0.75, stairs_up, False), ("stairs_down", 0.75, stairs_down, False),
    ("zombie_step", 0.32, zombie_step, False), ("footstep", 0.2, footstep, False),
    ("pickup", 0.55, pickup, False), ("upgrade", 1.1, upgrade, False),
    ("sit", 0.35, sit, False), ("zombie", 1.35, zombie, False),
    ("swing", 0.3, swing, False), ("impact", 0.25, impact, False),
    ("engine_start", 0.95, engine_start, False), ("engine", 2.0, engine, True),
]:
    if len(sys.argv) > 1 and name not in sys.argv[1:]:
        continue
    write(name, duration, fn, looping)
    print("Wrote", OUTPUT / (name + ".wav"))
