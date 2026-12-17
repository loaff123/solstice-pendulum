"""Render the Solstice Pendulum score and sound effects from oscillators and noise.

Run with Python 3.11, NumPy and SciPy. The default command regenerates and audits
all WAVs. Pass --verify-only to read and measure existing assets without writing.
"""
import argparse
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.io import wavfile

OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
SR, BPM, BARS = 44100, 108, 16
BEAT = SR * 60 // BPM
BAR = 4 * BEAT
LOOP = BAR * BARS
TAU = 2 * np.pi
RNG = np.random.default_rng(0x501571CE)
LAYERS = ("ambient", "combat", "boss")
CHIMES = (293.66, 349.23, 392.0, 440.0, 523.25, 587.33, 698.46, 880.0)
EFFECTS = (
    "launch recall_zip perfect_catch backstab_crit bell_sanctuary dash shield_clang "
    "chrono_enter chrono_exit enemy_hit enemy_shatter player_hurt boss_phase "
    "ui_hover ui_click relic_pick victory defeat"
).split()


def samples(duration):
    return round(duration * SR)


def time(duration):
    return np.arange(samples(duration)) / SR


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def rise(x):
    """Raised cosine transition over [0,1]."""
    return 0.5 - 0.5 * np.cos(np.pi * np.clip(x, 0.0, 1.0))


def gate(t, attack, release):
    return rise(t / attack) * rise((t[-1] - t) / release)


def band(x, low, high):
    sos = signal.butter(2, (low, high), fs=SR, btype="bandpass", output="sos")
    return signal.sosfilt(sos, x, axis=0)


def noise(t, low, high):
    x = band(RNG.standard_normal(len(t)), low, high)
    return x / np.std(x)


def delay(x, period, feedback, diffuse=False):
    """One feedback comb (or allpass) in parallel lanes spaced one delay apart."""
    lanes = np.pad(x, (0, -len(x) % period)).reshape(-1, period)
    numerator = [-feedback if diffuse else 0, 1]
    return signal.lfilter(numerator, [1, -feedback], lanes, axis=0).ravel()[:len(x)]


def chapel(dry, rt60):
    """Schroeder room with staggered stereo reflections and darkened tail."""
    early = band(dry.mean(axis=1), 180, 4700)
    wet = np.empty_like(dry)
    for c in range(2):
        field = np.zeros_like(early)
        for i, d in enumerate((1373, 1559, 1747, 1999, 2203, 2503)):
            d += (31 + 4 * i) * c
            g = 10 ** (-3 * d / (rt60 * SR))
            field += np.sqrt(1 - g * g) * delay(early, d, g)
        for d in (547, 353, 211):
            field = delay(field, d + c * 12, 0.63, diffuse=True)
        wet[:, c] = field / np.sqrt(6)
    return band(wet, 135, 5300)


def splice(x, n, overlap):
    """Join a held voice or room tail to the next repetition at full level."""
    w = rise(np.linspace(0.0, 1.0, overlap))
    if x.ndim == 2:
        w = w[:, None]
    x[:overlap] = w * x[:overlap] + (1 - w) * x[n:n + overlap]
    return x[:n]


class Track:
    def __init__(self, duration=None):
        self.loop = duration is None
        self.data = np.zeros((LOOP if self.loop else samples(duration), 2))

    def put(self, at, voice, gain=1.0, pan=0.0):
        """Place a mono note with constant-power panning. Fold releases over bar 1."""
        left = np.cos((pan + 1) * np.pi / 4)
        right = np.sin((pan + 1) * np.pi / 4)
        p = samples(at)
        if self.loop:
            p %= LOOP
        size = min(len(voice), len(self.data) - p)
        for index, volume in enumerate((left * gain, right * gain)):
            self.data[p:p + size, index] += volume * voice[:size]
            if self.loop and size < len(voice):
                self.data[:len(voice) - size, index] += volume * voice[size:]

    def save(self, name, wet=0.24, rt60=1.45, rms=0.14, ceiling=0.84):
        dry = self.data
        if self.loop:
            # Carry over the room and filter state from the previous bar(s).
            pre = 2 * BAR
            dry = np.concatenate((dry[-pre:], dry, dry[:BEAT]))
        mix = band(dry + wet * chapel(dry, rt60), 24, 15500)
        if self.loop:
            mix = splice(mix[pre:], LOOP, BEAT)
            # Cut at the same low-slope pickup in all three parts, 18 ms before beat 1.
            mix = np.roll(mix, 800, axis=0)
        else:
            end = min(len(mix) // 4, samples(0.075))
            mix[-end:] *= rise(np.linspace(1, 0, end))[:, None]
        # Preserve transients and leave room for simultaneous notes. The limiter
        # is a smooth saturator, followed by a single gain for both channels.
        drive = min(0.68 / np.max(np.abs(mix)), rms / np.sqrt(np.mean(mix ** 2)))
        mix = np.tanh(mix * drive * 1.6) / 1.6
        mix *= min(ceiling / np.max(np.abs(mix)), rms / np.sqrt(np.mean(mix ** 2)))
        # Triangular dither only on the final conversion to signed PCM.
        dither = RNG.random(mix.shape) - RNG.random(mix.shape)
        pcm = np.rint(32767 * mix + dither).astype("<i2")
        wavfile.write(OUT / f"{name}.wav", SR, pcm)


# Instruments ---------------------------------------------------------------


def bell(f, duration, decay, index=1.05):
    """Tubular FM attack over a slowly beating vibraphone fundamental."""
    t = time(duration)
    p = TAU * f * t
    bite = index * np.exp(-t / 0.074) * np.sin(2.71 * p)
    ring = (0.78 * np.sin(p + bite) + 0.22 * np.sin(p * 1.0019 - 0.15 * bite))
    ring *= 1 + 0.045 * np.sin(5.3 * TAU * t)
    upper = 0.38 * np.sin(2.001 * p + 0.38 * bite) + 0.15 * np.sin(3.993 * p)
    mallet = 0.24 * np.sin(2.754 * p) + 0.15 * np.sin(5.386 * p)
    x = (ring * np.exp(-t / decay) + upper * np.exp(-2.5 * t / decay)
         + mallet * np.exp(-8 * t / decay))
    return x * gate(t, 0.002, 0.11)


def metal(f, duration, decay, ratios):
    t = time(duration)
    x = np.zeros_like(t)
    for ratio, weight, tail in ratios:
        p = TAU * f * ratio * t
        x += weight * np.exp(-t / (tail * decay)) * (
            np.sin(p) + 0.23 * np.sin(p * 1.0041))
    return x * gate(t, 0.001, 0.07)


BRONZE = ((0.5, 0.33, 1.10), (1, 1, 1), (1.193, 0.33, 0.64), (1.502, 0.16, 0.81),
          (2.012, 0.48, 0.84), (2.67, 0.24, 0.5), (3.06, 0.17, 0.36),
          (4.21, 0.29, 0.22), (5.31, 0.23, 0.16), (6.62, 0.09, 0.09))
GLASS = ((1, 1, 1), (1.46, 0.42, 0.66), (2.38, 0.29, 0.35), (3.78, 0.23, 0.18))


def stop(f, duration, organ=False):
    t = time(duration)
    x = np.zeros_like(t)
    # Two ranks of pipes or bowed strings, each with its own slow pitch drift.
    partials = (1, 0.69, 0.36, 0.23, 0.075, 0.09, 0.03, 0.05) if organ else (
        1, 0.41, 0.26, 0.15, 0.07, 0.08, 0.025, 0.02)
    for offset in (-0.0017, 0.0017):
        phase = RNG.uniform(0, TAU)
        p = TAU * f * (1 + offset) * t + phase
        p += (0.025 if organ else 0.11) * np.sin(TAU * 0.71 * t + phase)
        for harmonic, amplitude in enumerate(partials, 1):
            x += amplitude * np.sin(harmonic * p + phase / harmonic)
    env = gate(t, 0.062 if organ else 0.53, 0.48 if organ else 0.84)
    return x * env * (0.46 + 0.045 * np.sin(TAU * t * 0.78))


def drum(f, duration, weight=1):
    t = time(duration)
    p = TAU * f * (t + 0.018 * (1 - np.exp(-t / 0.019)))
    head = np.sin(p) + 0.39 * np.sin(p * 1.5) + 0.27 * np.sin(p * 2.016)
    skin = 0.31 * np.sin(p * 2.49) + 0.19 * noise(t, 140, 2400)
    return gate(t, 0.0018, 0.08) * (head * np.exp(-t * 5 / duration)
                                    + weight * skin * np.exp(-t / 0.027))


def tick(f, duration=0.089):
    t = time(duration)
    ring = np.sin(TAU * f * t) + 0.44 * np.sin(TAU * f * 2.24 * t)
    pick = noise(t, f * 0.76, f * 3.2)
    return gate(t, 0.0005, 0.012) * (ring * np.exp(-t / 0.013) + pick * np.exp(-t / 0.004))


def whoosh(duration, low, high, peak):
    t = time(duration)
    return noise(t, low, high) * gate(t, peak * duration, (1 - peak) * duration)


def sweep(f0, f1, duration, peak=0.2):
    t = time(duration)
    f = f0 * (f1 / f0) ** (t / duration)
    p = np.cumsum(f) * TAU / SR
    return gate(t, peak * duration, (1 - peak) * duration) * (
        np.sin(p) + 0.34 * np.sin(2 * p) + 0.17 * np.sin(3 * p))


# The dial turns once per 16 bars. D Dorian, two related eight-bar phrases.
# MIDI bass, three inner voices, melody. B naturals open up bars 3, 6 and 11.
SCORE = (
    (38, 57, 62, 65, 76), (38, 55, 60, 64, 79),
    (35, 55, 59, 64, 74), (33, 55, 60, 64, 69),
    (41, 57, 60, 62, 77), (43, 55, 59, 64, 74),
    (36, 55, 60, 64, 69), (33, 55, 62, 64, 69),
    (38, 57, 62, 65, 81), (36, 55, 60, 64, 79),
    (31, 55, 59, 62, 76), (33, 55, 60, 64, 72),
    (41, 57, 60, 64, 77), (40, 55, 59, 62, 76),
    (43, 55, 59, 64, 74), (33, 57, 62, 64, 67),
)
Q = BEAT / SR


def ambient():
    track = Track()
    # Quiet fifths above a sustained D1. Crossfade the drone over one beat.
    t = np.arange(LOOP + BEAT) / SR
    drone = np.sin(TAU * hz(26) * t) + 0.45 * np.sin(TAU * hz(45) * t)
    track.put(0, splice(drone, LOOP, BEAT), 0.35)
    for i, chord in enumerate(SCORE):
        at = 4 * i * Q
        for j, note in enumerate(chord):
            pan = (0, -0.46, 0.40, -0.16, 0.21)[j]
            gain = (0.81, 0.39, 0.45, 0.34, 0.16)[j]
            track.put(at - 0.22 + 0.025 * j, stop(hz(note), 4 * Q + 0.89), gain, pan)
        if i % 4 != 3:
            track.put(at + Q * (0.50 if i % 2 else 2.50),
                      bell(hz(chord[-1]), 3.3, 0.86, 0.34), 0.20, (-1) ** i * 0.44)
        # Tick and tock carry across the gaps in the other two stems.
        for b in range(4):
            track.put(at + b * Q + 0.009, tick((1302, 846)[b % 2]), 0.118, (-1) ** b * 0.39)
            track.put(at + b * Q + 0.028, tick(971), 0.038, (-1) ** b * 0.26)
    track.save("bgm_layer_ambient", wet=0.48, rt60=2.9, rms=0.146)


def combat():
    track = Track()
    for i, (bass, lo, mid, hi, top) in enumerate(SCORE):
        at = 4 * i * Q
        # A 3+3+2 grouping with rests, inversions, and a high answer in phrase 2.
        line = ((bass + 12, mid, hi, lo, None, mid, top, hi),
                (bass + 12, None, lo, mid, top, hi, lo, None),
                (lo, hi, top, mid, lo, None, hi, mid),
                (bass + 12, lo, hi, mid, None, hi, top, None))[i % 4]
        for step, key in enumerate(line):
            if key is None:
                continue
            t = at + step * Q / 2 + (0.009 if step % 2 else 0)
            accent = step in (0, 3, 6)
            gain = (0.53 if accent else 0.31) * RNG.uniform(0.88, 1.09)
            track.put(t, bell(hz(key), 1.35, 0.265, 0.62), gain, (-1) ** step * 0.29)
            if i >= 8 and step in (3, 6):
                track.put(t + 0.75 * Q, bell(hz(key + 12), 1, 0.18, 0.3),
                          0.105, (-1) ** (step + 1) * 0.58)
        track.put(at, drum(hz(38), 0.74), 1.0)
        track.put(at + 1.5 * Q, drum(hz(45), 0.42), 0.54, -0.16)
        track.put(at + 2.5 * Q, drum(hz(38), 0.64), 0.73)
        if i % 2:
            track.put(at + 3.5 * Q, drum(hz(50), 0.34), 0.52, 0.26)
        for beat in (1, 3):
            track.put(at + Q * beat, drum(174, 0.29, 1.65), 0.41, 0.14)
            track.put(at + Q * beat, whoosh(0.115, 1100, 5100, 0.056), 0.068, -0.14)
        for step in (1, 3, 4, 5, 7):
            track.put(at + step * Q / 2, tick(RNG.uniform(2230, 2500)), 0.10, 0.46)
    track.save("bgm_layer_combat", wet=0.27, rt60=1.25, rms=0.14)


def boss():
    track = Track()
    for i, chord in enumerate(SCORE):
        at = i * 4 * Q
        for j, note in enumerate(chord):
            track.put(at + 0.005 * j, stop(hz(note), 4 * Q + 0.23, organ=True),
                      (0.61, 0.36, 0.29, 0.28, 0.21)[j], (-1) ** j * 0.115 * j)
        # Antiphonal brass and chiming octave pickups above the pedal stops.
        for start, key in ((0, chord[2]), (2.5, chord[3])):
            p = at + start * Q
            track.put(p, stop(hz(key), 1.15, organ=True), 0.38, -0.36)
            track.put(p + 0.021, stop(hz(key + 7), 0.96, organ=True), 0.085, 0.38)
        if i % 2 == 0:
            track.put(at + Q * 0.5, bell(hz(chord[-1]), 2.7, 0.74), 0.35, 0.36)
        track.put(at, drum(hz(38), 1.45, 0.8), 1.2)
        track.put(at + 2 * Q, drum(hz(33), 0.93), 0.82)
        if i % 4 == 3:
            for j in range(6):
                track.put(at + (2.5 + j / 4) * Q, drum(hz(45), 0.61), 0.17 + 0.10 * j,
                          (-1) ** j * 0.25)
            track.put(at + 2 * Q, whoosh(2.5 * Q, 1450, 8400, 0.79), 0.072, 0.29)
    track.save("bgm_layer_boss", wet=0.37, rt60=2.33, rms=0.155)


# One-shots ---------------------------------------------------------------


def fragments(track, count, start=0, spread=0.23, octave=0):
    """Impact followed by a widening, decelerating shower of tuned glass."""
    for k in range(count):
        u = (k + RNG.uniform(0, 0.55)) / count
        f = RNG.choice(CHIMES) * (2 ** octave) * RNG.uniform(0.985, 1.015)
        sound = metal(f, 0.65, RNG.uniform(0.046, 0.155), GLASS)
        track.put(start + u ** 1.5 * spread, sound, (1 - u * 0.63) * 0.31,
                  RNG.uniform(-0.8, 0.8))


def one_shots():
    for i, f in enumerate(CHIMES):
        m = Track(1.65)
        m.put(0, bell(f, 1.41, 0.325 - 0.01 * i), 0.95)
        m.put(0, tick(f * 2.17), 0.10)
        m.save(f"sfx_chime_{i}", wet=0.33, rt60=1.31, rms=0.164)

    m = Track(0.54)
    m.put(0, tick(1730), 0.61)
    m.put(0.007, metal(441, 0.29, 0.041, BRONZE), 0.40)
    m.put(0.001, sweep(415, 74, 0.193, 0.064), 0.88)
    m.put(0.004, whoosh(0.18, 410, 5100, 0.13), 0.29, -0.21)
    m.put(0.015, whoosh(0.27, 170, 1350, 0.15), 0.32, 0.23)
    m.save("sfx_launch", wet=0.15, rt60=0.55)

    m = Track(0.62)
    m.put(0, sweep(96, 770, 0.205, 0.58), 0.73)
    m.put(0.024, sweep(192, 1420, 0.19, 0.61), 0.28, -0.31)
    m.put(0, whoosh(0.205, 130, 1430, 0.24), 0.35, -0.17)
    m.put(0.039, whoosh(0.19, 1250, 8200, 0.63), 0.27, 0.26)
    m.put(0.164, tick(845), 0.58)
    m.save("sfx_recall_zip", wet=0.25, rt60=0.61)

    m = Track(2.85)
    m.put(0, drum(hz(38), 0.79), 1.1)
    m.put(0, whoosh(0.34, 1200, 8000, 0.15), 0.27)
    for j, note in enumerate((50, 57, 65, 72, 76, 81, 86)):
        m.put(j * 0.022, bell(hz(note), 2.52, 0.61, 1.12), 0.76 - j * 0.063,
              (-1) ** j * 0.10 * j)
    m.save("sfx_perfect_catch", wet=0.47, rt60=2.31, rms=0.16)

    m = Track(1.05)
    m.put(0, drum(57, 0.72, 1.45), 1.36)
    m.put(0.007, whoosh(0.12, 500, 9800, 0.048), 0.33)
    fragments(m, 16, 0.007, 0.25, 2)
    m.save("sfx_backstab_crit", wet=0.31, rt60=0.92)

    m = Track(3.62)
    m.put(0, metal(hz(50), 3.41, 0.96, BRONZE), 0.87)
    m.put(0.003, drum(97, 0.26), 0.48)
    m.put(0.017, metal(hz(57), 2.35, 0.53, BRONZE), 0.14, 0.22)
    m.save("sfx_bell_sanctuary", wet=0.54, rt60=2.73)

    m = Track(0.48)
    m.put(0, whoosh(0.19, 150, 1250, 0.22), 0.57, -0.36)
    m.put(0.009, whoosh(0.18, 1300, 7250, 0.36), 0.24, 0.42)
    m.put(0.044, whoosh(0.21, 94, 610, 0.27), 0.29, 0.32)
    m.put(0, sweep(212, 49, 0.24, 0.14), 0.68)
    m.save("sfx_dash", wet=0.13, rt60=0.56)

    m = Track(1.2)
    m.put(0, drum(133, 0.27), 1.02)
    m.put(0, metal(663, 1.07, 0.27, BRONZE), 0.69, -0.09)
    m.put(0.003, metal(873, 0.8, 0.14, GLASS), 0.46, 0.14)
    m.put(0.003, whoosh(0.06, 1350, 10300, 0.04), 0.31)
    m.save("sfx_shield_clang", wet=0.24, rt60=1.1)

    m = Track(0.97)
    m.put(0, tick(490), 0.61)
    m.put(0, drum(98, 0.41), 0.75)
    m.put(0.021, sweep(366, 65, 0.56, 0.17), 0.52)
    m.put(0.028, sweep(549, 96, 0.54, 0.24), 0.24, 0.46)
    for i in range(8):
        m.put(i * 0.041, whoosh(0.18, 95, 5450 * 0.66 ** i, 0.37),
              0.12, -0.42 + 0.12 * i)
    m.save("sfx_chrono_enter", wet=0.35, rt60=1.18)

    m = Track(0.53)
    m.put(0, sweep(165, 658, 0.141, 0.46), 0.48)
    m.put(0, whoosh(0.135, 785, 6340, 0.62), 0.15, 0.21)
    m.put(0.086, tick(1360), 0.56)
    m.put(0.091, bell(hz(74), 0.35, 0.066, 0.21), 0.23)
    m.save("sfx_chrono_exit", wet=0.17, rt60=0.6)

    m = Track(0.31)
    m.put(0, drum(133, 0.236, 1.5), 1.16)
    m.put(0, whoosh(0.081, 640, 3900, 0.045), 0.22)
    m.put(0.005, metal(623, 0.235, 0.042, GLASS), 0.54)
    m.save("sfx_enemy_hit", wet=0.12, rt60=0.37)

    m = Track(1.23)
    m.put(0, drum(201, 0.24), 0.57)
    m.put(0, whoosh(0.132, 2160, 8400, 0.09), 0.23)
    fragments(m, 22, 0.002, 0.42, 1)
    m.save("sfx_enemy_shatter", wet=0.34, rt60=1.07)

    m = Track(0.91)
    m.put(0, drum(67, 0.74), 1.0)
    m.put(0, metal(392, 0.46, 0.10, GLASS), 0.59)
    m.put(0.022, whoosh(0.108, 1020, 5100, 0.036), 0.31)
    m.put(0.091, sweep(176, 59, 0.47, 0.06), 0.68)
    m.put(0.124, tick(448), 0.39, -0.23)
    m.save("sfx_player_hurt", wet=0.21, rt60=0.82)

    m = Track(4.5)
    m.put(0, drum(51, 1.3), 1.42)
    m.put(0, metal(hz(38), 4.23, 1.03, BRONZE), 0.98)
    m.put(0.126, metal(hz(45), 3.7, 0.87, BRONZE), 0.37)
    m.put(0.058, whoosh(2.08, 83, 1190, 0.19), 0.32)
    fragments(m, 41, 0.019, 1.02, 1)
    m.save("sfx_boss_phase", wet=0.47, rt60=3.4)

    m = Track(0.165)
    m.put(0, tick(1278), 0.47)
    m.put(0.018, tick(1915), 0.13)
    m.save("sfx_ui_hover", wet=0.089, rt60=0.17, rms=0.085, ceiling=0.58)

    m = Track(0.261)
    m.put(0, tick(760), 0.68)
    m.put(0.024, tick(1120), 0.51)
    m.put(0.025, metal(403, 0.18, 0.042, BRONZE), 0.38)
    m.save("sfx_ui_click", wet=0.16, rt60=0.25, rms=0.115, ceiling=0.67)

    m = Track(1.87)
    for i, n in enumerate((62, 69, 76)):
        m.put(i * 0.123, bell(hz(n), 1.44, 0.33, 0.72), 0.77, -0.27 + 0.27 * i)
    m.save("sfx_relic_pick", wet=0.37, rt60=1.53)

    m = Track(5.43)
    for i, chord in enumerate(((43, 59, 62, 67), (33, 57, 64, 69), (38, 57, 66, 74))):
        at = i * Q
        m.put(at, drum(hz(chord[0]), 0.96), 0.79)
        for j, n in enumerate(chord):
            m.put(at, stop(hz(n), 0.92 if i < 2 else 3.26, True), 0.51, (-1) ** j * 0.17)
            m.put(at + j * 0.098, bell(hz(n + 12), 2.9, 0.55), 0.57, 0.16 * j - 0.21)
    m.save("sfx_victory", wet=0.53, rt60=2.71)

    m = Track(4.51)
    for i, n in enumerate((69, 65, 62, 57, 50)):
        at = 0.236 * i ** 1.47
        m.put(at, tick(921 - 126 * i), 0.28, (-1) ** i * 0.26)
        m.put(at + 0.02, metal(hz(n), 2.03, 0.43, BRONZE), 0.67)
    m.put(1.71, sweep(143, 49, 2.47, 0.28), 0.28)
    m.save("sfx_defeat", wet=0.43, rt60=2.32)


def verify():
    """Measure the actual PCM files, including pitch and the cyclic first difference."""
    manifest = [f"bgm_layer_{name}" for name in LAYERS]
    manifest += [f"sfx_chime_{i}" for i in range(8)]
    manifest += [f"sfx_{name}" for name in EFFECTS]
    peaks, levels = [], []
    for name in manifest:
        rate, pcm = wavfile.read(OUT / f"{name}.wav")
        if rate != SR or pcm.dtype != np.int16 or pcm.shape[1:] != (2,):
            raise ValueError(f"{name} must be stereo 44.1 kHz PCM16")
        y = pcm / 32768.0
        peak = abs(y).max()
        level = 20 * np.log10(max(1e-9, np.mean(y ** 2) ** 0.5))
        if len(y) < 0.08 * SR or level <= -42 or peak > 0.96:
            raise ValueError(f"{name} fails duration, RMS or peak limits")
        peaks.append(peak)
        levels.append(level)
        extra = ""
        if name.startswith("bgm_"):
            jump = abs(y[0] - y[-1]).max()
            if len(y) != LOOP or jump > np.quantile(abs(np.diff(y, axis=0)), 0.995):
                raise ValueError(f"{name} fails beat count or has an outlier seam")
            extra = f"  seam step {jump:.6f}"
        elif name.startswith("sfx_chime_"):
            # Confirm the strongest sustained partial of each exported note.
            spectrum = abs(np.fft.rfft(y.mean(axis=1), n=8 * SR))
            measured = spectrum.argmax() / 8
            if abs(measured - CHIMES[int(name[-1])]) > 1.2:
                raise ValueError(f"{name} pitch off target at {measured:.2f} Hz")
            extra = f"  fundamental {measured:.2f} Hz"
        print(f"{name:23} {len(y):7} frames  {level:6.2f} dBFS  peak {peak:.5f}{extra}")
    print(f"PASS  {len(manifest)} stereo PCM16 WAVs at {SR} Hz, "
          f"min RMS {min(levels):.2f} dBFS, max peak {max(peaks):.5f}.")
    print(f"PASS  {len(LAYERS)} stems, {BARS} bars at {BPM} BPM, {LOOP} frames each.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify-only", action="store_true")
    if not parser.parse_args().verify_only:
        OUT.mkdir(parents=True, exist_ok=True)
        ambient()
        combat()
        boss()
        one_shots()
    verify()
