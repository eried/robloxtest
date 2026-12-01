# Music for the zoo game, composed as MIDI and rendered with the FluidR3 GM soundfont
# python3 zoo/tools/make_music.py  ->  zoo/music/*.mp3
import os

from midikit import Song, chord, loop_fold, n

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "music")
TMP = os.path.join(ROOT, "tools", "build")
os.makedirs(OUT, exist_ok=True)
os.makedirs(TMP, exist_ok=True)


F_MAJOR = [5, 7, 9, 10, 0, 2, 4]


def third_below(note, scale):
    """The note two scale steps lower, for a harmony line"""
    pcs = sorted(scale)
    for k in range(1, 6):
        if (note - k) % 12 in pcs:
            first = note - k
            break
    for k in range(1, 6):
        if (first - k) % 12 in pcs:
            return first - k
    return note - 3


def line(track, start, notes, vel=90, legato=0.92, shift=0, harmony=None):
    """Adds a melody given as 'C5:.5 A4:.5 r:1' and returns where it ends"""
    t = start
    for tok in notes.split():
        name, length = tok.split(":")
        length = float(length)
        if name != "r":
            note = n(name) + shift
            if harmony:
                note = third_below(note, harmony)
            track.append((t, length * legato, note, vel))
        t += length
    return t


def voiced(root, kind, low=n("A3")):
    """A triad moved up into a cozy middle range"""
    notes = chord(root, kind)
    while min(notes) < low:
        notes = [x + 12 for x in notes]
    return notes


def island(name="ZooIsland", lead_inst="marimba", flute_inst="recorder", xylo_inst="xylo", lead_vol=112, xylo_vol=127, lead_vel=1.0):
    # Bouncy, sunny, 112 bpm in F: marimba tune, pizzicato offbeats, plucky bass, shaker and claps.
    # The rings play the same song with other instruments, so the music can switch in place
    s = Song(112)
    lead = s.track(lead_inst, lead_vol, pan=60, reverb=50)
    flute = s.track(flute_inst, 84, pan=70, reverb=60)
    xylo = s.track(xylo_inst, xylo_vol, pan=80, reverb=50)
    pizz = s.track("pizz", 80, pan=40, reverb=45)
    uke = s.track("nylon", 96, pan=90, reverb=40)
    bass = s.track("acbass", 104, pan=64, reverb=20)
    pad = s.track("warmpad", 60, pan=64, reverb=70, chorus=40)
    glock = s.track("glock", 100, pan=96, reverb=70)
    dr = s.track(0, 110, drums=True, reverb=30)
    harm = s.track("vibes", 78, pan=40, reverb=55)
    A = [("F3", "maj"), ("C3", "maj"), ("D3", "min"), ("Bb2", "maj"), ("F3", "maj"), ("C3", "maj"), ("Bb2", "maj"), ("C3", "7")]
    B = [("Bb2", "maj"), ("C3", "maj"), ("A2", "min"), ("D3", "min"), ("G2", "min"), ("C3", "7"), ("F3", "maj"), ("F3", "maj")]
    tuneA = ("C5:.5 A4:.5 C5:.5 F5:1 E5:.5 D5:.5 C5:.5 "
             "E5:.5 D5:.5 C5:.5 G4:1 r:.5 G4:.5 A4:.5 "
             "Bb4:.5 A4:.5 Bb4:.5 D5:1 C5:.5 Bb4:.5 A4:.5 "
             "A4:.5 G4:.5 F4:1 r:1 D5:.5 C5:.5 "
             "C5:.5 A4:.5 C5:.5 F5:1 G5:.5 A5:.5 F5:.5 "
             "G5:1 E5:.5 C5:.5 D5:.5 E5:.5 G5:1 "
             "F5:.5 D5:.5 Bb4:.5 D5:.5 F5:.5 E5:.5 D5:.5 C5:.5 "
             "E5:1 G5:.5 E5:.5 C5:1 r:1")
    tuneB = ("D5:1.5 C5:.5 Bb4:.5 C5:.5 D5:1 "
             "E5:1.5 D5:.5 C5:.5 D5:.5 E5:1 "
             "C5:.5 E5:.5 A5:1 G5:.5 E5:.5 C5:1 "
             "D5:.5 F5:.5 A5:1 G5:.5 F5:.5 D5:1 "
             "Bb5:1 A5:.5 G5:.5 F5:.5 G5:.5 D5:1 "
             "E5:.5 F5:.5 G5:.5 A5:.5 Bb5:1 G5:1 "
             "A5:1 F5:.5 C5:.5 A4:.5 C5:.5 F5:1 "
             "F5:.5 E5:.5 F5:.5 G5:.5 F5:2")
    # 32 bars: A B on marimba, then A on recorder with marimba echo, B with xylophone doubling
    line(lead, 0, tuneA, min(127, int(100 * lead_vel)))
    line(lead, 32, tuneB, min(127, int(104 * lead_vel)))
    # The hook comes back on the recorder, louder so it stands out of the band
    line(flute, 64, tuneA, 122, legato=0.98)
    line(harm, 64, tuneA, 70, harmony=F_MAJOR)
    line(lead, 96, tuneB, min(127, int(104 * lead_vel)))
    line(xylo, 96, tuneB, 100)
    # C: the tune rests, long recorder notes over a soft beat, then back to the top
    C = [("D3", "min"), ("Bb2", "maj"), ("F3", "maj"), ("C3", "maj")] * 2
    tuneC = ("A5:2 F5:2 D5:4 F5:2 G5:2 A5:4 "
             "C6:2 A5:2 F5:4 E5:2 D5:2 C5:4")
    line(flute, 128, tuneC, 80, legato=0.98)
    prog = A + B + A + B + C
    for bar, (root, kind) in enumerate(prog):
        t = bar * 4
        r = n(root)
        fifth = r + 7
        # Bass: root, a skip to the fifth, root, fifth, and a walk up to the next bar
        nxt = n(prog[(bar + 1) % len(prog)][0])
        walk = nxt - 1 if nxt > r else nxt + 2
        for at, note, ln, v in ((0, r, .9, 100), (1.5, fifth, .4, 80), (2, r, .9, 96), (3, fifth, .45, 84), (3.5, walk, .4, 76)):
            bass.append((t + at, ln, note, v))
        calm = bar >= 32
        # Pizzicato on the offbeats, the bounce of the song, resting in the calm part
        for k in range(4):
            if calm and k % 2 == 1:
                continue
            for note in voiced(root, "maj" if kind == "7" else kind):
                pizz.append((t + k + .5, .3, note, (70 if k % 2 == 0 else 62) - (14 if calm else 0)))
        # Soft strums on the beats in the second half
        if 16 <= bar < 32:
            for k in (0, 2):
                for i, note in enumerate(voiced(root, "maj" if kind == "7" else kind, n("E3"))):
                    uke.append((t + k + i * .03, .8, note, 64))
        # A warm pad under the B sections
        if 8 <= bar < 16 or bar >= 24:
            for note in voiced(root, "maj" if kind == "7" else kind, n("F3")):
                pad.append((t, 3.9, note, 72 if calm else 60))
        # Glockenspiel sparkles every other bar in the second half
        if 16 <= bar < 32 and bar % 2 == 1:
            for i, note in enumerate(voiced(root, "maj" if kind == "7" else kind, n("C6"))):
                glock.append((t + 2 + i * .25, .25, note, 85))
        if calm and bar % 2 == 1:
            for i, note in enumerate(voiced(root, "maj" if kind == "7" else kind, n("C6"))):
                glock.append((t + 2 + i * .25, .25, note, 52))
        # Drums: kick on 1 and 3, light claps on 2 and 4, shaker eighths, tambourine in B
        for k in range(4):
            if calm:
                if k % 2 == 0:
                    dr.append((t + k, .2, 36, 70))
            else:
                dr.append((t + k, .2, 36 if k % 2 == 0 else 39, 92 if k % 2 == 0 else 60))
            for h in (0, .5):
                dr.append((t + k + h, .1, 70, 58 if h == 0 else 44))
            if (8 <= bar < 16 or 24 <= bar < 32):
                dr.append((t + k + .5, .1, 54, 40))
        if bar % 8 == 7:
            for i, tom in enumerate((50, 47, 45)):
                dr.append((t + 3 + i * .33, .2, tom, 70))
    wav = s.render(os.path.join(TMP, name + ".wav"), gain=0.6)
    loop_fold(wav, os.path.join(OUT, name + ".mp3"), 160 * 60 / 112)


def party():
    # The event tune: steel drums and brass at 132 bpm in C, a beach party
    s = Song(132)
    steel = s.track("steeldrum", 112, pan=56, reverb=45)
    brass = s.track("brass", 86, pan=76, reverb=40)
    trumpet = s.track("trumpet", 80, pan=70, reverb=50)
    bass = s.track("slapbass", 100, pan=64, reverb=15)
    keys = s.track("epiano", 66, pan=44, reverb=40)
    dr = s.track(0, 120, drums=True, reverb=25)
    marimba = s.track("marimba", 120, pan=84, reverb=40)
    A = [("C3", "maj"), ("A2", "min"), ("F2", "maj"), ("G2", "maj"), ("C3", "maj"), ("A2", "min"), ("F2", "maj"), ("C3", "maj")]
    B = [("F2", "maj"), ("G2", "maj"), ("E2", "min"), ("A2", "min"), ("D2", "min"), ("G2", "maj"), ("C3", "maj"), ("C3", "maj")]
    prog = A + A + B + A
    tune = ("G4:.5 C5:.5 E5:.5 G5:.5 A5:.5 G5:.5 E5:.5 C5:.5 "
            "A4:.5 C5:.5 E5:.5 A5:1 G5:.5 E5:1 "
            "F5:.5 A5:.5 C6:1 A5:.5 F5:.5 C5:1 "
            "D5:.5 G5:.5 B5:1 A5:.5 G5:.5 D5:1 "
            "E5:1 G5:.5 E5:.5 C6:1 G5:1 "
            "A5:1 E5:.5 A5:.5 C6:1 B5:1 "
            "A5:.5 G5:.5 F5:.5 A5:.5 G5:.5 F5:.5 D5:.5 B4:.5 "
            "C5:2 r:1 G4:.5 B4:.5")
    tuneB = ("A5:1 G5:.5 F5:.5 A5:1 C6:1 "
             "B5:1 A5:.5 G5:.5 D5:2 "
             "G5:1 E5:.5 G5:.5 B5:1 G5:1 "
             "A5:1.5 G5:.5 E5:1 C5:1 "
             "F5:1 A5:.5 F5:.5 D5:1 F5:1 "
             "G5:.5 A5:.5 B5:.5 C6:.5 D6:1 B5:1 "
             "C6:3 G5:1 "
             "E5:.5 D5:.5 C5:1 r:1 G4:.5 B4:.5")
    line(steel, 0, tune, 108)
    line(steel, 32, tune, 112)
    line(trumpet, 32, tune, 70, shift=-12)
    line(marimba, 64, tuneB, 100)
    line(steel, 64, tuneB, 70, shift=12)
    line(steel, 96, tune, 112)
    line(trumpet, 96, tune, 76, shift=-12)
    for bar, (root, kind) in enumerate(prog):
        t = bar * 4
        r = n(root)
        if bar % 8 == 6 and bar < 16 or bar == 30:
            # Bar 7 is F then G
            halves = [(n("F2"), "maj"), (n("G2"), "maj")]
        else:
            halves = [(r, kind), (r, kind)]
        for h, (hr, hk) in enumerate(halves):
            for at, off, v in ((0, 0, 104), (.75, 12, 80), (1.5, 7, 90)):
                bass.append((t + h * 2 + at, .4, hr + off, v))
            # Brass stabs on the "and" of each half
            for note in voiced(hr, hk, n("G3")):
                brass.append((t + h * 2 + .5, .3, note, 84))
                keys.append((t + h * 2 + 1, .4, note, 60))
        for k in range(4):
            dr.append((t + k, .2, 36, 100))
            if k % 2 == 1:
                dr.append((t + k, .2, 38, 86))
                dr.append((t + k, .2, 39, 60))
            for hh in (0, .5):
                dr.append((t + k + hh, .1, 42, 62 if hh == 0 else 48))
            dr.append((t + k + .5, .1, 63, 56))
        if bar % 4 == 0:
            dr.append((t, .5, 49, 70))
        # Snare fills at the end of each 8 bars
        if bar % 8 == 7:
            for i in range(8):
                dr.append((t + 2 + i * .25, .2, 38, 60 + i * 6))
    wav = s.render(os.path.join(TMP, "party.wav"), gain=0.6)
    loop_fold(wav, os.path.join(OUT, "ZooParty.mp3"), 128 * 60 / 132)


def ambience():
    # Waves and birds for a break from the songs during the weather
    s = Song(60)
    sea = s.track("seashore", 110, reverb=60)
    birds = s.track("birds", 70, pan=90, reverb=70)
    # Alternate notes so one wave never cuts off the next
    for i, k in enumerate(range(0, 40, 8)):
        sea.append((k, 8.4, n("C4") if i % 2 == 0 else n("D4"), 90))
    for k in [1, 4.5, 9, 13, 17.5, 22, 26, 31, 35]:
        birds.append((k, 1.2, n("C6") + (int(k) % 3) * 4, 70))
    wav = s.render(os.path.join(TMP, "ambience.wav"), gain=0.6)
    loop_fold(wav, os.path.join(OUT, "ZooAmbience.mp3"), 40.0)


if __name__ == "__main__":
    island()
    island("ZooBeach", "steeldrum", "panflute", "marimba", 118, xylo_vol=72)
    island("ZooSnow", "celesta", "flute", "glock", 120, xylo_vol=66)
    island("ZooCandy", "kalimba", "ocarina", "musicbox", 127, xylo_vol=66, lead_vel=1.22)
    party()
    ambience()
    print("music written to", OUT)
