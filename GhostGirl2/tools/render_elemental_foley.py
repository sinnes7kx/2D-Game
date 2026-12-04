"""Render original positional contacts. Run from the GhostGirl2 directory."""
from array import array
from math import exp, sin, tau
from pathlib import Path
from random import Random
import wave

RATE = 24000
OUTPUT = Path("assets/audio/elemental")
LENGTHS = {"fire": 0.29, "cold": 0.35, "light": 0.28, "shock": 0.25, "earth_step": 0.16, "water_step": 0.24, "heavy_step": 0.35, "overhead_step": 0.39, "hook_seat": 0.32}


def render(kind, duration):
    rng = Random(kind)
    samples = array("h")
    low = grain = 0.0
    for frame in range(round(RATE * duration)):
        t = frame / RATE
        noise = rng.uniform(-1.0, 1.0)
        low += (noise - low) * 0.035
        grain += (noise - grain) * 0.22
        grit = grain - low
        if kind == "fire":
            value = (0.44 * grit + 0.17 * noise * (rng.random() > 0.91)) * exp(-15 * t)
            value += 0.21 * sin(tau * (91 - 100 * t) * t) * exp(-16 * t)
        elif kind == "cold":
            value = sum(0.13 * sin(tau * f * t) * exp(-x * t) for f, x in [(1267, 17), (1901, 21), (2789, 29)])
            value += 0.32 * noise * exp(-100 * t)
        elif kind == "light":
            value = (0.23 * sin(tau * 719 * t) + 0.11 * sin(tau * 1429 * t)) * exp(-16 * t)
            value += 0.11 * grit * exp(-27 * t)
        elif kind == "shock":
            value = (0.35 * noise + 0.26 * grit) * (0.28 + 0.72 * sin(tau * 47 * t) ** 2) * exp(-27 * t)
            value += 0.21 * sin(tau * (133 - 230 * t) * t) * exp(-18 * t)
        elif kind == "earth_step":
            value = 0.54 * grit * exp(-41 * t) + 0.23 * sin(tau * 75 * t) * exp(-32 * t)
        elif kind in ("heavy_step", "overhead_step"):
            overhead = kind == "overhead_step"
            value = (0.36 if overhead else 0.44) * sin(tau * (66 - 45 * t) * t) * exp(-13 * t)
            value += low * (0.60 if overhead else 0.42) * exp(-19 * t)
            if not overhead:
                value += 0.63 * grit * exp(-52 * t)
            if t > 0.045:
                value += low * 0.18 * exp(-(t - 0.045) * 29)
        elif kind == "hook_seat":
            value = 0.41 * grit * exp(-66 * t) + 0.31 * sin(tau * 115 * t) * exp(-29 * t)
            if t > 0.036:
                delay = t - 0.036
                value += 0.19 * sin(tau * 669 * delay) * exp(-31 * delay) * min(1.0, delay * 820)
                value += 0.11 * sin(tau * 1241 * delay) * exp(-44 * delay)
        else:
            value = (0.66 * grit + 0.16 * sin(tau * (310 - 430 * t) * t)) * exp(-21 * t)
        envelope = min(t * 950, 1.0, (duration - t) * 125)
        samples.append(round(max(-1, min(1, value * envelope)) * 32767))
    return samples


OUTPUT.mkdir(parents=True, exist_ok=True)
for name, length in LENGTHS.items():
    with wave.open(str(OUTPUT / (name + ".wav")), "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        stream.writeframes(render(name, length).tobytes())
