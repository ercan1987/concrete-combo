"""Arrangement-Baukasten: Raster, Drum-/Bass-/Gitarren-Muster als Text, Melodien, Fills.

Muster-Schreibweise (je Zeichen ein Raster-Schritt, meist 16tel):
  Drums:   X = Akzent, x = normal, o = leise, g = Ghost-Note, . = Pause
  Gitarre: X = Akkord offen, x = Akkord etwas leiser, m = Palm Mute, u = Aufschlag (clean), - = halten, . = abstoppen
  Bass:    r = Grundton, 5 = Quinte, 8 = Oktave, 3 = Terz, 7 = Septime, a = Annäherung an nächsten Akkord,
           m = kurz gedämpft, - = halten, . = Pause
"""
import numpy as np
import engine as E
from engine import SR

VEL = {"X": 1.0, "x": 0.8, "o": 0.6, "g": 0.32, "v": 0.45}


class Song:
    def __init__(self, bpm, bars_total, root, seed=1, swing=0.0, beats=4):
        self.bpm = bpm
        self.beat = 60.0 / bpm
        self.bar = self.beat * beats
        self.beats = beats
        self.root = root
        self.swing = swing
        self.rng = E.Rng(seed).r
        self.n = int((bars_total * self.bar + 6) * SR)
        self.tr = {}
        self.marks = []  # (Zeit, Abschnitt)

    def T(self, name):
        if name not in self.tr:
            self.tr[name] = E.Track(self.n)
        return self.tr[name]

    def step_time(self, bar, step, steps_per_bar=16):
        """Zeit eines Rasterschritts inkl. Swing (verschiebt jede zweite 16tel/8tel)"""
        sl = self.bar / steps_per_bar
        t = bar * self.bar + step * sl
        if self.swing and step % 2 == 1:
            t += sl * self.swing
        return t

    def hum(self, ms=4):
        return self.rng.gauss(0, ms / 1000.0)


# ---------------------------------------------------------------- Drums
DPARTS = {"k": "kick", "K": "kickd", "s": "snare", "r": "rim", "h": "hh", "H": "hhh", "o": "hho", "f": "hhf",
          "c": "crash", "C": "crashe", "y": "ride", "b": "bell", "t": "tom1", "T": "tom2"}
DPAN = {"hh": 0.0, "hhh": 0.0, "hho": 0.0, "hhf": 0.0, "crash": -0.45, "crashe": 0.5, "ride": 0.4, "bell": 0.4,
        "tom1": 0.15, "tom2": -0.3}


def drums(song, bar, pat, gain=1.0, tune=0.0, track="drums", hat_gain=0.7, steps=16, kit=None):
    """pat: {Kürzel: Mustertext}; Kürzel siehe DPARTS (k Kick, s Snare, h HiHat zu, H halb, o offen, c Crash, y Ride …)"""
    tr = song.T(track)
    for key, s in pat.items():
        part = (kit or {}).get(key, DPARTS.get(key, key))
        st = len(s) if steps is None else steps
        for i, ch in enumerate(s):
            if ch in VEL:
                v = VEL[ch]
                t = song.step_time(bar, i * (16 / len(s)), 16) + song.hum(3 if part.startswith("h") else 2)
                g = gain * (hat_gain if part.startswith("h") or part in ("ride", "bell") else 1.0)
                if part in ("kick", "kickd", "snare", "rim", "tom1", "tom2"):
                    x = E.drum_hit(part, v, song.rng, tune)
                elif part in ("hh", "hhh", "hhf"):
                    x = E.drum_hit(part, v, song.rng, tune, length=0.6)
                elif part == "hho":
                    # offene HiHat wird von der nächsten geschlossenen abgestoppt
                    nxt = next((j for j in range(i + 1, len(s)) if s[j] in VEL), len(s))
                    x = E.drum_hit(part, v, song.rng, tune, length=(nxt - i) * song.bar / len(s) + 0.05)
                else:
                    x = E.drum_hit(part, v, song.rng, tune)
                p = DPAN.get(part)
                tr.add(x, t, g * (0.42 if part in ("crash", "crashe", "ride", "bell") else 1.0),
                       None if p is None else p)


def fill(song, bar, kind="toms", start_step=8, vel=0.85, track="drums"):
    """Fill am Taktende (ab start_step bis 16), endet vor dem Crash des nächsten Takts"""
    seqs = {
        "toms": "ssttTT TT",
        "snare": "ssssssss",
        "roll": "ssssssssssssssss",
        "mix": "s.sttTTs",
    }
    tr = song.T(track)
    n = 16 - start_step
    pat = {"toms": ["snare", "snare", "tom1", "tom1", "tom2", "tom2", "tom2", "tom2"],
           "snare": ["snare"] * 8, "mix": ["snare", "tom1", "snare", "tom1", "tom2", "tom2", "snare", "tom2"]}[kind if kind in ("toms", "snare", "mix") else "snare"]
    for i in range(n):
        part = pat[int(i * len(pat) / n)]
        v = vel * (0.7 + 0.3 * i / n)
        t = song.step_time(bar, start_step + i) + song.hum(3)
        tr.add(E.drum_hit(part, v, song.rng), t, 1.0, DPAN.get(part))
        if i % 2 == 0:
            tr.add(E.drum_hit("kick", v * 0.8, song.rng), t, 0.8)


def crash(song, bar, step=0, vel=0.95, side=None, track="drums", with_kick=True):
    side = side if side is not None else song.rng.choice(["crash", "crashe"])
    t = song.step_time(bar, step)
    song.T(track).add(E.drum_hit(side, vel, song.rng), t, 0.45, DPAN[side])
    if with_kick:
        song.T(track).add(E.drum_hit("kick", vel, song.rng), t, 1.0)


# ---------------------------------------------------------------- Akkorde
QUAL = {"5": [0, 7, 12], "M": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "m7": [0, 3, 7, 10], "M7": [0, 4, 7, 11],
        "m9": [0, 3, 7, 10, 14], "M9": [0, 4, 7, 11, 14], "9": [0, 4, 7, 10, 14], "s4": [0, 5, 7], "a": [0, 7, 12, 15], "6": [0, 4, 7, 9],
        "m11": [0, 3, 7, 10, 14, 17], "add9": [0, 4, 7, 14], "dim": [0, 3, 6]}


def chord_root(song, deg):
    return song.root + deg


def power(song, deg, low=40, oct_up=False, five_only=False):
    r = chord_root(song, deg)
    while r < low:
        r += 12
    while r >= low + 12:
        r -= 12
    if oct_up:
        r += 12
    return [r, r + 7] if five_only else [r, r + 7, r + 12]


def voicing(song, deg, q, center=60):
    """enge Lage um center"""
    r = chord_root(song, deg)
    notes = [r + i for i in QUAL[q]]
    while np.mean(notes) < center - 6:
        notes = [n + 12 for n in notes]
    while np.mean(notes) > center + 6:
        notes = [n - 12 for n in notes]
    return notes


def open_voicing(song, deg, q, low=40):
    """Gitarren-Griff-artige Lage: Grundton tief, darüber Quinte, Oktave, Terz"""
    r = chord_root(song, deg)
    while r < low:
        r += 12
    while r >= low + 12:
        r -= 12
    iv = QUAL[q]
    third = [i for i in iv if i in (3, 4)]
    out = [r, r + 7, r + 12] + ([r + 12 + third[0]] if third else [r + 19]) + [r + 19]
    if 10 in iv:
        out[-1] = r + 22
    return out


# ---------------------------------------------------------------- Gitarre
def guitar(song, bar, deg, pat, amp="punk", track="gtrL", vel=0.9, low=40, q="5", style="power", steps=16, mute_amt=0.75,
           strum=0.005, next_deg=None):
    """Rhythmusgitarre für einen Takt. Klang (DI) wird gesammelt, Amp kommt beim Abmischen."""
    tr = song.T(track + ":di")
    if style == "power":
        notes = power(song, deg, low, five_only=(q == "5x"))
    elif style == "open":
        notes = open_voicing(song, deg, q if q != "5" else "M", low)
    elif style == "triad":
        notes = voicing(song, deg, q, 64)
    else:
        notes = power(song, deg, low)
    sl = song.bar / steps
    i = 0
    while i < len(pat):
        ch = pat[i]
        if ch in "Xxmu":
            j = i + 1
            while j < len(pat) and pat[j] == "-":
                j += 1
            dur = (j - i) * sl * (0.92 if j < len(pat) and pat[j] == "." else 1.0)
            t = song.step_time(bar, i * 16 / steps) + song.hum(4)
            if ch == "m":
                x = E.gtr_chord(notes[:2], max(0.05, min(dur, sl * 1.1)), vel * 0.85, song.rng, mute=mute_amt, strum=0.002)
            else:
                v = vel * (1.0 if ch == "X" else 0.85)
                x = E.gtr_chord(notes, dur, v, song.rng, 0.0, strum=strum, up=(ch == "u"))
            tr.add(x, t)
            i = j
        else:
            i += 1


def riff(song, bar, notes_pat, track="gtrL", amp="punk", vel=0.9, steps=16, base=None, mute_amt=0.0, octave=0):
    """Einzelton-Riff: notes_pat = Liste (Schritt, Halbton relativ zu base, Länge in Schritten, mute)"""
    tr = song.T(track + ":di")
    base = (song.root if base is None else base) + 12 * octave
    while base < 40:
        base += 12
    sl = song.bar / steps
    for st, semi, ln, *m in notes_pat:
        mu = m[0] if m else mute_amt
        t = song.step_time(bar, st * 16 / steps) + song.hum(3)
        tr.add(E.gtr_note(base + semi, ln * sl, vel, song.rng, mu), t)


# ---------------------------------------------------------------- Bass
def bass(song, bar, deg, pat, next_deg=None, track="bass", vel=0.85, low=28, q="M", steps=16, staccato_all=False):
    tr = song.T(track)
    r = chord_root(song, deg)
    while r < low:
        r += 12
    while r >= low + 12:
        r -= 12
    third = 4 if q in ("M", "7", "M7", "9", "M9", "6", "add9") else 3
    nr = None
    if next_deg is not None:
        nr = chord_root(song, next_deg)
        while nr < low:
            nr += 12
        while nr >= low + 12:
            nr -= 12
    sl = song.bar / steps
    i = 0
    while i < len(pat):
        ch = pat[i]
        if ch in "r58371am":
            j = i + 1
            while j < len(pat) and pat[j] == "-":
                j += 1
            dur = (j - i) * sl * 0.95
            m = {"r": r, "5": r + 7, "8": r + 12, "3": r + third, "7": r + 10, "1": r}.get(ch, r)
            if ch == "a":
                m = (nr - 1 if nr is not None and nr > r else (nr + 1 if nr is not None else r - 1))
            if ch == "m":
                m = r
            t = song.step_time(bar, i * 16 / steps) + song.hum(3)
            x = E.bass_note(m, dur, vel * (0.85 if ch == "m" else 1.0), song.rng, staccato=(ch == "m" or staccato_all))
            tr.add(x, t)
            i = j
        else:
            i += 1


def bass808(song, bar, notes, track="808", vel=0.9, steps=16):
    """notes: Liste (Schritt, Halbton relativ zu root, Länge in Schritten, glide_von oder None)"""
    tr = song.T(track)
    sl = song.bar / steps
    for st, semi, ln, gl in notes:
        m = song.root + semi
        while m > 47:
            m -= 12
        while m < 31:
            m += 12
        g = None if gl is None else m + gl
        tr.add(E.s808(m, ln * sl, vel, g), song.step_time(bar, st * 16 / steps))


# ---------------------------------------------------------------- Melodie
def scale(mode):
    return {"major": [0, 2, 4, 5, 7, 9, 11], "minor": [0, 2, 3, 5, 7, 8, 10], "dorian": [0, 2, 3, 5, 7, 9, 10],
            "mixo": [0, 2, 4, 5, 7, 9, 10], "pent": [0, 3, 5, 7, 10], "majpent": [0, 2, 4, 7, 9]}[mode]


def make_motif(rng, length_steps=16, density=0.45, grid=2):
    """Rhythmus-Motiv: Liste (Schritt, Länge)"""
    pos = []
    st = 0
    while st < length_steps:
        if rng.random() < density or st == 0:
            ln = rng.choice([grid, grid, grid * 2, grid * 3]) if grid > 1 else rng.choice([1, 2, 2, 3])
            pos.append((st, min(ln, length_steps - st)))
            st += ln
        else:
            st += grid
    return pos


def melody_line(song, chords, mode, motif, rng, center=67, leap=0.25):
    """Erzeugt Töne passend zu Akkorden: betonte Schritte -> Akkordtöne, sonst Skalentöne, schrittweise Bewegung.
    chords: Liste (deg, q) je Takt. Rückgabe: Liste (takt, schritt, midi, länge)"""
    sc = scale(mode)
    out = []
    cur = center
    for b, (deg, q) in enumerate(chords):
        r = song.root + deg
        ct = sorted({(r + i) % 12 for i in QUAL.get(q, QUAL["M"])})
        for st, ln in motif:
            strong = st % 4 == 0
            pool_pc = ct if strong else [(song.root + s) % 12 for s in sc]
            cands = [m for m in range(center - 9, center + 10) if m % 12 in pool_pc]
            if rng.random() < leap:
                tgt = rng.choice(cands)
            else:
                cands.sort(key=lambda m: abs(m - cur) + rng.random() * 1.5)
                tgt = cands[0] if cands[0] != cur or len(cands) == 1 else cands[1]
            cur = tgt
            out.append((b, st, tgt, ln))
    # Phrasen-Logik: Takt 3 greift Takt 1 wieder auf (Wiedererkennung), letzter Ton löst auf den Grundton auf
    if len(chords) >= 4:
        b1 = [o for o in out if o[0] == 0]
        b3 = [o for o in out if o[0] == 2]
        r1 = song.root + chords[0][0]; r3 = song.root + chords[2][0]
        shift = ((r3 - r1 + 6) % 12) - 6
        ct3 = {(r3 + i) % 12 for i in QUAL.get(chords[2][1], QUAL["M"])}
        sc_pc = {(song.root + x) % 12 for x in sc}
        new3 = []
        for (bb, st, m, ln) in b1:
            m2 = m + shift
            if (st % 4 == 0 and m2 % 12 not in ct3) or m2 % 12 not in sc_pc | ct3:
                m2 = min((x for x in range(m2 - 2, m2 + 3) if x % 12 in (ct3 if st % 4 == 0 else sc_pc | ct3)), key=lambda x: abs(x - m2), default=m2)
            new3.append((2, st, m2, ln))
        out = [o for o in out if o[0] != 2] + new3
        last_bar = len(chords) - 1
        lb = [o for o in out if o[0] == last_bar]
        if lb:
            bb, st, m, ln = max(lb, key=lambda o: o[1])
            tonic = min((x for x in range(m - 7, m + 8) if x % 12 == song.root % 12), key=lambda x: abs(x - m))
            out = [o for o in out if not (o[0] == last_bar and o[1] == st)] + [(bb, st, tonic, max(ln, 16 - st))]
        out.sort(key=lambda o: (o[0], o[1]))
    return out


def play_line(song, line, bar0, inst, track, vel=0.8, steps=16, **kw):
    sl = song.bar / steps
    tr = song.T(track)
    for b, st, m, ln in line:
        t = song.step_time(bar0 + b, st * 16 / steps) + song.hum(4)
        v = vel * (1.0 if st % 4 == 0 else 0.85) * (0.92 + song.rng.random() * 0.12)
        if inst == "rhodes":
            x = E.rhodes_note(m, ln * sl, v, song.rng)
        elif inst == "gtr":
            long_ = ln * sl > 0.22
            bend = (2.0 if song.rng.random() < 0.5 else 1.0) if long_ and song.rng.random() < 0.35 else 0.0
            x = E.gtr_note(m, ln * sl, v, song.rng, bend=bend, vib=0.28 if long_ else 0.0)
        elif inst == "organ":
            x = E.organ(m, ln * sl, v)
        elif inst == "pluck":
            x = E.pluck(m, ln * sl, v, kw.get("bright", 4000))
        elif inst == "saw":
            x = E.supersaw(m, ln * sl, v, kw.get("cutoff", 3500), voices=3, detune=0.08, r=0.12)
        elif inst == "bell":
            x = bell(m, ln * sl, v)
        tr.add(x, t)


def bell(midi, dur, vel):
    n = int((dur + 1.2) * SR); t = np.arange(n) / SR
    f = 440 * 2 ** ((midi - 69) / 12)
    y = np.sin(2 * np.pi * f * t + 1.4 * np.sin(2 * np.pi * f * 3.5 * t) * np.exp(-t * 3)) * np.exp(-t * 2.2)
    y += 0.3 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t * 4)
    return E.fade(y.astype(np.float32), 20, 2000) * vel * 0.5


def chords_play(song, bar, deg, q, inst, track, rhythm, vel=0.7, center=60, steps=16):
    """rhythm: Text mit X/x Anschlägen und - Halten (für Keys/Orgel/Pads)"""
    notes = voicing(song, deg, q, center)
    sl = song.bar / steps
    tr = song.T(track)
    i = 0
    while i < len(rhythm):
        if rhythm[i] in "Xx":
            j = i + 1
            while j < len(rhythm) and rhythm[j] == "-":
                j += 1
            d = (j - i) * sl * 0.95
            t = song.step_time(bar, i * 16 / steps) + song.hum(5)
            v = vel * (1 if rhythm[i] == "X" else 0.8)
            for k, m in enumerate(notes):
                if inst == "rhodes":
                    x = E.rhodes_note(m, d, v * 0.85, song.rng)
                elif inst == "organ":
                    x = E.organ(m, d, v * 0.7)
                elif inst == "pad":
                    x = E.supersaw(m, d, v * 0.5, cutoff=1800, voices=5, detune=0.15, a=0.25, r=0.6)
                elif inst == "pluck":
                    x = E.pluck(m, d, v * 0.6)
                tr.add(x, t + k * 0.008 * (inst == "rhodes"))
            i = j
        else:
            i += 1
