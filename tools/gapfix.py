#!/usr/bin/env python3
"""Testet alle Gaps eines Levels im Spiel und setzt Füll-Gaps (Name endet auf -Zahl-…), die nicht klappen, auf die Sperrliste.
python3 tools/gapfix.py park"""
import json, os, re, subprocess, sys
ROOT = os.path.dirname(os.path.abspath(__file__))
G = "/home/claude/godot/Godot_v4.7.1-stable_linux.x86_64"
lid = sys.argv[1]
gen = os.path.join(ROOT, "gen_%s.py" % lid)
tscn = os.path.join(ROOT, "..", "godot", "scenes", "levels", lid + ".tscn")
bl_path = os.path.join(ROOT, "gap_blacklist.json")
for rnd in range(3):
    subprocess.run(["python3", gen], check=True, capture_output=True)
    subprocess.run([G, "--headless", "--path", os.path.join(ROOT, "..", "godot"), "--import"], capture_output=True, timeout=600)
    names = sorted(set(re.findall(r'gap_name = "([^"]*)"', open(tscn).read())))
    fill = [n for n in names if re.search(r"-\d+(-|$)", n)]
    if not fill:
        break
    out = subprocess.run([G, "--headless", "--path", os.path.join(ROOT, "..", "godot"), "--fixed-fps", "60", "--", "--gaptest"] + fill,
                         capture_output=True, text=True, timeout=3000).stdout
    bad = sorted(set(re.findall(r"^GAP %s (.+?) \[.*NICHT GESCHAFFT" % lid, out, re.M)))
    ok = len(re.findall(r"^GAP %s .*: OK" % lid, out, re.M))
    print("Runde %d: %d Füll-Gaps, OK-Richtungen %d, gesperrt %d: %s" % (rnd + 1, len(fill), ok, len(bad), ", ".join(bad)))
    if not bad:
        break
    bl = json.load(open(bl_path)) if os.path.exists(bl_path) else {}
    bl[lid] = sorted(set(bl.get(lid, [])) | set(bad))
    json.dump(bl, open(bl_path, "w"), indent=1, ensure_ascii=False)
subprocess.run(["python3", gen], check=True, capture_output=True)
