"""Abmischung: Amp-Simulation für Gitarrenspuren, Bus-Bearbeitung, Hall/Delay-Sends, Mastering."""
import numpy as np
import engine as E
from engine import SR

# Kanal-Einstellungen je Spur-Präfix: (Gain, EQ-Kette, Kompressor(thr,ratio) oder None, Hall-Send, Delay-Send)
DEFAULT = {
    "drums": (1.0, [("hp", 30), ("ls", 70, 0.8, 3.5), ("peak", 420, 1.0, -3), ("peak", 4500, 0.8, 1.0), ("hs", 9000, 0.7, -2.5)], (-20, 3), 0.10, 0),
    "drums2": (1.0, [("hp", 32)], None, 0.06, 0),
    "bass": (0.95, [("hp", 32), ("ls", 85, 0.8, 4.5), ("peak", 250, 1.0, -2), ("peak", 900, 1.0, 2), ("lp", 5000)], (-22, 4), 0.0, 0),
    "808": (0.9, [("hp", 26), ("lp", 4000)], (-14, 3), 0.0, 0),
    "keys": (0.65, [("hp", 120), ("peak", 300, 0.8, -2), ("hs", 7000, 0.7, -1)], (-20, 2.5), 0.22, 0.0),
    "organ": (0.5, [("hp", 150), ("lp", 7000)], (-20, 2), 0.18, 0),
    "pad": (0.45, [("hp", 180)], None, 0.3, 0),
    "lead": (0.7, [("hp", 200)], (-18, 3), 0.18, 0.18),
    "syn": (0.55, [("hp", 160)], (-20, 2), 0.2, 0.15),
    "vinyl": (1.0, [], None, 0.0, 0),
    "fx": (0.7, [("hp", 100)], None, 0.25, 0),
}


TARGET = {"drums": -16.5, "drums2": -20.0, "bass": -18.5, "808": -16.5, "gtr": -22.0, "cln": -24.0, "lead": -21.0,
          "lead_hook": -24.5, "keys": -21.0, "organ": -24.0, "pad": -25.0, "syn": -22.5, "vinyl": None, "fx": -24.0}


def active_rms(x):
    m = x.mean(1) if x.ndim == 2 else x
    w = int(0.05 * SR)
    k = len(m) // w
    if k == 0:
        return -120.0
    fr = (m[: k * w].reshape(k, w) ** 2).mean(1)
    db = 10 * np.log10(fr + 1e-12)
    act = fr[db > db.max() - 30]
    return 10 * np.log10(act.mean() + 1e-12)


def stage(x, key, targets):
    t = targets.get(key)
    if t is None:
        return x
    a = active_rms(x)
    if a < -100:
        return x
    return x * 10 ** ((t - a) / 20)


def process(song, style_mix=None, rev=(1.5, 0.015, 6500), amp_kind="punk", lead_amp="hirock", drum_color=None,
            lofi=False, target=-13.0, gtr_gain=0.8, width=0.85, stems=None, levels=None):
    """Gibt fertigen Stereo-Mix zurück"""
    tg = dict(TARGET)
    if levels:
        tg.update(levels)
    cfg = dict(DEFAULT)
    if style_mix:
        cfg.update(style_mix)
    n = song.n
    out = np.zeros((n, 2), np.float32)
    send_r = np.zeros((n, 2), np.float32)
    send_d = np.zeros((n, 2), np.float32)
    kick_env = None
    for name, tr in song.tr.items():
        x = tr.buf
        if name.endswith(":di"):
            base = name[:-3]
            mono = x[:, 0] + x[:, 1]
            kind = lead_amp if base.startswith("lead") else (amp_kind if not base.startswith("cln") else "jangle")
            if base.endswith("~"):
                kind = base.split("~")[0].split("_")[-1]
            y = E.amp(mono, kind)
            if base.startswith("lead"):
                y = E.comp(y, -20, 3)
                st = stage(E.stereo(y, 0.0), "lead_hook" if base.startswith("lead_hook") else "lead", tg)
                out += st
                if stems is not None: stems[name] = st
                send_r += st * 0.22
                send_d += st * 0.25
                continue
            pan = -width if base.endswith("L") else (width if base.endswith("R") else 0.0)
            st = stage(E.stereo(y, pan), "cln" if base.startswith("cln") else "gtr", tg)
            out += st
            if stems is not None: stems[name] = st
            send_r += st * (0.16 if base.startswith("cln") else 0.06)
            if base.startswith("cln"):
                send_d += st * 0.18
            continue
        key = name.split("_")[0]
        g, chain, cp, rs, ds = cfg.get(key, cfg.get("fx"))
        y = x
        if key in ("drums",) and drum_color:
            y = drum_color(y)
        if chain:
            y = E.eq(y, *chain)
        if cp:
            y = E.comp(y, cp[0], cp[1], att=0.004 if key == "drums" else 0.01, rel=0.1)
        if key == "drums":
            # Parallel-Kompression für Druck
            sq = E.comp(E.eq(y, ("hp", 50)), -34, 8, att=0.002, rel=0.08, makeup=10)
            y = y + E.sat(sq, 1.5) * 0.28
        y = stage(y, key, tg) if tg.get(key) is not None else y * g
        out += y
        if stems is not None: stems[name] = y
        send_r += y * rs
        send_d += y * ds
    vin = song.tr["vinyl"].buf if "vinyl" in song.tr else 0
    nzm = np.nonzero(np.abs(out - vin).max(1) > 1e-4)[0]
    end_mus = min(len(out), (nzm[-1] + int(2.0 * SR)) if len(nzm) else len(out))
    out += E.reverb(send_r, *rev)
    if np.abs(send_d).max() > 0:
        out += E.delay(send_d, song.beat * 0.75, 0.35, 1.0, 3500)
    if lofi:
        out = E.tape(out)
    # leiser Bus-Kleber
    out = E.comp(out, -12, 1.8, att=0.01, rel=0.2, knee=10)
    # Ende auf Spielende kürzen (Stille weg, sanft ausblenden)
    nz = np.nonzero(np.abs(out).max(1) > 1e-4)[0]
    end = min(end_mus, (nz[-1] + 1) if len(nz) else len(out))
    out = E.fade(out[:end], 0, int(0.6 * SR))
    y, lufs = E.master(out, target)
    return y, lufs
