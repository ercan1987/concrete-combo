"""Die 16 Jukebox-Tracks: Arrangements je Stil. Aufruf: python3 songs.py [index …]"""
import sys, os, time
import numpy as np
import engine as E
import compose as C
import mixdown as M
from engine import SR

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../godot/assets/music")


# ================================================================ Punk / Skate-Punk
def punk(title, bpm, root, mode, seed, fast=True):
    rng = E.Rng(seed).r
    maj = mode == "major"
    progs = ([[0, 7, 9, 5], [0, 5, 7, 5], [9, 5, 0, 7], [0, 4, 5, 7]] if maj else [[0, 8, 3, 10], [0, 10, 8, 10], [0, 5, 10, 3], [0, 3, 8, 10]])
    rng.shuffle(progs)
    pv, pc, pb = progs[0], progs[1], progs[2]
    plan = [("intro", 8), ("verse", 16), ("pre", 4), ("chorus", 16), ("verse", 16), ("pre", 4), ("chorus", 16),
            ("break", 8), ("solo", 8), ("chorus", 16), ("end", 2)]
    bars = sum(b for _, b in plan)
    s = C.Song(bpm, bars, root, seed)
    hook_motif = C.make_motif(rng, 16, 0.6, 2)
    hook = C.melody_line(s, [(d, "M" if maj else "m") for d in pc], "majpent" if maj else "pent", hook_motif, rng, center=71)
    solo_motif = C.make_motif(rng, 16, 0.75, 1 if bpm < 175 else 2)
    solo = C.melody_line(s, [(d, "M" if maj else "m") for d in pc * 2], "majpent" if maj else "pent", solo_motif, rng, center=74, leap=0.3)
    POLKA = {"k": "X...x...X...x...", "s": "..x...x...x...x.", "h": "x.x.x.x.x.x.x.x."}
    POLKA_R = {"k": "X...x...X...x...", "s": "..X...X...X...X.", "y": "x.x.x.x.x.x.x.x."}
    ROCK = {"k": "X.....x.X.x.....", "s": "....X.......X...", "h": "x.x.x.x.x.x.x.x."}
    HALF = {"k": "X.....x...x.....", "s": "........X.......", "y": "x...x...x...x..."}
    bar = 0
    vcount = 0
    for sec, nb in plan:
        if sec == "verse":
            vcount += 1
        prog = {"intro": pc, "verse": pv, "pre": pb, "chorus": pc, "break": pv, "solo": pc, "end": [0]}[sec]
        for b in range(nb):
            deg = prog[(b if sec != "pre" else b) % len(prog)]
            nxt = prog[(b + 1) % len(prog)]
            last = b == nb - 1
            # ---- Drums
            if sec == "intro":
                if b < 4:
                    C.drums(s, bar, {"k": "X.......X.......", "h": "x.x.x.x.x.x.x.x." if b >= 2 else "x...x...x...x..."})
                    if b == 3:
                        C.fill(s, bar, "snare", 8)
                else:
                    C.drums(s, bar, POLKA_R if fast else ROCK)
                    if b == 4:
                        C.crash(s, bar)
            elif sec == "verse":
                stop = vcount == 2 and b < 4
                if stop:
                    C.drums(s, bar, {"k": "X.......X.......", "h": "..x...x...x...x."} if b % 2 else {"k": "X...............", "s": "................"})
                    if b % 2 == 0:
                        C.crash(s, bar, side="crashe")
                else:
                    C.drums(s, bar, (POLKA if fast else ROCK) if b % 8 != 7 else {"k": "X...x...X.......", "s": "..x...x...", "h": "x.x.x.x.x."})
                    if b % 8 == 0:
                        C.crash(s, bar, side="crash")
            elif sec == "pre":
                if b < nb - 1:
                    C.drums(s, bar, {"k": "X.x.X.x.X.x.X.x.", "s": "....X.......X...", "o": "x.x.x.x.x.x.x.x."})
                else:
                    C.drums(s, bar, {"k": "X...X...X...X...", "s": "o.o.x.x.x.xXxXXX"})
            elif sec in ("chorus", "solo"):
                C.drums(s, bar, POLKA_R if fast else {"k": "X.....x.X.x.....", "s": "....X.......X...", "y": "x.x.x.x.x.x.x.x."})
                if b % 4 == 0:
                    C.crash(s, bar)
            elif sec == "break":
                C.drums(s, bar, HALF)
                if b == 0:
                    C.crash(s, bar, side="crashe")
            elif sec == "end":
                if b == 0:
                    C.crash(s, bar, vel=1.0, side="crash"); C.crash(s, bar, vel=0.9, side="crashe", with_kick=False)
            if last and sec not in ("end",):
                C.fill(s, bar, rng.choice(["toms", "mix", "snare"]), 8 if sec in ("pre", "verse", "break") else 12)
            # ---- Bass
            if sec == "end":
                if b == 0:
                    C.bass(s, bar, deg, "r---------------")
            elif sec == "intro" and b < 4:
                C.bass(s, bar, deg, "r-------r-------" if b >= 2 else "................", nxt)
            elif sec == "break":
                C.bass(s, bar, deg, "r-----r---r-----", nxt)
            else:
                C.bass(s, bar, deg, ("r-r-r-r-r-r-r-a-" if last or b % 4 == 3 else "r-r-r-r-r-r-r-r-") if fast else "r-r-r-r-r-r-5-a-", nxt)
            # ---- Gitarren (doppelt, links/rechts)
            for side in "LR":
                tk = "gtr" + side
                v = 0.9
                if sec == "end":
                    if b == 0:
                        C.guitar(s, bar, deg, "X---------------", track=tk, vel=1.0)
                elif sec == "intro":
                    if b < 2 and side == "L":
                        C.guitar(s, bar, deg, "X-------X-------", track=tk, vel=0.8)
                    elif b >= 2:
                        C.guitar(s, bar, deg, "X-x-x-x-X-x-x-x-" if b >= 4 else "m.m.m.m.m.m.m.m.", track=tk, vel=v)
                elif sec == "verse":
                    if vcount == 2 and b < 4:
                        C.guitar(s, bar, deg, "X---------------" if b % 2 == 0 else "........m.m.m.mm", track=tk, vel=v)
                    else:
                        C.guitar(s, bar, deg, "m.m.m.m.m.m.m.mm" if b % 2 else "m.m.m.m.m.m.X-x-", track=tk, vel=v)
                elif sec == "pre":
                    C.guitar(s, bar, deg, "X---x---X---x-x-", track=tk, vel=v)
                elif sec in ("chorus", "solo"):
                    C.guitar(s, bar, deg, "X-x-x-x-X-x-x-x-", track=tk, vel=v)
                elif sec == "break":
                    C.guitar(s, bar, deg, "mmm.mmm.mm.mX---" if b % 2 else "X-----m.m.m.X---", track=tk, vel=v, mute_amt=0.9)
            bar += 1
    # ---- Hook (zweite Gitarre, hoch) in Intro ab Takt 5 und Refrains
    b0 = 0
    for sec, nb in plan:
        if sec in ("intro", "chorus"):
            start = b0 + (4 if sec == "intro" else 8)
            reps = 1
            if sec == "chorus" and b0 + nb >= sum(n for _, n in plan) - 2:
                start, reps = b0, 3
            for r in range(reps):
                C.play_line(s, hook, start + r * 4, "gtr", "lead_hook:di", vel=0.75)
        if sec == "solo":
            C.play_line(s, solo, b0, "gtr", "lead:di", vel=0.85)
        b0 += nb
    return s, dict(amp_kind="punk", lead_amp="hirock", rev=(1.2, 0.01, 6000))


# ================================================================ Hard Rock
def hardrock(title, bpm, root, mode, seed):
    rng = E.Rng(seed).r
    s = C.Song(bpm, 64, root, seed)
    # Riff in Moll-Pentatonik: (Schritt, Halbton, Länge, mute)
    riffs = [
        [(0, 0, 2, .8), (2, 0, 2, .8), (4, 3, 2, 0), (6, 0, 2, .8), (8, 5, 2, 0), (10, 0, 2, .8), (12, 3, 2, 0), (14, 2, 2, 0)],
        [(0, 0, 3, .7), (3, 0, 1, .8), (4, 7, 2, 0), (6, 0, 2, .8), (8, 10, 2, 0), (10, 7, 2, 0), (12, 5, 2, 0), (14, 3, 2, 0)],
        [(0, 0, 2, .8), (2, 12, 2, 0), (4, 0, 2, .8), (6, 10, 2, 0), (8, 0, 2, .8), (10, 7, 2, 0), (12, 5, 2, 0), (14, 3, 1, 0), (15, 2, 1, 0)],
    ]
    rf = riffs[seed % 3]
    pc = [[0, 8, 3, 10], [0, 3, 10, 5], [8, 10, 0, 0]][seed % 3]
    plan = [("intro", 4), ("riff", 8), ("verse", 8), ("chorus", 8), ("riff", 4), ("verse", 8), ("chorus", 8), ("solo", 8), ("chorus", 8), ("end", 2)]
    ROCK = {"k": "X.....x.X.x.....", "s": "....X.......X...", "h": "x.x.x.x.x.x.x.x."}
    CHO = {"k": "X.....x.X.x...x.", "s": "....X.......X...", "y": "x.x.x.x.x.x.x.x."}
    solo = C.melody_line(s, [(d, "m") for d in pc * 2], "pent", C.make_motif(rng, 16, 0.8, 1), rng, center=74, leap=0.3)
    bar = 0
    for sec, nb in plan:
        for b in range(nb):
            last = b == nb - 1
            if sec in ("intro", "riff", "verse"):
                if sec == "intro":
                    for side in ("L",):
                        C.riff(s, bar, rf, track="gtr" + side, vel=0.9, base=root)
                    if b >= 2:
                        C.drums(s, bar, {"h": "x.x.x.x.x.x.x.x.", "k": "X.......X......."})
                else:
                    for side in "LR":
                        C.riff(s, bar, rf, track="gtr" + side, vel=0.9, base=root)
                    C.drums(s, bar, ROCK)
                    deg = 0
                    C.bass(s, bar, 0, "r-r-.-r-5-r-.-r-" if sec == "riff" else "r-r-r-r-r-r-r-r-")
                if sec == "riff" and b == 0:
                    C.crash(s, bar)
            elif sec in ("chorus", "solo"):
                deg = pc[b % 4]
                for side in "LR":
                    C.guitar(s, bar, deg, "X-------X---x-x-" if b % 2 == 0 else "X-------x-x-X---", track="gtr" + side, vel=0.95, amp="hirock")
                C.drums(s, bar, CHO)
                C.bass(s, bar, deg, "r-r-r-r-r-r-r-a-", pc[(b + 1) % 4])
                if b % 4 == 0:
                    C.crash(s, bar)
            elif sec == "end" and b == 0:
                C.crash(s, bar, side="crash"); C.crash(s, bar, side="crashe", with_kick=False)
                for side in "LR":
                    C.guitar(s, bar, 0, "X---------------", track="gtr" + side, vel=1.0)
                C.bass(s, bar, 0, "r---------------")
            if last and sec != "end":
                C.fill(s, bar, rng.choice(["toms", "mix"]), 8)
            bar += 1
    b0 = sum(nb for sec, nb in plan[:7])
    C.play_line(s, solo, b0, "gtr", "lead:di", vel=0.9)
    return s, dict(amp_kind="hirock", lead_amp="hirock", rev=(1.6, 0.018, 6000))


# ================================================================ Garage / Surf
def garage(title, bpm, root, mode, seed):
    rng = E.Rng(seed).r
    s = C.Song(bpm, 72, root, seed)
    prog = [0, 10, 5, 0] if seed % 2 else [0, 5, 10, 5]
    plan = [("intro", 4), ("verse", 16), ("chorus", 8), ("verse", 16), ("chorus", 8), ("surf", 8), ("chorus", 8), ("end", 2)]
    BEAT = {"k": "X..x..x.X..x....", "s": "....X.......X..x", "h": "x.x.x.x.x.x.x.x."}
    TOMS = {"k": "X...X...X...X...", "T": "x.x.x.x.x.x.x.x.", "s": "....X.......X..."}
    surf = C.melody_line(s, [(d, "M") for d in prog], "mixo", [(i, 1) for i in range(0, 16, 1)], rng, center=69, leap=0.1)
    bar = 0
    for sec, nb in plan:
        for b in range(nb):
            deg = prog[b % 4]; nxt = prog[(b + 1) % 4]; last = b == nb - 1
            if sec == "end":
                if b == 0:
                    C.crash(s, bar); C.guitar(s, bar, 0, "X---------------", track="gtrL", style="open", q="7"); C.guitar(s, bar, 0, "X---------------", track="gtrR", style="open", q="7")
                    C.bass(s, bar, 0, "r---------------")
                bar += 1; continue
            C.drums(s, bar, TOMS if sec in ("intro", "surf") else BEAT)
            if sec == "chorus" and b % 4 == 0:
                C.crash(s, bar)
            if last:
                C.fill(s, bar, "toms", 12)
            C.bass(s, bar, deg, "r-.r5-.8r-.r5-a-" if sec != "intro" else "r-.rr-.rr-.rr-.r", nxt)
            if sec == "intro":
                C.riff(s, bar, [(0, 0, 2), (2, 0, 1), (3, 3, 1), (4, 4, 2), (6, 7, 2), (8, 9, 2), (10, 7, 2), (12, 4, 2), (14, 3, 2)], track="gtrL", vel=0.85)
            else:
                st = "open"
                C.guitar(s, bar, deg, "X--x.x-xX--x.x-x" if sec == "verse" else "X-x-X-x-X-x-X-x-", track="gtrL", style=st, q="7", vel=0.85)
                C.guitar(s, bar, deg, "X--x.x-xX--x.x-x" if sec == "verse" else "X-x-X-x-X-x-X-x-", track="gtrR", style=st, q="7", vel=0.85)
            if sec in ("chorus", "surf"):
                C.chords_play(s, bar, deg, "7", "organ", "organ", "X-------X-------", 0.6, 62)
            if sec == "surf":
                C.play_line(s, [(0, st, m, 1) for (bb, st, m, ln) in surf if bb == b % 4], bar, "gtr", "lead:di", vel=0.75)
            bar += 1
    return s, dict(amp_kind="crunch", lead_amp="crunch", rev=(2.2, 0.02, 7000))


# ================================================================ Indie / Post-Punk / Indie-Pop
def indie(title, bpm, root, mode, seed, pop=False):
    rng = E.Rng(seed).r
    s = C.Song(bpm, 64, root, seed)
    maj = mode == "major"
    pv = [0, 9, 5, 7] if maj else [0, 8, 3, 10]
    pc = [5, 0, 7, 9] if maj else [8, 3, 10, 0]
    q = lambda d: ("M" if d in (0, 5, 7) else "m") if maj else ("m" if d in (0, 5) else "M")
    plan = [("intro", 4), ("verse", 8), ("chorus", 8), ("inst", 4), ("verse", 8), ("chorus", 8), ("bridge", 8), ("chorus", 8), ("end", 2)]
    MOTO = {"k": "X...x...X...x...", "s": "....X.......X...", "h": "x.xxx.xxx.xxx.xx" if not pop else "x.x.x.x.x.x.x.x."}
    DISCO = {"k": "X...X...X...X...", "s": "....X.......X...", "o": "..x...x...x...x.", "h": "x...x...x...x..."}
    arp_pat = [0, 7, 12, 16, 19, 16, 12, 7]
    lead = C.melody_line(s, [(d, q(d)) for d in pc], "majpent" if maj else "pent", C.make_motif(rng, 16, 0.55, 2), rng, center=72)
    bar = 0
    for sec, nb in plan:
        for b in range(nb):
            prog = pc if sec in ("chorus",) else pv
            deg = prog[b % 4]; nxt = prog[(b + 1) % 4]; last = b == nb - 1
            if sec == "end":
                if b == 0:
                    C.crash(s, bar); C.guitar(s, bar, deg, "X---------------", track="gtrL", style="open", q=q(deg)); C.bass(s, bar, 0, "r---------------")
                bar += 1; continue
            C.drums(s, bar, DISCO if (sec == "chorus" and not pop) else MOTO, hat_gain=0.8)
            if pop and sec == "chorus":
                s.T("drums2").add(E.s_clap(0.8, s.rng), s.step_time(bar, 4)); s.T("drums2").add(E.s_clap(0.8, s.rng), s.step_time(bar, 12))
            if sec == "chorus" and b % 4 == 0:
                C.crash(s, bar)
            if last:
                C.fill(s, bar, "snare" if pop else "mix", 12)
            C.bass(s, bar, deg, "r-r-8-r-r-r-5-a-" if sec != "bridge" else "r-------5-------", nxt)
            # Clean-Gitarre: Arpeggio in 16teln mit Delay
            if sec in ("intro", "verse", "inst", "bridge"):
                r = s.root + deg
                while r < 52: r += 12
                third = 4 if q(deg) == "M" else 3
                pat = [0, 7, 12, 12 + third, 19, 12 + third, 12, 7]
                C.riff(s, bar, [(i * 2, (pat[i % 8] + deg), 2) for i in range(8)], track="clnL", base=s.root + 12 if s.root < 52 else s.root, vel=0.7)
            if sec in ("verse", "chorus", "bridge"):
                st = "X-x-.xx-X-x-.xx-" if sec != "chorus" else "X-x-x-x-X-x-x-x-"
                C.guitar(s, bar, deg, st, track="clnR" if sec != "chorus" else "gtrR", style="open", q=q(deg), vel=0.75, strum=0.012)
                if sec == "chorus":
                    C.guitar(s, bar, deg, "X-x-x-x-X-x-x-x-", track="gtrL", style="power", vel=0.8)
            if pop and sec in ("chorus", "bridge"):
                C.chords_play(s, bar, deg, "M7" if q(deg) == "M" else "m7", "rhodes", "keys", "X---x---X---x-x-", 0.6, 64)
            if sec in ("inst", "chorus") and (sec == "inst" or b >= 4):
                C.play_line(s, [(0, st, m, ln) for (bb, st, m, ln) in lead if bb == b % 4], bar, "gtr" if not pop else "pluck", "lead:di" if not pop else "syn", vel=0.7)
            bar += 1
    return s, dict(amp_kind="crunch", lead_amp="jangle", rev=(1.8, 0.02, 7500), gtr_gain=0.7)


# ================================================================ Boom-Bap / Rap / Lo-Fi
def hiphop(title, bpm, root, mode, seed, lofi=False):
    rng = E.Rng(seed).r
    sw = 0.28 if lofi else 0.18
    s = C.Song(bpm, 40 if lofi else 44, root, seed, swing=sw)
    progs = [[(0, "m9"), (5, "9"), (3, "M9"), (8, "M7")], [(0, "m9"), (8, "M7"), (3, "M9"), (10, "9")],
             [(2, "m9"), (7, "9"), (0, "M9"), (9, "m7")], [(0, "m11"), (10, "9"), (8, "M9"), (7, "9")]]
    prog = progs[seed % 4]
    plan = [("intro", 4), ("A", 8), ("B", 8), ("A", 8), ("brk", 4), ("B", 8), ("end", 2)] if not lofi else [("intro", 4), ("A", 8), ("B", 8), ("A", 8), ("B", 8), ("end", 2)]
    BB = {"k": "X.........x.....", "s": "....X.......X...", "h": "x.x.x.x.x.x.x.x.", "r": "..........g....."}
    BB2 = {"k": "X......xx.x.....", "s": "....X.......X..g", "h": "x.xxx.x.x.xxx.x.", "o": ".............x.."}
    LF = {"k": "X.......x.x.....", "s": "....x.......x...", "h": "o.o.o.o.o.o.o.o.", "r": "......g......g.."}
    mel = C.melody_line(s, [(d, q) for d, q in prog], "dorian" if mode == "dorian" else "minor", C.make_motif(rng, 16, 0.4, 2), rng, center=76)
    bar = 0
    for sec, nb in plan:
        for b in range(nb):
            deg, q = prog[b % 4]; nxt = prog[(b + 1) % 4][0]
            if sec == "end":
                if b == 0:
                    C.chords_play(s, bar, deg, q, "rhodes", "keys", "X---------------", 0.6, 62)
                bar += 1; continue
            if sec != "intro" or b >= 2:
                pat = LF if lofi else (BB2 if sec == "B" else BB)
                if sec == "brk":
                    pat = {"k": "X.......", "h": "x.x.x.x.x.x.x.x."}
                C.drums(s, bar, pat, gain=0.9, hat_gain=0.75, tune=-1.5 if not lofi else -3)
            C.chords_play(s, bar, deg, q, "rhodes", "keys", "X-------x--x----" if not lofi else "X-----------x---", 0.65, 62)
            if sec != "intro":
                if lofi:
                    C.bass(s, bar, deg, "r-------r---5-a-", nxt, q=q.rstrip("9117") or "m")
                else:
                    C.bass(s, bar, deg, "r--r------r-5-.a", nxt, q="m")
            if sec == "B" or (lofi and sec == "A" and b >= 4):
                C.play_line(s, [(0, st, m, ln) for (bb, st, m, ln) in mel if bb == b % 4], bar, "bell" if not lofi else "rhodes", "syn", vel=0.55)
            bar += 1
    s.T("vinyl").add(E.vinyl(s.n, seed, 1.0 if lofi else 0.6), 0)
    def color(y):
        # staubige Drums: Sättigung, Höhen leicht weg, etwas Bitreduktion
        y = E.sat(y * 1.6, 1.0) * 0.8
        q = 2 ** 11
        y = np.round(y * q) / q
        return E.eq(y, ("lp", 9000 if not lofi else 6500), ("peak", 100, 1.0, 2))
    return s, dict(drum_color=color, lofi=lofi, rev=(1.4, 0.02, 5000), style_mix={"keys": (0.75, [("hp", 110), ("lp", 9000)], (-22, 2.5), 0.2, 0.0)})


# ================================================================ Trap
def trap(title, bpm, root, mode, seed):
    rng = E.Rng(seed).r
    s = C.Song(bpm, 66, root, seed)
    prog = [[(0, "m"), (8, "M"), (3, "M"), (10, "M")], [(0, "m"), (1, "M"), (0, "m"), (7, "m")]][seed % 2]
    plan = [("intro", 4), ("A", 8), ("B", 8), ("A", 8), ("drop", 4), ("B", 8), ("A", 8), ("B", 8), ("drop", 2), ("B", 4), ("end", 2)]
    mel = C.melody_line(s, [(d, q) for d, q in prog], "minor", C.make_motif(rng, 16, 0.5, 2), rng, center=72, leap=0.15)
    bar = 0
    for sec, nb in plan:
        for b in range(nb):
            deg, q = prog[b % 4]
            if sec == "end":
                if b == 0:
                    C.chords_play(s, bar, deg, q, "pad", "pad", "X---------------", 0.6, 60)
                bar += 1; continue
            C.chords_play(s, bar, deg, q, "pad", "pad", "X---------------", 0.55, 60)
            if sec in ("A", "B", "drop") or (sec == "intro" and b >= 2):
                C.play_line(s, [(0, st, m, ln) for (bb, st, m, ln) in mel if bb == b % 4], bar, "bell" if sec != "B" else "pluck", "syn", vel=0.6)
            if sec in ("A", "B"):
                # Hats: 16tel mit gelegentlichen 32tel-/Triolen-Rolls
                hp = "x" * 16
                for i, ch in enumerate(hp):
                    t = s.step_time(bar, i)
                    v = 0.85 if i % 4 == 0 else 0.6
                    s.T("drums2").add(E.s_hat(0.1, v, s.rng), t)
                    if (b % 2 == 1 and i in (13, 14, 15)) or (b % 4 == 3 and i >= 8 and i % 2 == 0):
                        s.T("drums2").add(E.s_hat(0.1, v * 0.7, s.rng), t + s.bar / 32)
                        if b % 4 == 3 and i >= 12:
                            s.T("drums2").add(E.s_hat(0.1, v * 0.6, s.rng), t + s.bar / 48)
                # Clap/Snare auf Zählzeit 3 (Halftime)
                s.T("drums2").add(E.s_clap(0.9, s.rng), s.step_time(bar, 8))
                C.drums(s, bar, {"s": "........x......."}, gain=0.7)
                kp = ["X.....x...x.....", "X.......x.x...x.", "X..x......x....."][b % 3]
                C.drums(s, bar, {"K": kp}, gain=0.55)
                notes = [(i, deg, 0, None) for i, ch in enumerate(kp) if ch in "Xx"]
                notes = [(st, d, (notes[k + 1][0] if k + 1 < len(notes) else 16) - st, (-5 if k == 1 and b % 2 else None)) for k, (st, d, _, g) in enumerate(notes)]
                C.bass808(s, bar, [(st, d, ln, g) for st, d, ln, g in notes])
            if sec == "drop":
                if b == 0:
                    C.bass808(s, bar, [(0, deg, 16, None)])
                    s.T("drums2").add(E.s_clap(1.0, s.rng), s.step_time(bar, 0))
            bar += 1
    return s, dict(rev=(2.4, 0.03, 6000), style_mix={"drums": (0.8, [("hp", 40)], (-20, 3), 0.05, 0)})


TRACKS = [
    ("Kickflip Kids", "Grip Tape Riot", lambda: punk("Kickflip Kids", 172, 52, "major", 11, fast=True)),
    ("Concrete Waves", "Night Bus Club", lambda: indie("Concrete Waves", 124, 50, "major", 23)),
    ("Boom Bap Bowl", "MC Kugellager", lambda: hiphop("Boom Bap Bowl", 92, 45, "minor", 37)),
    ("Ledge Lords", "808 Haie", lambda: trap("Ledge Lords", 140, 41, "minor", 41)),
    ("Rail Riot", "Halfpipe Heroes", lambda: hardrock("Rail Riot", 132, 40, "minor", 53)),
    ("Sunset Session", "Polaroid Kids", lambda: indie("Sunset Session", 114, 53, "major", 67, pop=True)),
    ("Bordstein Cypher", "Bordstein Kollektiv", lambda: hiphop("Bordstein Cypher", 96, 43, "minor", 71)),
    ("Wheelbite Boogie", "The Wheelbites", lambda: garage("Wheelbite Boogie", 150, 45, "mixo", 83)),
    ("Neon Owls", "Lo-Fi Plaza", lambda: hiphop("Neon Owls", 80, 48, "dorian", 97, lofi=True)),
    ("Final Grind", "Bailout", lambda: punk("Final Grind", 186, 40, "minor", 101, fast=True)),
    ("Grind Time Ghosts", "Kugellager Crew", lambda: indie("Grind Time Ghosts", 138, 47, "minor", 113)),
    ("Manual Mondays", "Coping Club", lambda: hiphop("Manual Mondays", 84, 46, "dorian", 127, lofi=True)),
    ("Bowl Burner", "Grip Tape Riot", lambda: punk("Bowl Burner", 178, 45, "major", 131, fast=True)),
    ("Nachtschicht", "808 Haie", lambda: trap("Nachtschicht", 146, 44, "minor", 149)),
    ("Pool Party Panic", "The Wheelbites", lambda: garage("Pool Party Panic", 160, 50, "mixo", 157)),
    ("Asphalt Anthem", "Halfpipe Heroes", lambda: hardrock("Asphalt Anthem", 126, 42, "minor", 163)),
]


def render(i, out_dir=OUT, q=3):
    title, artist, fn = TRACKS[i]
    t0 = time.time()
    song, mix = fn()
    y, lufs = M.process(song, **mix)
    fname = "%02d_%s.ogg" % (i + 1, title.lower().replace(" ", "_").replace("-", "_"))
    path = os.path.join(out_dir, fname)
    E.write_ogg(path, y, q)
    print("track %d %s: %.1fs  %.1f LUFS  peak %.2f  %d KB  (%.0fs)" % (i, title, len(y) / SR, lufs, np.abs(y).max(), os.path.getsize(path) // 1024, time.time() - t0), flush=True)
    return path


if __name__ == "__main__":
    idx = [int(a) for a in sys.argv[1:]] or list(range(len(TRACKS)))
    od = os.environ.get("OUT_DIR", OUT)
    for i in idx:
        render(i, od)
