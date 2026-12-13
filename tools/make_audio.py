#!/usr/bin/env python3
"""Render Pasture to Patty's original score, ambience and cues. Python 3, no dependencies.

SPDX-License-Identifier: MIT
Rendered audio: CC BY 4.0, Pasture to Patty contributors.
"""

from array import array
from functools import lru_cache
from math import cos, exp, pi, sin, sqrt, tanh, tau
from pathlib import Path
from random import Random
import sys
import wave


OUT = Path(__file__).resolve().parents[1] / "audio"
RATE = 22050
rng = Random(70419)


def silence(seconds):
    return array("f", [0]) * round(RATE * seconds)


def add(track, at, sound, gain=1.0):
    """Wrap decays and early reflections into the head of a loop."""
    pos = round(at * RATE) % len(track)
    for sample in sound:
        track[pos] += gain * sample
        pos += 1
        if pos == len(track):
            pos = 0


def render(name, channels, rms, ceiling):
    count = len(channels[0])
    power = sum(sum(x * x for x in ch) for ch in channels) / (count * len(channels))
    gain = rms / sqrt(power) / ceiling
    pcm = array("h", (round(32767 * ceiling * tanh(x * gain))
                      for frame in zip(*channels) for x in frame))
    if sys.byteorder != "little":
        pcm.byteswap()
    with wave.open(str(OUT / (name + ".wav")), "wb") as wav:
        wav.setparams((len(channels), 2, RATE, count, "NONE", "NONE"))
        wav.writeframes(pcm.tobytes())
    print(f"{name:12} {count / RATE:5.2f}s  {len(pcm) * 2:8} bytes", flush=True)


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def ring(frequency, duration, decay, partials, attack=0.002, drop=0.0):
    """Damped resonances with an optional short initial pitch bend."""
    buf = silence(duration)
    for ratio, weight, damping in partials:
        if ratio * frequency >= RATE * 0.46:
            continue
        step = tau * frequency * ratio / RATE
        amp = weight
        damp = exp(-damping / (decay * RATE))
        phase = 0.0
        bend = step * drop
        relax = exp(-1 / (0.018 * RATE))
        for i in range(len(buf)):
            buf[i] += amp * sin(phase)
            phase += step + bend
            bend *= relax
            amp *= damp
    for i in range(len(buf)):
        buf[i] *= min(1, i / (attack * RATE), (len(buf) - i - 1) / (0.04 * RATE))
    return buf


def noise(duration, low, high, attack=0.0, release=0.0):
    """Band-limited rustle; short envelopes also work as pick and drum transients."""
    buf = silence(duration)
    a, b = (1 - exp(-tau * f / RATE) for f in (low, high))
    slow = fast = 0
    fade_in, fade_out = max(1, attack * RATE), max(1, release * RATE)
    for i in range(len(buf)):
        x = rng.uniform(-1, 1)
        fast += b * (x - fast)
        slow += a * (x - slow)
        buf[i] = (fast - slow) * min(1, i / fade_in, (len(buf) - i - 1) / fade_out)
    return buf


@lru_cache(maxsize=None)
def pluck(voice, note):
    f = hz(note)
    if voice == "bass":
        return ring(f, 1.55, 0.38, [(1, 1, 1), (2, .60, 1.35), (3, .24, 2),
                                    (4, .12, 3)], .009, .035)
    if voice == "guitar":
        return ring(f, 1.85, .41, [(1, 1, 1), (2, .42, 1.45), (3.002, .24, 2),
                                   (4.004, .08, 3), (6.01, .07, 4)], .004, .012)
    # Slightly separated double course, brighter at the instant of the pick.
    harmonics = [(1, .72, 1), (2.001, .49, 1.2), (3.003, .34, 1.65),
                 (4.008, .14, 2.3), (5.014, .09, 3.5), (7.03, .06, 4)]
    result = ring(f, 1.65, .306, harmonics, .002, .009)
    add(result, .006, ring(f * 1.0033, 1.6, .275, harmonics, .003, .011), .76)
    add(result, 0, noise(.018, 1300, 5600, .001, .017), .13)
    return result


def pipe(note, duration):
    buf = noise(duration, 1700, 5000)
    phase = 0
    for i, breath in enumerate(buf):
        t = i / RATE
        phase += tau * hz(note) / RATE * (1 - .018 * exp(-40*t) + .003 * sin(31*t))
        env = min(1, t / .069, (duration - t) / .135)
        buf[i] = env * (sin(phase) + .16*sin(2*phase) + .09*sin(3*phase) + .059*breath)
    return buf


# "Στον ίσκιο της ελιάς" (Olive Shade). Each measure groups seven eighths
# as 3 + 2 + 2. Numbers in the melody are MIDI pitches paired with onsets.
CHORDS = {
    "Dm": (38, 50, 57, 62, 65), "C": (36, 52, 55, 60, 64),
    "Bb": (34, 50, 53, 58, 62), "A": (33, 52, 57, 61, 64),
    "Gm": (31, 50, 55, 58, 65), "F": (41, 53, 57, 60, 65),
}
SCORE = [
    ("Dm", [(0, 69), (2, 72), (3, 74), (5, 77)]),
    ("C",  [(0, 76), (3, 72), (5, 67), (6, 69)]),
    ("Bb", [(0, 70), (2, 69), (3, 67), (5, 65)]),
    ("A",  [(0, 64), (3, 69)]),
    ("Dm", [(0, 69), (2, 72), (3, 74), (4.7, 76), (5, 77)]),
    ("C",  [(0, 79), (2, 77), (3, 76), (5, 72)]),
    ("Gm", [(0, 70), (2, 72), (3, 74), (5, 67)]),
    ("A",  [(0, 69), (3, 73), (5, 76)]),
    ("Dm", [(0, 77), (3, 74), (5, 69)]),
    ("F",  [(0, 72), (2, 74), (3, 77)]),
    ("C",  [(0, 76), (3, 72), (5, 67)]),
    ("C",  []),
    ("Bb", [(0, 70), (3, 74), (5, 77)]),
    ("Gm", [(0, 79), (3, 77), (5, 74)]),
    ("A",  [(0, 76), (3, 73), (5, 69)]),
    ("A",  [(4, 64), (5, 67), (6, 69)]),
    ("Dm", [(0, 74), (2, 72), (3, 69), (5, 65)]),
    ("C",  [(0, 67), (2, 69), (3, 72), (5, 76)]),
    ("Bb", [(0, 77), (2, 76), (3, 74), (5, 70)]),
    ("A",  [(0, 69), (3, 64)]),
    ("Dm", [(0, 65), (2, 69), (3, 74), (5, 77)]),
    ("C",  [(0, 76), (2, 77), (3, 79), (5, 76)]),
    ("Gm", [(0, 74), (3, 70), (5, 67)]),
    ("A",  [(0, 69), (3, 73)]),
    ("Bb", [(0, 74), (3, 77), (5, 81)]),
    ("F",  [(0, 81), (2, 79), (3, 77), (5, 72)]),
    ("Gm", [(0, 70), (3, 74), (5, 79)]),
    ("Dm", [(0, 77), (3, 74)]),
    ("Bb", [(0, 70), (2, 72), (3, 74), (5, 77)]),
    ("A",  [(0, 76), (2, 74), (3, 73), (5, 69)]),
    ("Dm", [(0, 74), (3, 69), (5, 65)]),
    ("A",  [(0, 64), (5, 61), (6, 64)]),
]


def music():
    beat = .27
    stereo = [silence(len(SCORE) * 7 * beat) for _ in range(2)]

    def place(at, sound, gain, pan):
        gain *= rng.uniform(.92, 1.06)
        for side in range(2):
            add(stereo[side], at, sound, gain * sqrt(1 + (2*side - 1)*pan))

    drum = ring(104, .53, .108, [(1, 1, 1), (1.52, .35, 2)], .0025, .65)
    rim = ring(378, .13, .031, [(1, 1, 1), (1.56, .62, 1.3)], .001, .1)
    add(rim, 0, noise(.052, 900, 4300, .001, .051), 1.4)
    for bar, (symbol, notes) in enumerate(SCORE):
        start = 7 * bar * beat
        chord = CHORDS[symbol]
        place(start, pluck("bass", chord[0]), .43, 0)
        if bar % 4 in (1, 2):
            place(start + 5*beat, pluck("bass", chord[0] + 7), .22, 0)
        for step, string in enumerate([1, 2, 3, 4, 2, 3, 2] if bar % 2 == 0
                                      else [1, 3, 2, 4, 3, 2, 4]):
            if step == 6 and bar % 4 == 3:
                continue
            at = start + step*beat + rng.uniform(.002, .014)
            place(at, pluck("guitar", chord[string]), .255 if step in (0, 3, 5) else .17, -.37)
        if 4 <= bar < 30:
            place(start, drum, .31, -.08)
            place(start + 5*beat + .008, rim, .089, .3)
            for step in (2, 3, 5, 6):
                shake = noise(.107, 3100, 8200, .019, .085)
                place(start + step*beat - .009, shake, .091 if step == 3 else .062, .45)
        for j, (step, note) in enumerate(notes):
            at = start + step*beat + rng.uniform(.001, .014)
            if 8 <= bar < 15 or 24 <= bar < 28:
                until = notes[j+1][0] if j+1 < len(notes) else 6.8
                place(at, pipe(note, (until-step)*beat), .27, -.09)
            else:
                strength = .29 if step in (0, 3, 5) else .185
                place(at, pluck("double", note), strength, .19)
                if (bar, step) in ((3, 3), (7, 5), (19, 3), (23, 3), (30, 0)):
                    for n in range(1, 5):
                        place(at + n*.091, pluck("double", note), .125 - .012*n, .19)
    # Cross-fed, darkening room reflections, including tails from the last bar.
    dry = [channel[:] for channel in stereo]
    for side in range(2):
        echo = dry[1 - side]
        for distance, gain in ((.033, .13), (.069, .11), (.14, .075), (.269, .061), (.41, .031)):
            prev = echo[-1]
            for i, x in enumerate(echo):
                prev = echo[i] = .52 * prev + .48 * x
            add(stereo[side], distance + side*.008, echo, gain)
    render("olive_shade", stereo, .133, .57)


def air(length, low, high):
    # Equal-power noise overlap. The last sample flows into sample 0.
    bed = noise(length + 1, low, high)
    size = len(bed) - RATE
    for i in range(RATE):
        theta = pi * i / (2 * RATE)
        bed[i] = bed[i] * sin(theta) + bed[size+i] * cos(theta)
    return bed[:size]


def voice(duration, f0, bend, wobble, vowels, vibrato=5):
    """Voiced air through two moving formants, for babble, lowing and bleats."""
    result = silence(duration)
    phase = 0
    for i in range(len(result)):
        t = i / RATE
        u = t / duration
        pitch = f0 + bend * sin(pi*u) + wobble * sin(tau*vibrato*t)
        phase += tau * pitch / RATE
        # Two resonant harmonic pairs move continuously between vowels.
        x = .52 * sin(phase) + .36 * sin(phase*2)
        for (a, b), strength in zip(vowels, (.82, .35)):
            ratio = (a + (b-a)*u) / pitch
            index = int(ratio)
            frac = ratio - index
            x += strength * ((1-frac)*sin(phase*index) + frac*sin(phase*(index+1)))
        result[i] = x * sin(pi*u)**.8 * (.91 + .09*sin(tau*vibrato*t))
    return result


def kitchen():
    bed = air(21, 100, 600)
    add(bed, 0, air(21, 1700, 7100), .24)
    for _ in range(620):
        dur = rng.uniform(.005, .058)
        add(bed, rng.uniform(0, 21), noise(dur, 1400, 7800, .0008, dur), rng.uniform(.13, .82))
    for _ in range(42):
        at = rng.uniform(0, 21)
        pitch = rng.uniform(102, 205)
        for _ in range(rng.randint(3, 9)):
            dur = rng.uniform(.115, .32)
            vowels = [(rng.uniform(320, 650), rng.uniform(300, 730)), (1320, 1020)]
            sound = voice(dur, pitch*rng.uniform(.94, 1.1), rng.uniform(-9, 18), 2, vowels)
            add(bed, at, sound, rng.uniform(.055, .137))
            at += dur + rng.uniform(-.03, .079)
    for at in (2.8, 2.926, 9.65, 15.07, 15.13):
        add(bed, at, ring(rng.uniform(1030, 1390), .32, .067,
                           [(1, 1, 1), (2.67, .7, 2), (4.23, .3, 3)]), .34)
    render("taverna", [bed], .039, .22)


def chirp(f0, shift, bend, duration):
    buf = silence(duration)
    phase = 0
    for i in range(len(buf)):
        u = i / len(buf)
        phase += tau * (f0 + shift*u + bend*sin(pi*u)) / RATE
        buf[i] = sin(pi*u)**1.5 * (sin(phase) + .12*sin(2*phase))
    return buf


def countryside(animals):
    length = 23 if animals else 22
    bed = air(length, 94, 537)
    add(bed, 0, air(length, 530, 2950), .37)
    for i in range(len(bed)):
        beat = tau * i / len(bed)
        bed[i] *= .86 + .26*sin(beat*3) + .13*cos(beat*5)
    for at in ([1.23, 13.6, 21] if animals else [.96, 4.17, 7.8, 11.1, 16.2, 20.4]):
        f = rng.uniform(1940, 3130)
        level = rng.uniform(.14, .34) if not animals else .1
        for _ in range(rng.randint(2, 5)):
            add(bed, at, chirp(f, -rng.uniform(240, 870), rng.uniform(280, 1050),
                               rng.uniform(.082, .222)), level)
            at += rng.uniform(.194, .32)
    if animals:
        for at, f in ((3.6, 95), (17.8, 79)):
            moo = voice(1.84, f, 34, 1.2, [(394, 250), (947, 619)], 3.7)
            add(bed, at, moo, .64)
            add(bed, at + .107, moo, .1)
        add(bed, 10.4, voice(.84, 208, 42, 12, [(803, 587), (1390, 1510)], 11), .26)
        for at in (1.08, 1.27, 8.8, 13.62, 14.13, 20):
            add(bed, at, ring(rng.choice([528, 644]), .85, .17,
                               [(1, .7, 1), (1.45, .55, 1.15), (2.73, .28, 2)]), .18)
    render("herd" if animals else "grove", [bed], .039 if animals else .029, .225)


def office():
    bed = air(21, 73, 380)
    add(bed, 0, air(21, 500, 2230), .215)
    for at in (1.37, 6.1, 9.14, 15.5, 18.22):
        for _ in range(rng.randint(6, 16)):
            tap = ring(rng.uniform(380, 670), .09, .014, [(1, .6, 1), (2.44, .4, 1.1)])
            add(tap, 0, noise(.04, 900, 4500, .001, .038), 1.2)
            add(bed, at, tap, rng.uniform(.26, .65))
            at += rng.uniform(.06, .19)
    for at in (4, 12.25):
        add(bed, at, noise(.45, 950, 4150, .16, .29), .61)
        add(bed, at+.29, noise(.19, 510, 3330, .035, .15), .57)
    render("office", [bed], .025, .19)


def cues():
    wood = [(1, 1, 1), (1.52, .61, 1.4), (2.37, .27, 1.7)]
    glass = [(1, 1, 1), (2.001, .32, 1.9), (3.06, .13, 2), (4.17, .09, 3)]
    for name, length, hits in (
        ("click", .108, [(0, 840, .014, wood, .63), (.024, 1140, .011, wood, .27)]),
        ("cash", .67, [(0, 880, .074, glass, .72), (.092, 1174.66, .123, glass, 1)]),
        ("build", .54, [(0, 186, .064, wood, 1), (.131, 294, .055, wood, .78),
                         (.19, 440, .079, wood, .47)]),
        ("error", .41, [(0, 246.94, .062, wood, .85), (.123, 185, .072, wood, 1)]),
        ("goal", 1.58, [(i*.123, hz(n), .245, glass, .75 + .07*i)
                        for i, n in enumerate((62, 65, 69, 74, 81))]),
        ("alert", .79, [(0, 587.33, .106, glass, .93), (.204, 659.26, .14, glass, .81)]),
    ):
        buf = silence(length)
        for at, f, decay, tone, gain in hits:
            add(buf, at, ring(f, length-at, decay, tone, .002 if tone is wood else .007,
                               .21 if tone is wood else .001), gain)
        if name in ("build", "click"):
            add(buf, 0, noise(.033, 1100, 6250, .001, .032), .4)
        render(name, [buf], .119 if name != "click" else .087, .46)


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    music()
    kitchen()
    countryside(False)
    countryside(True)
    office()
    cues()
