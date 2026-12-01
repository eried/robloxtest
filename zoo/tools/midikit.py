# Tiny MIDI composer and renderer: write notes per track, render with FluidSynth and the GM soundfont
import os
import subprocess

import mido

SF2 = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
TPB = 480

# General MIDI programs we like for a bright kid game
GM = {
    "piano": 0, "bright": 1, "epiano": 4, "celesta": 8, "glock": 9, "musicbox": 10, "vibes": 11, "marimba": 12, "xylo": 13,
    "bells": 14, "organ": 16, "accordion": 21, "harmonica": 22, "nylon": 24, "steel": 25, "jazzgtr": 26, "cleangtr": 27,
    "acbass": 32, "fingerbass": 33, "pickbass": 34, "slapbass": 36, "synbass": 38, "strings": 48, "slowstr": 49, "pizz": 45,
    "choir": 52, "ooh": 53, "trumpet": 56, "trombone": 57, "tuba": 58, "brass": 61, "sax": 65, "oboe": 68, "clarinet": 71,
    "piccolo": 72, "flute": 73, "recorder": 74, "panflute": 75, "whistle": 78, "ocarina": 79, "square": 80, "saw": 81,
    "calliope": 82, "chiff": 83, "pad": 88, "warmpad": 89, "kalimba": 108, "steeldrum": 114, "woodblock": 115, "taiko": 116,
    "seashore": 122, "birds": 123,
}
# GM drum keys on channel 10
DR = {"kick": 36, "snare": 38, "clap": 39, "hat": 42, "ohat": 46, "pedal": 44, "crash": 49, "ride": 51, "tamb": 54,
      "cowbell": 56, "bongo": 60, "bongolo": 61, "conga": 63, "shaker": 70, "cabasa": 69, "claves": 75, "wood": 76, "woodlo": 77,
      "tri": 81, "tomhi": 50, "tommid": 47, "tomlo": 45, "rim": 37, "splash": 55, "chimes": 84}

NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def n(name):
    """'C4' -> 60, 'F#3' -> 54, 'Bb2' -> 46"""
    letter = name[0]
    rest = name[1:]
    acc = 0
    while rest and rest[0] in "#b":
        acc += 1 if rest[0] == "#" else -1
        rest = rest[1:]
    return 12 * (int(rest) + 1) + NOTE[letter] + acc


class Song:
    def __init__(self, bpm, beats_per_bar=4):
        self.bpm = bpm
        self.bar = beats_per_bar
        self.tracks = []  # (channel, program, [(start_beat, length_beats, note, velocity)], volume, pan, reverb, chorus)

    def track(self, program, volume=100, pan=64, reverb=40, chorus=0, drums=False):
        ch = 9 if drums else len([t for t in self.tracks if t["ch"] != 9])
        if ch >= 9 and not drums:
            ch += 1
        t = {"ch": ch, "prog": GM.get(program, program) if not drums else 0, "notes": [], "vol": volume, "pan": pan, "rev": reverb, "cho": chorus}
        self.tracks.append(t)
        return t["notes"]

    def save(self, path):
        mid = mido.MidiFile(ticks_per_beat=TPB)
        meta = mido.MidiTrack()
        meta.append(mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(self.bpm)))
        mid.tracks.append(meta)
        for t in self.tracks:
            tr = mido.MidiTrack()
            ch = t["ch"]
            tr.append(mido.Message("program_change", program=t["prog"], channel=ch, time=0))
            for cc, v in ((7, t["vol"]), (10, t["pan"]), (91, t["rev"]), (93, t["cho"])):
                tr.append(mido.Message("control_change", control=cc, value=v, channel=ch, time=0))
            events = []
            for start, length, note, vel in t["notes"]:
                on = int(round(start * TPB))
                off = int(round((start + length) * TPB)) - 2
                events.append((on, 1, note, vel))
                events.append((max(on + 1, off), 0, note, 0))
            events.sort(key=lambda e: (e[0], e[1]))
            now = 0
            for tick, kind, note, vel in events:
                msg = "note_on" if kind else "note_off"
                tr.append(mido.Message(msg, note=note, velocity=vel, channel=ch, time=tick - now))
                now = tick
            mid.tracks.append(tr)
        mid.save(path)

    def render(self, wav, gain=0.7, tail=0.0):
        mid = wav.replace(".wav", ".mid")
        self.save(mid)
        subprocess.run(["fluidsynth", "-ni", "-g", str(gain), "-r", "44100", "-F", wav, SF2, mid], check=True, capture_output=True)
        return wav


def chord(root, kind="maj"):
    shape = {"maj": [0, 4, 7], "min": [0, 3, 7], "7": [0, 4, 7, 10], "maj7": [0, 4, 7, 11], "min7": [0, 3, 7, 10], "sus4": [0, 5, 7], "add9": [0, 4, 7, 14], "dim": [0, 3, 6]}[kind]
    r = n(root) if isinstance(root, str) else root
    return [r + s for s in shape]


def loop_cut(wav, out_mp3, seconds, fade=0.02, loudness=-16):
    """Trim to an exact loop length, tiny fades at the edges, normalize loudness, export mp3"""
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", wav, "-t", f"{seconds:.4f}",
                    "-af", f"afade=t=in:d={fade},afade=t=out:st={seconds - fade:.4f}:d={fade},loudnorm=I={loudness}:TP=-1.5:LRA=11",
                    "-ar", "44100", "-b:a", "160k", out_mp3], check=True)


def loop_fold(wav, out_mp3, seconds):
    """Seamless loop: the reverb tail past the loop end is mixed back onto the start"""
    import numpy as np
    import wave
    with wave.open(wav) as w:
        sr, ch = w.getframerate(), w.getnchannels()
        data = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32).reshape(-1, ch)
    L = int(round(seconds * sr))
    if len(data) < L:
        data = np.vstack([data, np.zeros((L - len(data), ch), np.float32)])
    body = data[:L].copy()
    tail = data[L:L + L]
    body[:len(tail)] += tail
    tmp = wav.replace(".wav", "_fold.wav")
    peak = np.abs(body).max() or 1
    body = (body / peak * 30000).astype(np.int16)
    with wave.open(tmp, "w") as w:
        w.setnchannels(ch)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(body.tobytes())
    # Measure the loudness, then one plain gain to -16 LUFS keeps the seam clean
    res = subprocess.run(["ffmpeg", "-nostats", "-i", tmp, "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True)
    lufs = -16.0
    for ln in res.stderr.splitlines():
        if ln.strip().startswith("I:") and "LUFS" in ln:
            lufs = float(ln.split()[1])
    gain = -16.0 - lufs
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", tmp, "-af", f"volume={gain:.2f}dB,alimiter=limit=0.95:level=false:latency=1", "-ar", "44100", "-b:a", "160k", out_mp3], check=True)
    os.remove(tmp)
