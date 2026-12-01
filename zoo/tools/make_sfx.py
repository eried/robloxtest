# Sound effects and animal voices for the zoo game, in one sprite
# python3 zoo/tools/make_sfx.py  ->  zoo/sounds/ZooSfx.mp3 and the clip table in zoo/tools/build/sfx.json
import json
import os
import subprocess
import wave

import numpy as np

from midikit import Song, n

SR = 44100
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
TMP = os.path.join(ROOT, "tools", "build")
os.makedirs(TMP, exist_ok=True)
rng = np.random.default_rng(11)


def t_(sec):
    return np.arange(int(sec * SR)) / SR


def env(x, a=0.005, r=0.05, curve=2.0):
    e = np.ones(len(x))
    na, nr = max(1, int(a * SR)), max(1, int(r * SR))
    e[:na] = np.linspace(0, 1, na)
    e[-nr:] *= np.linspace(1, 0, nr) ** curve
    return x * e


def decay(x, k):
    return x * np.exp(-np.arange(len(x)) / SR * k)


def glide(f0, f1, sec, shape=1.0):
    k = np.linspace(0, 1, int(sec * SR)) ** shape
    return f0 * (f1 / f0) ** k


def osc(freq, kind="sine"):
    ph = 2 * np.pi * np.cumsum(freq) / SR
    if kind == "sine":
        return np.sin(ph)
    if kind == "tri":
        return 2 / np.pi * np.arcsin(np.sin(ph))
    if kind == "saw":
        return 2 * ((ph / (2 * np.pi)) % 1) - 1
    if kind == "pulse":
        return np.sign(np.sin(ph)) * 0.7
    raise ValueError(kind)


def biquad_bp(x, f, q):
    """Band pass resonator, one sample at a time so the center can move"""
    f = np.broadcast_to(np.asarray(f, float), x.shape)
    y = np.zeros_like(x)
    x1 = x2 = y1 = y2 = 0.0
    for i in range(len(x)):
        w = 2 * np.pi * f[i] / SR
        alpha = np.sin(w) / (2 * q)
        b0, a0, a1, a2 = alpha, 1 + alpha, -2 * np.cos(w), 1 - alpha
        out = (b0 * x[i] - b0 * x2 - a1 * y1 - a2 * y2) / a0
        x2, x1 = x1, x[i]
        y2, y1 = y1, out
        y[i] = out
    return y


VOWEL = {"a": (800, 1200, 2500), "e": (400, 2000, 2600), "i": (300, 2300, 3000), "o": (450, 800, 2500), "u": (325, 700, 2500), "m": (250, 1000, 2400)}


def voice(f0, vowels, kind="saw", vib=0.0, vib_rate=6.0, shift=1.0, q=12.0):
    """A cartoon voice: a buzzy source through three formants that move between vowels"""
    sec = len(f0) / SR
    tt = np.arange(len(f0)) / SR
    wobble = lowpass(rng.standard_normal(len(f0)), 400)
    jitter = 1 + 0.015 * wobble / max(1e-9, wobble.std())
    f = f0 * (1 + vib * np.sin(2 * np.pi * vib_rate * tt)) * jitter
    # Soften the buzz before the formants shape it: a real 2.5 kHz low pass
    src = osc(f, kind)
    spec = np.fft.rfft(src)
    fr = np.fft.rfftfreq(len(src), 1 / SR)
    spec *= 1 / (1 + (fr / 2500) ** 4)
    src = np.fft.irfft(spec, len(src))
    keys = np.linspace(0, len(f0) - 1, len(vowels))
    out = np.zeros(len(f0))
    for k in range(3):
        track = np.interp(np.arange(len(f0)), keys, [VOWEL[v][k] * shift for v in vowels])
        out += biquad_bp(src, track, q) * (1.0, 0.6, 0.3)[k]
    out = out / max(1e-9, np.abs(out).max())
    breath = biquad_bp(noise(sec), 3000, 1.5)
    out += breath / max(1e-9, np.abs(breath).max()) * 0.06
    return out / max(1e-9, np.abs(out).max()) * min(1.0, sec * 40)


def rise_fall(a, b, c, sec):
    """Pitch that goes up from a to b, then down to c"""
    n1 = int(sec * SR * 0.4)
    n2 = int(sec * SR) - n1
    return np.concatenate([a * (b / a) ** np.linspace(0, 1, n1), b * (c / b) ** np.linspace(0, 1, n2)])


def noise(sec):
    return rng.standard_normal(int(sec * SR))


def lowpass(x, k):
    return np.convolve(x, np.ones(k) / k, mode="same")


def norm(x, peak=0.9):
    return x / max(np.abs(x).max(), 1e-9) * peak


def mix(*parts):
    """parts: (start_sec, signal)"""
    L = max(int(s * SR) + len(x) for s, x in parts)
    out = np.zeros(L)
    for s, x in parts:
        i = int(s * SR)
        out[i:i + len(x)] += x
    return out


def reverb(x, wet=0.2, sec=0.8, k=5.0):
    ir = lowpass(rng.standard_normal(int(sec * SR)), 4) * np.exp(-np.arange(int(sec * SR)) / SR * k)
    ir /= np.sqrt(np.sum(ir ** 2))
    y = np.convolve(x, ir)[:len(x) + int(sec * SR)]
    dry = np.concatenate([x, np.zeros(len(y) - len(x))])
    return dry * (1 - wet) + y * wet


def read_wav(path):
    with wave.open(path) as w:
        data = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768
        if w.getnchannels() == 2:
            data = data.reshape(-1, 2).mean(axis=1)
    return data


def jingle(name, bpm, parts, gain=0.8):
    """parts: list of (program, [(beat, length, note, vel)]) rendered with the soundfont"""
    s = Song(bpm)
    for prog, notes, *opt in parts:
        tr = s.track(prog, opt[0] if opt else 110, reverb=60, drums=prog == "drums")
        tr.extend(notes)
    wav = s.render(os.path.join(TMP, f"j_{name}.wav"), gain=gain)
    x = read_wav(wav)
    # Trim the silence at the end
    idx = np.where(np.abs(x) > 0.002)[0]
    return x[: idx[-1] + int(0.05 * SR)] if len(idx) else x


def arp(prog, notes, step, vel=100, length=None, start=0.0):
    return [(start + i * step, length or step * 1.5, n(x) if isinstance(x, str) else x, vel) for i, x in enumerate(notes)]


S = {}

# Picking up an egg: a round bloop, the game raises its pitch for each egg on the stack
# A round blip that lands on F5, in the key of the songs
pop_f = np.concatenate([glide(560, 698.46, 0.035), np.full(int(0.065 * SR), 698.46)])
S["Pop"] = env(osc(pop_f) * 0.9 + osc(pop_f * 2) * 0.15, 0.002, 0.05)
# Dropping eggs into the nest: soft thump and a bounce
S["Drop"] = mix((0, env(osc(glide(760, 320, 0.12)) + 0.3 * osc(glide(1520, 640, 0.12)), 0.002, 0.05)), (0.0, decay(biquad_bp(noise(0.08), 1800, 3), 35) * 0.5))
# A soft wooden tok when you press the tap button
S["Tok"] = mix((0, decay(biquad_bp(noise(0.05), 1300, 6), 70)), (0, env(osc(glide(500, 380, 0.05), "tri"), 0.001, 0.03) * 0.6))
# An egg lands on the ground: a little puff
S["Land"] = mix((0, decay(biquad_bp(noise(0.12), 900, 2), 30) * 0.8), (0, env(osc(glide(420, 260, 0.1)), 0.002, 0.05) * 0.6))
# A tap on the egg: a little glassy tink
S["Tink"] = env(decay(osc(np.full(int(0.25 * SR), 2793.83)) + 0.4 * osc(np.full(int(0.25 * SR), 5587.7)) + 0.2 * osc(np.full(int(0.25 * SR), 4186.0)), 22), 0.001, 0.05)
# The egg cracks open
click = lambda f: decay(biquad_bp(noise(0.03), f, 6), 120)
S["Crack"] = mix((0, click(2600)), (0.035, click(3100)), (0.08, click(3500)), (0.1, env(osc(glide(900, 400, 0.08)), 0.002, 0.05) * 0.8))
# Coin: two bright notes
S["Coin"] = mix((0, decay(osc(np.full(int(0.12 * SR), 2093.0), "tri"), 25)), (0.07, decay(osc(np.full(int(0.4 * SR), 2793.83), "tri"), 9)))
# Coin shower when you step on your pot
shower = []
for i in range(14):
    f = 1800 + 900 * rng.random()
    shower.append((i * 0.055 + rng.random() * 0.02, decay(osc(np.full(int(0.3 * SR), f), "tri"), 14) * (0.8 - i * 0.03)))
S["Shower"] = mix(*shower)
# Not enough coins: a soft "uh-uh"
S["Nope"] = mix((0, env(osc(np.full(int(0.12 * SR), 660.0), "tri"), 0.005, 0.04)), (0.16, env(osc(np.full(int(0.16 * SR), 524.0), "tri"), 0.005, 0.06)))
# Basket full: a soft wooden bonk and a little sad slide
S["Full"] = mix((0, decay(biquad_bp(noise(0.08), 900, 5), 35)), (0.05, env(osc(glide(880, 520, 0.25), "tri"), 0.005, 0.08) * 0.7))
# An egg nobody picked up goes poof
S["Poof"] = env(biquad_bp(noise(0.3), glide(2500, 600, 0.3), 2) * np.exp(-np.arange(int(0.3 * SR)) / SR * 9), 0.01, 0.1)
# A spring for the bounce pads and a whoosh through the air
S["Boing"] = env(osc(glide(300, 800, 0.45, 0.5) * (1 + 0.25 * np.sin(2 * np.pi * 18 * t_(0.45)))), 0.004, 0.2)
wh = noise(1.1)
S["Whoosh"] = env(biquad_bp(wh, glide(300, 1600, 1.1, 0.8), 2.0) * np.sin(np.linspace(0, np.pi, len(wh))), 0.05, 0.3)
# The big egg falls with a slide whistle, then lands
S["Whistle"] = env(osc(glide(2400, 500, 3.0, 1.3)) * (1 + 0.04 * np.sin(2 * np.pi * 7 * t_(3.0))), 0.05, 0.1) * 0.7
crash = jingle("crash", 120, [("drums", [(0, 2, 49, 127), (0, 2, 57, 110)])])[: int(0.9 * SR)]
S["Boom"] = mix((0, np.tanh(2.5 * decay(osc(glide(120, 40, 0.9)), 4)) * 0.3), (0, env(osc(glide(180, 70, 0.35)), 0.003, 0.25) * 0.9), (0, decay(biquad_bp(noise(0.9), 600, 2), 9) * 0.6), (0, decay(biquad_bp(noise(0.9), 2000, 3), 25) * 2.0), (0, crash * 0.8))
# A runaway egg hops and squeaks
S["Hop"] = env(osc(glide(500, 1400, 0.08)) , 0.002, 0.03) * 0.8
S["Squeak"] = env(osc(glide(1400, 2200, 0.12) * (1 + 0.1 * np.sin(2 * np.pi * 30 * t_(0.12)))), 0.002, 0.04)
# Hearts and UI
S["Heart"] = env(osc(glide(600, 1200, 0.1)) + 0.5 * osc(glide(900, 1800, 0.1)), 0.002, 0.06)
S["Click"] = env(decay(osc(np.full(int(0.05 * SR), 1200.0)), 60), 0.001, 0.02)
# Weather starts
rain = lowpass(noise(2.5), 3) * 0.3
for i in range(70):
    d = decay(osc(np.full(int(0.05 * SR), 2000 + 2500 * rng.random())), 120) * 0.25
    rain = mix((0, rain), (rng.random() * 2.4, d))[: len(rain)]
S["Rain"] = env(rain, 0.4, 0.8)

# Jingles from the soundfont. HOOK is the start of the island tune
HOOK = ["C5", "A4", "C5", "F5"]
S["Gate"] = jingle("gate", 140, [("glock", arp("glock", HOOK + ["A5", "C6", "F6"], 0.2)), ("strings", [(0, 1.8, n("F3"), 80), (0, 1.8, n("C4"), 70), (0, 1.8, n("A4"), 70)], 90)])
S["Buy"] = jingle("buy", 150, [("xylo", arp("xylo", ["G5", "C6", "E6", "G6"], 0.18)), ("drums", [(0, .2, 54, 90), (0.7, .2, 81, 100)])])
S["Hatch1"] = jingle("h1", 150, [("marimba", arp("marimba", HOOK, 0.2))])
S["Hatch1b"] = jingle("h1b", 150, [("xylo", arp("xylo", ["F5", "A5", "C6", "F6"], 0.18))])
S["Hatch1c"] = jingle("h1c", 150, [("vibes", arp("vibes", ["A4", "C5", "F5", "A5"], 0.2))])
S["Hatch2"] = jingle("h2", 150, [("vibes", arp("vibes", HOOK + ["G5", "A5"], 0.18)), ("pizz", arp("pizz", ["F3", "C4", "F4"], 0.36))])
S["Hatch3"] = jingle("h3", 140, [("celesta", arp("celesta", HOOK + ["A5", "C6", "F6"], 0.15)), ("strings", [(0, 2.2, n(x), 84) for x in ("F3", "A3", "C4", "F4")], 100), ("drums", [(0, 1, 49, 70)])])
S["Hatch4"] = jingle("h4", 132, [("trumpet", arp("trumpet", HOOK, 0.25) + [(1.0, 1.6, n("A5"), 110)]), ("brass", [(1.0, 1.6, n(x), 100) for x in ("F3", "A3", "C4")], 96), ("glock", arp("glock", ["F6", "A6", "C7", "F7"], 0.12, start=1.0)), ("drums", [(1.0, 1, 49, 100), (0, .25, 38, 80), (.25, .25, 38, 85), (.5, .25, 38, 90), (.75, .25, 38, 95)])])
S["Hatch5"] = jingle("h5", 120, [("choir", [(0, 3, n(x), 96) for x in ("F3", "C4", "F4", "A4")], 100), ("celesta", arp("celesta", HOOK + ["G5", "A5", "C6", "D6", "F6", "A6", "C7"], 0.12)), ("bells", [(1.4, 2, n("F6"), 100), (1.4, 2, n("C6"), 90)]), ("drums", [(0, 1, 49, 110), (1.4, 1, 49, 100), (0, 1, 84, 90)])])
S["BigEgg"] = jingle("big", 140, [("brass", [(0, .3, n("G4"), 100), (.33, .3, n("G4"), 100), (.66, .3, n("G4"), 100), (1, 1.5, n("C5"), 115)], 110), ("trumpet", [(1, 1.5, n("E5"), 110), (1, 1.5, n("G5"), 105)]), ("drums", [(i * 0.083, .1, 38, 50 + i * 5) for i in range(12)] + [(1, 1, 49, 110), (1, .4, 36, 120)])])
S["Party"] = jingle("party", 130, [("steeldrum", arp("steeldrum", ["C5", "E5", "G5", "C6", "G5", "C6"], 0.2)), ("drums", [(0, 1, 49, 100), (0, .2, 36, 110), (.4, .2, 38, 90), (.8, .2, 36, 100)])])
S["Sun"] = jingle("sun", 120, [("vibes", arp("vibes", ["C5", "G5", "E6", "G6"], 0.3)), ("warmpad", [(0, 2.5, n(x), 90) for x in ("C4", "G4", "E5")], 90)])
S["Snow"] = jingle("snow", 110, [("celesta", arp("celesta", ["E6", "B5", "G5", "E5", "B5", "E6"], 0.22)), ("bells", [(0, 2, n("E5"), 70)])])
S["Mushroom"] = jingle("mush", 120, [("tuba", [(0, .4, n("C2"), 110), (.5, .4, n("G2"), 110), (1, .8, n("C3"), 110)]), ("xylo", arp("xylo", ["C6", "D6", "E6", "G6"], 0.12, start=1.0))])
S["Rainbow"] = jingle("rainbow", 130, [("glock", arp("glock", ["C5", "D5", "E5", "G5", "A5", "C6", "D6", "E6", "G6", "A6", "C7"], 0.09)), ("ooh", [(0, 2.4, n(x), 90) for x in ("C4", "E4", "A4")], 90)])
S["Gift"] = jingle("gift", 120, [("musicbox", arp("musicbox", ["C6", "E6", "G6", "C7", "G6", "E6", "C7"], 0.18))])
S["Sparkle"] = jingle("sparkle", 160, [("glock", arp("glock", ["F6", "A6", "C7", "F7"], 0.1)), ("celesta", arp("celesta", ["F5", "C6", "F6"], 0.16))])
S["Star"] = jingle("star", 120, [("choir", [(0, 3.4, n(x), 100) for x in ("F3", "C4", "A4", "C5", "F5")], 110), ("bells", arp("bells", HOOK, 0.4)), ("drums", [(0, 1, 49, 110), (2, 1, 49, 100)])])

# Animal voices, each one short and cute
V = {}
V["Chick"] = mix((0, env(osc(glide(3000, 4200, 0.09, 0.5)), 0.003, 0.03)), (0.14, env(osc(glide(3200, 4400, 0.08, 0.5)), 0.003, 0.03)))
sniff = lambda: decay(biquad_bp(noise(0.06), 3000, 2), 30) * 0.4
V["Bunny"] = mix((0, sniff()), (0.09, sniff()), (0.2, env(osc(glide(1800, 2600, 0.12) * (1 + 0.05 * np.sin(2 * np.pi * 25 * t_(0.12)))), 0.003, 0.05) * 0.7))
oink = lambda: env(voice(rise_fall(520, 650, 470, 0.16), ["o", "u"], "pulse", shift=1.4), 0.005, 0.05)
V["Piglet"] = mix((0, oink()), (0.2, oink()))
V["Lamb"] = env(voice(rise_fall(560, 700, 520, 0.6), ["e", "a", "a"], "saw", vib=0.06, vib_rate=7, shift=1.4), 0.02, 0.15)
clack = lambda: decay(biquad_bp(noise(0.03), 2500, 4), 80)
V["Crab"] = mix(*[(i * 0.07, clack()) for i in range(5)])
V["Turtle"] = mix((0, env(osc(glide(560, 730, 0.18), "tri"), 0.01, 0.06)), (0.22, env(osc(glide(600, 780, 0.2), "tri"), 0.01, 0.08)))
arf = lambda: env(voice(rise_fall(560, 680, 520, 0.13), ["a", "o"], "saw", shift=1.4), 0.005, 0.05)
V["Seal"] = mix((0, arf()), (0.2, arf()))
V["Flamingo"] = mix((0, env(voice(glide(700, 650, 0.18), ["e", "a"], "pulse", shift=1.2), 0.005, 0.05)), (0.24, env(voice(glide(720, 640, 0.2), ["e", "a"], "pulse", shift=1.2), 0.005, 0.06)))
V["Penguin"] = env(voice(rise_fall(650, 820, 600, 0.25) * (1 + 0.08 * np.sin(2 * np.pi * 14 * t_(0.25))), ["a", "e", "a"], "saw", shift=1.4), 0.005, 0.08)
V["PolarCub"] = env(voice(rise_fall(500, 600, 450, 0.45), ["a", "o", "u"], "saw", vib=0.04, vib_rate=6, shift=1.3), 0.03, 0.15)
yip = lambda: env(voice(glide(900, 1300, 0.08), ["i", "e"], "saw", shift=1.4), 0.003, 0.03)
V["Fox"] = mix((0, yip()), (0.12, yip()), (0.24, yip()))
hoo = lambda: env(osc(glide(700, 660, 0.22)) + 0.35 * osc(glide(1400, 1320, 0.22)) + 0.15 * osc(glide(2100, 1980, 0.22)), 0.04, 0.1)
V["Owl"] = mix((0, hoo()), (0.3, hoo()))
V["Parrot"] = mix((0, env(osc(glide(1500, 3000, 0.12)), 0.005, 0.03)), (0.2, env(osc(glide(2600, 900, 0.3)), 0.005, 0.08)))
neigh = voice(glide(900, 600, 0.6) * (1 + 0.12 * np.sin(2 * np.pi * 16 * t_(0.6))), ["i", "e", "a"], "saw", shift=1.3)
V["Unicorn"] = mix((0, env(neigh, 0.02, 0.2)), (0.1, S["Rainbow"][: int(0.9 * SR)] * 0.5))
V["Dragon"] = mix((0, env(voice(glide(480, 560, 0.45) * (1 + 0.06 * np.sin(2 * np.pi * 9 * t_(0.45))), ["a", "a", "o"], "saw", shift=1.2), 0.02, 0.15)), (0.08, decay(biquad_bp(noise(0.4), 1500, 1.5), 7) * 0.2))
V["CloudSheep"] = reverb(env(voice(rise_fall(620, 760, 580, 0.5), ["e", "a"], "tri", vib=0.05, shift=1.4), 0.03, 0.2), 0.45, 1.0)
# Pianka's real meow from the first game
subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", os.path.join(ROOT, "..", "sounds", "PiankaSounds.mp3"), "-ss", "3.75", "-t", "2.05", "-ac", "1", "-ar", str(SR), os.path.join(TMP, "mew.wav")], check=True)
V["Pianka"] = read_wav(os.path.join(TMP, "mew.wav"))

# Build the sprite: each clip normalized, with a gap so playback regions never bleed
clips = {}
pos = 0.0
chunks = []
GAP = 0.25
def phone(x):
    """Roughly what a phone speaker plays: no lows under 350 Hz, nothing over 9 kHz, a little lift at 3 kHz"""
    spec = np.fft.rfft(x)
    fr = np.fft.rfftfreq(len(x), 1 / SR)
    hp = (fr / 350) ** 4 / (1 + (fr / 350) ** 4)
    lp = 1 / (1 + (fr / 9000) ** 4)
    lift = 1 + 0.4 * np.exp(-((fr - 3000) / 1200) ** 2)
    return np.fft.irfft(spec * hp * lp * lift, len(x))


def level(x, target_db=-16.0):
    """Scales a clip so its loudest 100 ms on a phone speaker sits at the target, with a soft limit on peaks"""
    x = np.asarray(x, float)
    win = max(1, min(len(x), int(0.1 * SR)))
    power = np.convolve(phone(x) ** 2, np.ones(win) / win, mode="valid")
    rms = np.sqrt(max(power.max(), 1e-12))
    y = x * (10 ** (target_db / 20) / rms)
    return np.tanh(y * 1.1) / np.tanh(1.1)


LOUDER = {"Pop": 3, "Click": 3, "Tink": -2, "Coin": -2, "Hop": 2, "Drop": 5, "Hatch1": 3, "Hatch1b": 3, "Hatch1c": 3, "Hatch2": 3, "Hatch3": 3, "Hatch4": 3, "Hatch5": 3, "Tok": -4, "Land": -3}
QUIETER = {"Whistle": -4, "Rain": -6, "Boom": -2}
for name, x in list(S.items()) + [("V_" + k, v) for k, v in V.items()]:
    x = level(x, -16.0 + LOUDER.get(name, 0) + QUIETER.get(name, 0))
    x = env(x, 0.002, 0.01, 1.0)
    clips[name] = [round(pos, 3), round(len(x) / SR, 3)]
    chunks.append(x)
    chunks.append(np.zeros(int(GAP * SR)))
    pos += len(x) / SR + GAP
sprite = np.concatenate(chunks)
pcm = (np.clip(sprite, -1, 1) * 32000).astype(np.int16)
wav = os.path.join(TMP, "sfx.wav")
with wave.open(wav, "w") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes(pcm.tobytes())
os.makedirs(os.path.join(ROOT, "sounds"), exist_ok=True)
subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", wav, "-b:a", "128k", os.path.join(ROOT, "sounds", "ZooSfx.mp3")], check=True)
json.dump(clips, open(os.path.join(TMP, "sfx.json"), "w"), indent=1)
print(f"{len(clips)} clips, {pos:.1f} s")
