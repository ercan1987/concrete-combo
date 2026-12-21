"""Concrete Combo – Musik-Engine.

Echte Instrumente (CC0): Karoryfer Unruly Drums, Growlybass, Emilyguitar, jRhodes3d.
Dazu Synth-Instrumente (808, Trap-Hats, Orgel, Pads), Gitarren-Amp-Simulation,
Hall, Bus-Kompression und Mastering. Alles in Stereo, 44,1 kHz.
"""
import os, functools, random
import numpy as np
import soundfile as sf
from scipy import signal

SR = 44100
SAM = os.environ.get("CC_SAMPLES", "/home/claude/samples")
CACHE = os.path.join(SAM, "_cache")
os.makedirs(CACHE, exist_ok=True)

NOTE = {"c": 0, "db": 1, "d": 2, "eb": 3, "e": 4, "f": 5, "gb": 6, "g": 7, "ab": 8, "a": 9, "bb": 10, "b": 11}


def nname(s):
    """'e2' -> 40, 'gb3' -> 54 (wissenschaftliche Notation, c4 = 60)"""
    return NOTE[s[:-1]] + 12 * (int(s[-1]) + 1)


def load(path):
    x, sr = sf.read(path, dtype="float32", always_2d=True)
    if sr != SR:
        x = signal.resample_poly(x, SR, sr, axis=0).astype(np.float32)
    return x


def stereo(x, pan=0.0):
    """Mono -> Stereo mit Equal-Power-Panning (-1 links … +1 rechts)"""
    if x.ndim == 2 and x.shape[1] == 2:
        return x
    m = x[:, 0] if x.ndim == 2 else x
    a = (pan + 1) * np.pi / 4
    return np.stack([m * np.cos(a), m * np.sin(a)], 1).astype(np.float32) * 1.4142


def repitch(x, semis):
    if abs(semis) < 1e-4:
        return x
    r = 2 ** (semis / 12.0)
    n = int(len(x) / r)
    t = np.arange(n) * r
    if x.ndim == 1:
        return np.interp(t, np.arange(len(x)), x).astype(np.float32)
    return np.stack([np.interp(t, np.arange(len(x)), x[:, c]) for c in range(x.shape[1])], 1).astype(np.float32)


def fade(x, n_in=0, n_out=0):
    x = x.copy()
    if n_in:
        x[:n_in] *= np.linspace(0, 1, n_in)[:, None] if x.ndim == 2 else np.linspace(0, 1, n_in)
    if n_out:
        n_out = min(n_out, len(x))
        w = np.linspace(1, 0, n_out) ** 2
        x[-n_out:] *= w[:, None] if x.ndim == 2 else w
    return x


# ---------------------------------------------------------------- Filter-Helfer
def _sos(kind, f, q=0.707, gain=0.0, order=2):
    f = min(f, SR * 0.45)
    if kind in ("lp", "hp"):
        return signal.butter(order, f, btype="low" if kind == "lp" else "high", fs=SR, output="sos")
    if kind == "bp":
        bw = f / q
        return signal.butter(order, [max(20, f - bw / 2), min(SR * 0.45, f + bw / 2)], btype="band", fs=SR, output="sos")
    # RBJ-Biquads: peak / lowshelf / highshelf
    A = 10 ** (gain / 40)
    w = 2 * np.pi * f / SR
    al = np.sin(w) / (2 * q)
    c = np.cos(w)
    if kind == "peak":
        b = [1 + al * A, -2 * c, 1 - al * A]; a = [1 + al / A, -2 * c, 1 - al / A]
    elif kind == "ls":
        s = 2 * np.sqrt(A) * al
        b = [A * ((A + 1) - (A - 1) * c + s), 2 * A * ((A - 1) - (A + 1) * c), A * ((A + 1) - (A - 1) * c - s)]
        a = [(A + 1) + (A - 1) * c + s, -2 * ((A - 1) + (A + 1) * c), (A + 1) + (A - 1) * c - s]
    else:  # hs
        s = 2 * np.sqrt(A) * al
        b = [A * ((A + 1) + (A - 1) * c + s), -2 * A * ((A - 1) + (A + 1) * c), A * ((A + 1) + (A - 1) * c - s)]
        a = [(A + 1) - (A - 1) * c + s, 2 * ((A - 1) - (A + 1) * c), (A + 1) - (A - 1) * c - s]
    b = np.array(b) / a[0]; a = np.array(a) / a[0]
    return np.concatenate([b, a])[None, :]


def eq(x, *bands):
    """bands: ('hp',80), ('lp',9000), ('peak',2500,1.2,+3), ('ls',100,0.7,+2), ('hs',8000,0.7,+2)"""
    for bd in bands:
        k = bd[0]
        if k in ("hp", "lp"):
            sos = _sos(k, bd[1], order=bd[2] if len(bd) > 2 else 2)
        elif k == "bp":
            sos = _sos(k, bd[1], q=bd[2])
        else:
            sos = _sos(k, bd[1], bd[2], bd[3])
        x = signal.sosfilt(sos, x, axis=0).astype(np.float32)
    return x


def comp(x, thr=-18, ratio=4, att=0.005, rel=0.12, makeup=0.0, knee=6, sidechain=None):
    """Feed-forward-Kompressor (RMS-Detektor), Stereo-gekoppelt"""
    sc = x if sidechain is None else sidechain
    m = np.abs(sc).max(1) if sc.ndim == 2 else np.abs(sc)
    # Hüllkurve per Ein-Pol-Filter (Attack/Release getrennt, vektorisiert über Block-Hilfe)
    env = _env(m, att, rel)
    db = 20 * np.log10(env + 1e-9)
    over = db - thr
    gr = np.where(over <= -knee / 2, 0.0, np.where(over >= knee / 2, over * (1 - 1 / ratio), (1 - 1 / ratio) * (over + knee / 2) ** 2 / (2 * knee)))
    g = 10 ** ((-gr + makeup) / 20)
    return (x * (g[:, None] if x.ndim == 2 else g)).astype(np.float32)


def _env(m, att, rel):
    # schnelle Näherung: Peak-Hold über Attack, dann exponentielles Release
    a = np.exp(-1 / (att * SR)); r = np.exp(-1 / (rel * SR))
    # zweistufig: erst Release-Glättung rückwärts nicht nötig – nutze lfilter auf max-Filter
    k = max(1, int(att * SR))
    mx = _maxfilt(m, k)
    y = signal.lfilter([1 - r], [1, -r], mx)
    return np.maximum(y, signal.lfilter([1 - a], [1, -a], mx))


def _maxfilt(m, k):
    if k <= 1:
        return m
    from scipy.ndimage import maximum_filter1d
    return maximum_filter1d(m, k)


def limit(x, ceiling=0.95, la_ms=5, rel_ms=60):
    """Look-ahead-Limiter: Verstärkung ist überall garantiert <= nötige Absenkung"""
    from scipy.ndimage import maximum_filter1d, uniform_filter1d
    pk = np.abs(x).max(1) if x.ndim == 2 else np.abs(x)
    need = np.maximum(1.0, pk / ceiling)
    w = int(rel_ms * SR / 1000) | 1
    g = 1 / maximum_filter1d(need, w)
    g = uniform_filter1d(g, w)
    y = x * (g[:, None] if x.ndim == 2 else g)
    return np.clip(y, -ceiling, ceiling).astype(np.float32)


def sat(x, drive=1.0, asym=0.0):
    """weiche Sättigung (Röhre/Band)"""
    y = np.tanh(drive * x + asym) - np.tanh(asym)
    return (y / max(1e-6, np.tanh(drive))).astype(np.float32)


# ---------------------------------------------------------------- Hall
@functools.lru_cache(maxsize=8)
def _ir(decay=1.6, predelay=0.012, bright=6500, size=1.0, seed=3):
    """synthetische Stereo-Hall-Impulsantwort (dichte, dekorrelierte, frequenzabhängig abklingende Fahne)"""
    rng = np.random.default_rng(seed)
    n = int(SR * decay * 1.6)
    t = np.arange(n) / SR
    out = []
    for ch in range(2):
        nz = rng.standard_normal(n).astype(np.float32)
        lo = eq(nz, ("lp", 900)); mid = eq(nz, ("bp", 2500, 0.6)); hi = eq(nz, ("hp", 4000))
        env = lambda d: np.exp(-6.9 * t / d)
        y = lo * env(decay * 1.15) + mid * env(decay * 0.85) * 0.8 + hi * env(decay * 0.45) * 0.5
        # frühe Reflexionen
        for k in range(10):
            p = int(SR * (0.004 + rng.random() * 0.035 * size))
            y[p] += (rng.random() - 0.5) * 2.2 * (1 - k / 12)
        y = eq(y, ("lp", bright), ("hp", 180))
        pd = int(predelay * SR)
        y = np.concatenate([np.zeros(pd, np.float32), y])
        # Einschwingen weich
        y[:pd + 200] *= np.linspace(0, 1, pd + 200)
        out.append(y)
    ir = np.stack(out, 1)
    return (ir / np.sqrt((ir ** 2).sum() / 2)).astype(np.float32)


def reverb(x, decay=1.6, predelay=0.012, bright=6500, size=1.0):
    ir = _ir(decay, predelay, bright, size)
    x = stereo(x)
    y = np.stack([signal.oaconvolve(x[:, c], ir[:, c])[: len(x)] for c in range(2)], 1)
    return y.astype(np.float32)


def delay(x, t, fb=0.3, mix=0.25, lp=4000, pingpong=True):
    x = stereo(x)
    d = int(t * SR)
    y = np.zeros_like(x)
    tap = x.copy()
    g = mix
    for k in range(1, 6):
        tap = eq(tap, ("lp", lp))
        sh = np.zeros_like(x)
        sh[d * k:] = tap[: len(x) - d * k] if d * k < len(x) else 0
        if pingpong and k % 2:
            sh = sh[:, ::-1]
        y += sh * g
        g *= fb
    return y


def widen(x, amt=0.3):
    x = stereo(x)
    m = (x[:, 0] + x[:, 1]) / 2; s = (x[:, 0] - x[:, 1]) / 2 * (1 + amt)
    return np.stack([m + s, m - s], 1)


def haas(x, ms=12, pan=0.0):
    """Mono-Quelle breit machen: eine Seite minimal verzögert"""
    m = x[:, 0] if x.ndim == 2 else x
    d = int(ms * SR / 1000)
    l = m; r = np.concatenate([np.zeros(d, np.float32), m[:-d]])
    return np.stack([l, r], 1).astype(np.float32)


# ---------------------------------------------------------------- Drums (Unruly Drums, CC0)
UD = os.path.join(SAM, "karoryfer.unruly-drums/Samples")

# Teil -> (Ordner, Artikulation, Mikrofone [(Unterordner, Gain, Pan oder 'L'/'R')])
DRUM_DEF = {
    "kick": ("k20", "kick_clean", [("in", 0.85, 0), ("out", 0.7, 0)]),
    "kickd": ("k20", "kick_dirty", [("in", 0.85, 0), ("out", 0.7, 0)]),
    "snare": ("s14", "s14_center", [("top", 1.0, 0), ("btm:s14_b_center", 0.32, 0), ("ohl", 0.55, "L"), ("ohr", 0.55, "R")]),
    "rim": ("s14", "s14_rimshot", [("top", 1.0, 0), ("btm:s14_b_rimshot", 0.3, 0), ("ohl", 0.55, "L"), ("ohr", 0.55, "R")]),
    "hh": ("h14", "hh_closed_tip", [("cl", 0.75, 0.35), ("ohl", 0.45, "L"), ("ohr", 0.45, "R")]),
    "hhh": ("h14", "hh_half_tip", [("cl", 0.75, 0.35), ("ohl", 0.45, "L"), ("ohr", 0.45, "R")]),
    "hho": ("h14", "hh_open_tip", [("cl", 0.7, 0.35), ("ohl", 0.45, "L"), ("ohr", 0.45, "R")]),
    "hhf": ("h14", "hh_footchik", [("cl", 0.75, 0.35), ("ohl", 0.45, "L"), ("ohr", 0.45, "R")]),
    "crash": ("c16", "cr_bow", [("cl", 0.7, 0), ("oh", 0.6, 0)]),
    "crashe": ("c16", "cr_edge", [("cl", 0.7, 0), ("oh", 0.6, 0)]),
    "ride": ("r20", "ride_bow", [("cl", 0.7, 0), ("oh", 0.5, 0)]),
    "bell": ("r20", "ride_bell", [("cl", 0.7, 0), ("oh", 0.5, 0)]),
    "tom1": ("s13", "s13_tom_clean", [("top", 0.9, 0), ("ohl", 0.5, "L"), ("ohr", 0.5, "R")]),
    "tom2": ("s22", "s22_tom_clean", [("top", 0.9, 0), ("ohl", 0.5, "L"), ("ohr", 0.5, "R")]),
}


def _layers(folder, art, mic):
    d = os.path.join(UD, folder, mic)
    out = {}
    if not os.path.isdir(d):
        return out
    for rr in sorted(os.listdir(d)):
        for f in os.listdir(os.path.join(d, rr)):
            if f.startswith(art + "_vl") and f.endswith(".flac"):
                vl = int(f[len(art) + 3:].split("_")[0])
                out.setdefault(vl, []).append(os.path.join(d, rr, f))
    return out


@functools.lru_cache(maxsize=None)
def drum_set(part):
    """Liefert Liste von Velocity-Layern, je Layer Liste von Stereo-Round-Robins"""
    cp = os.path.join(CACHE, "drum_%s.npz" % part)
    if os.path.exists(cp):
        z = np.load(cp, allow_pickle=True)
        return z["layers"].tolist()
    folder, art, mics = DRUM_DEF[part]
    main = None
    per = []
    for mic, gain, pan in mics:
        a = art
        if ":" in mic:
            mic, a = mic.split(":")
        L = _layers(folder, a, mic)
        per.append((L, gain, pan))
        if main is None:
            main = L
    nv = len(main)
    layers = []
    for vi in range(1, nv + 1):
        rrs = []
        for ri in range(len(main[vi])):
            acc = None
            for L, gain, pan in per:
                if not L:
                    continue
                # gleiche relative Velocity-Stufe wählen
                lv = max(1, min(len(L), round(vi * len(L) / nv)))
                files = sorted(L[lv])
                x = load(files[ri % len(files)])[:, 0] * gain
                if pan == "L":
                    s = np.stack([x, x * 0.0], 1)
                elif pan == "R":
                    s = np.stack([x * 0.0, x], 1)
                else:
                    s = stereo(x, pan) * 0.7071
                if acc is None:
                    acc = s
                else:
                    n = max(len(acc), len(s))
                    acc = np.pad(acc, ((0, n - len(acc)), (0, 0))) + np.pad(s, ((0, n - len(s)), (0, 0)))
            # Stille am Ende abschneiden
            e = np.nonzero(np.abs(acc).max(1) > 1e-4)[0]
            acc = acc[: (e[-1] + 1 if len(e) else 1)]
            rrs.append(fade(acc, 0, 400).astype(np.float32))
        layers.append(rrs)
    np.savez(cp, layers=np.array(layers, dtype=object))
    return layers


class Rng:
    def __init__(self, seed):
        self.r = random.Random(seed)


def drum_hit(part, vel, rng, tune=0.0, length=None):
    layers = drum_set(part)
    v = max(0.0, min(1.0, vel + rng.uniform(-0.04, 0.04)))
    li = min(len(layers) - 1, int(v * len(layers)))
    rrs = layers[li]
    x = rrs[rng.randrange(len(rrs))]
    # Pegel innerhalb des Layers feinstufen
    x = x * (0.75 + 0.35 * (v * len(layers) - li))
    if tune:
        x = repitch(x, tune)
    if length is not None:
        n = int(length * SR)
        if n < len(x):
            x = fade(x[:n], 0, min(n, 1500))
    return x


# ---------------------------------------------------------------- Bass (Growlybass, CC0)
GB = os.path.join(SAM, "karoryfer.growlybass")


@functools.lru_cache(maxsize=None)
def bass_bank(kind="sustain"):
    """{midi: {dyn: [rr...]}} – Dateinamen liegen eine Oktave höher als der echte Ton"""
    d = os.path.join(GB, kind)
    bank = {}
    for f in sorted(os.listdir(d)):
        if not f.endswith(".wav"):
            continue
        p = f[:-4].split("_")
        midi = nname(p[0]) - 12
        dyn = p[1] if kind == "sustain" else "f"
        bank.setdefault(midi, {}).setdefault(dyn, []).append(os.path.join(d, f))
    return bank


@functools.lru_cache(maxsize=4096)
def _ld(path):
    return load(path)[:, 0]


def bass_note(midi, dur, vel, rng, staccato=False):
    bank = bass_bank("staccato" if staccato else "sustain")
    keys = sorted(bank)
    k = min(keys, key=lambda m: abs(m - midi) + (0.3 if m < midi else 0))
    dyns = bank[k]
    order = [d for d in ("p", "f", "ff") if d in dyns] or list(dyns)
    di = min(len(order) - 1, int(vel * len(order) * 0.999))
    files = dyns[order[di]]
    x = _ld(files[rng.randrange(len(files))])
    x = repitch(x, midi - k)
    n = int(dur * SR)
    rel = int(0.04 * SR)
    x = x[: n + rel] if len(x) > n + rel else np.pad(x, (0, n + rel - len(x)))
    x = fade(x, 30, rel)
    return x * (0.55 + 0.45 * vel)


# ---------------------------------------------------------------- Gitarre (Emilyguitar, CC0) + Amp
EG = os.path.join(SAM, "karoryfer.emilyguitar")


@functools.lru_cache(maxsize=None)
def gtr_bank():
    d = os.path.join(EG, "notes")
    bank = {}
    for f in sorted(os.listdir(d)):
        if f.endswith(".wav"):
            p = f[:-4].split("_")
            bank.setdefault(nname(p[0]), {}).setdefault(p[1], []).append(os.path.join(d, f))
    return bank


def pitch_curve(x, semis_fn):
    """Tonhöhe zeitabhängig verbiegen (semis_fn: Zeit-Array -> Halbtöne)"""
    n = len(x)
    t = np.arange(n) / SR
    rate = 2 ** (semis_fn(t) / 12.0)
    pos = np.cumsum(rate) - rate[0]
    m = pos < n - 1
    return np.interp(pos[m], np.arange(n), x).astype(np.float32)


def gtr_note(midi, dur, vel, rng, mute=0.0, bend=0.0, vib=0.0):
    """einzelner Gitarrenton (DI). mute: 0 = offen … 1 = stark abgedämpft (Palm Mute).
    bend: Start so viele Halbtöne tiefer, hochziehen in 90 ms. vib: Vibrato-Tiefe in Halbtönen (setzt nach 150 ms ein)"""
    bank = gtr_bank()
    keys = sorted(bank)
    k = min(keys, key=lambda m: abs(m - midi))
    dyns = bank[k]
    order = [d for d in ("p", "mp", "mf", "f") if d in dyns]
    di = min(len(order) - 1, int(vel * len(order) * 0.999))
    files = dyns[order[di]]
    x = _ld(files[rng.randrange(len(files))])
    x = repitch(x, midi - k)
    if bend or vib:
        bt, vr = 0.09, 5.6 + rng.uniform(-0.4, 0.4)
        x = pitch_curve(x, lambda t: -bend * np.clip(1 - t / bt, 0, 1) ** 1.5
                        + vib * np.clip((t - 0.15) / 0.2, 0, 1) * np.sin(2 * np.pi * vr * t))
    n = int(dur * SR)
    rel = int((0.012 if mute > 0.3 else 0.05) * SR)
    x = x[: n + rel] if len(x) > n + rel else np.pad(x, (0, n + rel - len(x)))
    if mute > 0:
        # Palm Mute: schnelles Abklingen + weniger Obertöne
        t = np.arange(len(x)) / SR
        x = x * np.exp(-t * (6 + 30 * mute))
        x = eq(x, ("lp", 3200 - 2200 * mute))
    return fade(x, 20, rel)


def gtr_chord(notes, dur, vel, rng, mute=0.0, strum=0.006, up=False):
    ns = list(notes)[::-1] if up else list(notes)
    parts = []
    for i, m in enumerate(ns):
        off = int((i * strum + rng.uniform(0, 0.002)) * SR)
        x = gtr_note(m, dur - off / SR, vel * (0.92 + rng.uniform(0, 0.1)), rng, mute)
        parts.append((off, x))
    n = max(o + len(x) for o, x in parts)
    y = np.zeros(n, np.float32)
    for o, x in parts:
        y[o:o + len(x)] += x
    return y / np.sqrt(len(ns)) * 1.1


AMPS = {
    #           gain  pre-hp  mid      cab-lp  presence  asym
    "crunch":   (6.0,  110,   (800, 1.0, 2),   5200, (2600, 1.4, 3), 0.15),
    "punk":     (16.0, 120,   (700, 0.8, 3),   5600, (2400, 1.2, 4), 0.25),
    "hirock":   (22.0, 100,   (650, 0.8, 2),   5800, (2800, 1.1, 4), 0.2),
    "fuzz":     (40.0, 90,    (900, 0.7, 4),   4600, (2000, 1.0, 2), 0.45),
    "clean":    (1.4,  80,    (500, 0.8, -1),  7500, (3000, 1.0, 2), 0.05),
    "jangle":   (2.4,  90,    (450, 0.8, -2),  8000, (3400, 1.0, 4), 0.08),
}


def amp(x, kind="punk"):
    g, hp, mid, lp, pres, asym = AMPS[kind]
    x = eq(x, ("hp", hp), ("peak", mid[0], mid[1], mid[2]))
    # 4-fach Oversampling gegen Aliasing
    u = signal.resample_poly(x, 4, 1).astype(np.float32)
    u = sat(u * g, 1.0, asym)
    if kind in ("punk", "hirock", "fuzz"):
        u = eq(u, ("hp", 60))
        u = sat(u * 2.2, 1.0, asym * 0.5)  # zweite Stufe
    x = signal.resample_poly(u, 1, 4).astype(np.float32)
    # Box-Simulation (4x12): Tiefen-Resonanz, Mittenloch, steiler Höhenabfall
    x = eq(x, ("hp", 75), ("peak", 110, 1.2, 2.5), ("peak", 400, 1.0, -3.5), ("peak", pres[0], pres[1], pres[2]),
           ("lp", lp, 4), ("peak", 6500, 2, -6))
    return x * 0.5


# ---------------------------------------------------------------- Rhodes (jRhodes3d, CC0)
RH = os.path.join(SAM, "jlearman.jRhodes3d/jRhodes3d-st")


@functools.lru_cache(maxsize=None)
def rhodes_bank():
    bank = {}
    for f in sorted(os.listdir(RH)):
        if f.endswith(".flac"):
            p = f.split("__")
            midi = int(p[0].split("_")[1])
            layer = int(p[1].split("_")[1].split("-")[0])
            bank.setdefault(midi, {})[layer] = os.path.join(RH, f)
    return bank


@functools.lru_cache(maxsize=1024)
def _lds(path):
    return load(path)


def rhodes_note(midi, dur, vel, rng):
    bank = rhodes_bank()
    k = min(bank, key=lambda m: abs(m - midi))
    lays = sorted(bank[k])
    li = lays[min(len(lays) - 1, int(vel * len(lays) * 0.999))]
    x = _lds(bank[k][li])
    x = repitch(x, midi - k)
    n = int(dur * SR); rel = int(0.35 * SR)
    x = x[: n + rel] if len(x) > n + rel else np.pad(x, ((0, n + rel - len(x)), (0, 0)))
    return fade(x, 30, rel) * (0.5 + 0.5 * vel)


# ---------------------------------------------------------------- Synth-Instrumente
def osc_saw(f, n, ph=0.0):
    """bandbegrenzter Sägezahn (PolyBLEP)"""
    t = (ph + np.cumsum(np.full(n, f / SR))) % 1.0
    dt = f / SR
    y = 2 * t - 1
    m1 = t < dt; tt = t[m1] / dt; y[m1] -= tt + tt - tt * tt - 1
    m2 = t > 1 - dt; tt = (t[m2] - 1) / dt; y[m2] -= tt * tt + tt + tt + 1
    return y.astype(np.float32)


def adsr(n, a=0.005, d=0.1, s=0.7, r=0.1, sus_n=None):
    sus_n = n if sus_n is None else sus_n
    A = int(a * SR); D = int(d * SR); R = int(r * SR)
    env = np.full(n, s, np.float32)
    env[:min(A, n)] = np.linspace(0, 1, A)[:min(A, n)]
    if A < n:
        e = min(A + D, n); env[A:e] = np.linspace(1, s, D)[: e - A]
    if sus_n < n:
        env[sus_n:] = env[sus_n - 1] * np.linspace(1, 0, n - sus_n) ** 2
    return env


def s808(midi, dur, vel, glide_from=None):
    n = int((dur + 0.15) * SR)
    f = 440 * 2 ** ((midi - 69) / 12)
    t = np.arange(n) / SR
    fr = np.full(n, f)
    fr *= 1 + 1.2 * np.exp(-t * 60)  # Punch
    if glide_from is not None:
        f0 = 440 * 2 ** ((glide_from - 69) / 12)
        g = np.clip(t / 0.06, 0, 1)
        fr = (f0 + (f - f0) * g) * (1 + 1.2 * np.exp(-t * 60))
    ph = np.cumsum(2 * np.pi * fr / SR)
    y = np.sin(ph) * np.exp(-t / max(0.3, dur * 1.2))
    y = sat(y * 2.2, 1.0, 0.1) * 0.8
    y = fade(y.astype(np.float32), 40, int(0.08 * SR))
    return y * vel


_HH_F = [205.3, 304.4, 369.6, 522.7, 540.0, 800.0]


def s_hat(dur, vel, rng, open_=False):
    n = int((0.5 if open_ else 0.09) * SR)
    t = np.arange(n) / SR
    y = sum(np.sign(np.sin(2 * np.pi * f * 1.7 * t + rng.random() * 6)) for f in _HH_F)
    y = y + np.random.default_rng(rng.randrange(1 << 30)).standard_normal(n) * 1.5
    y = eq(y.astype(np.float32), ("hp", 7000), ("peak", 10000, 1.5, 4))
    y *= np.exp(-t / (0.12 if open_ else 0.022))
    return (y * 0.13 * vel).astype(np.float32)


def s_clap(vel, rng):
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    nz = np.random.default_rng(rng.randrange(1 << 30)).standard_normal(n).astype(np.float32)
    env = np.zeros(n)
    for k, o in enumerate([0, 0.011, 0.022, 0.031]):
        i = int(o * SR); env[i:] += np.exp(-(t[: n - i]) / (0.008 if k < 3 else 0.11)) * (1 if k < 3 else 0.9)
    y = eq(nz * env.astype(np.float32), ("bp", 1300, 0.9), ("hs", 5000, 0.7, 3))
    return (y * 0.55 * vel).astype(np.float32)


def s_snap(vel, rng):
    n = int(0.12 * SR); t = np.arange(n) / SR
    nz = np.random.default_rng(rng.randrange(1 << 30)).standard_normal(n).astype(np.float32)
    y = eq(nz, ("bp", 2400, 1.5)) * np.exp(-t / 0.018)
    return (y * 0.7 * vel).astype(np.float32)


def organ(midi, dur, vel, draw=(8, 8, 6, 0, 3, 0, 0, 2, 0)):
    """Hammond-artige Zugriegel-Orgel mit Perkussion und Leslie-Schwebung"""
    n = int((dur + 0.06) * SR); t = np.arange(n) / SR
    f = 440 * 2 ** ((midi - 69) / 12)
    ratios = [0.5, 1.5, 1, 2, 3, 4, 5, 6, 8]
    y = np.zeros(n)
    for r, lv in zip(ratios, draw):
        if lv:
            y += lv / 8 * np.sin(2 * np.pi * f * r * t + r)
    y += 0.6 * np.sin(2 * np.pi * f * 3 * t) * np.exp(-t / 0.12)  # Perkussion
    y = sat(y.astype(np.float32) * 0.25, 1.5) * 0.6
    y = fade(y, 120, int(0.04 * SR))
    lfo = np.sin(2 * np.pi * 6.2 * t)
    l = y * (1 + 0.25 * lfo); r = y * (1 - 0.25 * lfo)
    return np.stack([l, r], 1).astype(np.float32) * vel


def supersaw(midi, dur, vel, cutoff=3000, voices=5, detune=0.12, a=0.01, r=0.25):
    n = int((dur + r) * SR)
    f = 440 * 2 ** ((midi - 69) / 12)
    L = np.zeros(n, np.float32); R = np.zeros(n, np.float32)
    for v in range(voices):
        dt = (v - (voices - 1) / 2) / max(1, voices - 1) * detune
        o = osc_saw(f * 2 ** (dt / 12), n, ph=v * 0.37)
        p = (v / max(1, voices - 1)) * 2 - 1
        L += o * (1 - p) * 0.5; R += o * (1 + p) * 0.5
    y = np.stack([L, R], 1) / voices
    y = eq(y, ("lp", cutoff, 2))
    env = adsr(n, a, 0.2, 0.75, r, int(dur * SR))
    return (y * env[:, None] * vel).astype(np.float32)


def pluck(midi, dur, vel, bright=4000):
    n = int((dur + 0.2) * SR); f = 440 * 2 ** ((midi - 69) / 12)
    y = osc_saw(f, n) * 0.5 + osc_saw(f * 1.005, n) * 0.5
    t = np.arange(n) / SR
    y = eq(y, ("lp", bright)) * np.exp(-t * 7)
    return fade(y.astype(np.float32), 20, 800) * vel


def vinyl(n, seed=5, amt=1.0):
    rng = np.random.default_rng(seed)
    hiss = eq(rng.standard_normal(n).astype(np.float32), ("bp", 3000, 0.5)) * 0.004
    pops = np.zeros(n, np.float32)
    idx = rng.integers(0, n, n // 3000)
    pops[idx] = rng.standard_normal(len(idx)) * 0.25
    pops = eq(pops, ("hp", 1200), ("lp", 7000))
    rumble = eq(rng.standard_normal(n).astype(np.float32), ("lp", 40)) * 0.01
    return stereo((hiss + pops + rumble) * amt)


def tape(x, wow=0.0015, flutter=0.0004, sat_amt=1.3, lp=11000):
    """Band-Effekt: Gleichlaufschwankung + Sättigung + Höhenverlust (für Lo-Fi)"""
    n = len(x); t = np.arange(n) / SR
    off = SR * (wow / (2 * np.pi * 0.55) * np.sin(2 * np.pi * 0.55 * t) + flutter / (2 * np.pi * 7.3) * np.sin(2 * np.pi * 7.3 * t))
    pos = np.arange(n) + off
    pos = np.clip(pos, 0, n - 1)
    y = np.stack([np.interp(pos, np.arange(n), x[:, c]) for c in range(2)], 1)
    return eq(sat(y.astype(np.float32), sat_amt), ("lp", lp))


# ---------------------------------------------------------------- Mixer
class Track:
    def __init__(self, n):
        self.buf = np.zeros((n, 2), np.float32)

    def add(self, x, t, gain=1.0, pan=None):
        i = int(round(t * SR))
        if i >= len(self.buf):
            return
        s = stereo(x, pan or 0.0) if (x.ndim == 1 or pan is not None) else x
        if x.ndim == 2 and pan is not None:
            # Stereo-Quelle verschieben (Balance)
            s = x * np.array([min(1, 1 - pan), min(1, 1 + pan)], np.float32)
        e = min(len(self.buf), i + len(s))
        if i < 0:
            s = s[-i:]; i = 0
        self.buf[i:e] += s[: e - i] * gain


def master(mix, target_lufs=-13.0, ceiling=0.93):
    import pyloudnorm as pyln
    x = eq(mix, ("hp", 28, 2), ("ls", 90, 0.7, 2.5), ("hs", 9000, 0.7, -2.0))
    x = comp(x, thr=-14, ratio=2.0, att=0.02, rel=0.25, knee=8)
    meter = pyln.Meter(SR)
    l = meter.integrated_loudness(x.astype(np.float64))
    x = x * 10 ** ((target_lufs - l) / 20)
    y = limit(x, ceiling)
    y = np.clip(y, -ceiling, ceiling)
    return y.astype(np.float32), meter.integrated_loudness(y.astype(np.float64))


def write_ogg(path, x, q=4):
    import subprocess, tempfile
    tmp = tempfile.mktemp(suffix=".wav")
    sf.write(tmp, x, SR, subtype="PCM_16")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", str(q), path], check=True)
    os.remove(tmp)
