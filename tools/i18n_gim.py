"""Englische Texte für die Highlights (Gimmicks). Wird von i18n_en.py eingebunden."""
CAR = {"Golfwagen": "Golf Cart", "Kart": "Kart", "Stapler": "Forklift", "Einkaufswagen": "Shopping Cart", "Rasenmäher": "Lawn Mower", "Schlitten": "Sled"}
T = {
    "BOING!": "BOING!", "BOING ×%d!": "BOING ×%d!", "Trampolin-Kette": "Trampoline Chain",
    "LÜFTER!": "FAN!", "KARUSSELL!": "CAROUSEL!", "Karussell": "Carousel", "Bumper": "Bumper",
    "Zerstörung": "Destruction", "%d ZERLEGT!": "%d SMASHED!", "Tauben-Schreck": "Pigeon Scare",
    "Hau den Lukas": "High Striker", "DING DONG!": "DING DONG!", "%d %%  – mehr Tempo!": "%d %%  – more speed!",
    "MONDSCHWERKRAFT! 20 Sekunden lang fliegst du doppelt so hoch": "MOON GRAVITY! You fly twice as high for 20 seconds",
    "TURBO! 15 Sekunden lang schneller": "TURBO! Faster for 15 seconds",
    "FEUERWERK! Doppelte Punkte für 15 Sekunden": "FIREWORKS! Double points for 15 seconds",
    "BUMM!": "BOOM!", "Turbo vorbei": "Turbo over",
    "ROHRPOST!": "PNEUMATIC TUBE!", "KANONE: Sprungtaste feuert – triff die Zielscheibe!": "CANNON: jump button fires – hit the target!",
    "Volltreffer": "Bullseye", "VOLLTREFFER!": "BULLSEYE!", "Zielscheibe": "Target", "KNAPP DANEBEN": "JUST MISSED",
    "Fahrzeug-Sprung": "Vehicle Jump", "PLATSCH!": "SPLASH!", "Rennsieg": "Race Win", "Ziel": "Finish",
    "Rennen abgebrochen": "Race aborted", "Rennen abgebrochen – zu langsam": "Race aborted – too slow",
    "TOR %d/%d": "GATE %d/%d", "Rennen": "Race", "Tor": "Gate", "Mondschwerkraft": "Moon gravity", "Turbo": "Turbo",
    "ZIEL": "FINISH", "ZURÜCK ZUM LETZTEN TOR": "BACK TO THE LAST GATE", "TOR VERPASST +%d s": "GATE MISSED +%d s",
    "KANONE": "CANNON", "ROHRPOST": "PNEUMATIC TUBE", "HAU DEN LUKAS": "HIGH STRIKER", "ZÜNDER": "DETONATOR",
    "GOLFWAGEN-RENNEN": "GOLF CART RACE", "KART-RENNEN": "KART RACE", "STAPLER-RENNEN": "FORKLIFT RACE",
    "EINKAUFSWAGEN-RENNEN": "SHOPPING CART RACE", "RASENMÄHER-RENNEN": "LAWN MOWER RACE", "SCHLITTEN-RENNEN": "SLED RACE",
    "Zerlege 8 Dinge": "Smash 8 things", "Volltreffer: Lande mit der Kanone auf der Zielscheibe": "Bullseye: land on the target with the cannon",
    "Hau den Lukas: Läute die Glocke": "High striker: ring the bell",
}
for de, en in CAR.items():
    T["Gewinne das %s-Rennen (unter der Zielzeit)" % de] = "Win the %s race (under the target time)" % en.lower()
    T["%s: Richtung = fahren, L = hupen, Sprungtaste = aussteigen" % de] = "%s: direction = drive, L = horn, jump = get out" % en
    T[de.upper() + "-RENNEN: %d Tore, Ziel unter %d s  (Sprungtaste = aussteigen)"] = en.upper() + " RACE: %d gates, finish under %d s  (jump = get out)"
for de, en in [("Einkaufswagen", "Shopping cart"), ("Kart", "Kart"), ("Gabelstapler", "Forklift"), ("Motorschlitten", "Snowmobile"), ("Rasenmäher", "Lawn mower"), ("Golfwagen", "Golf cart"), ("Fahrzeug", "Vehicle")]:
    T["%s: Richtung = fahren, L = hupen, Sprungtaste = aussteigen" % de] = "%s: direction = drive, L = horn, jump = get out" % en
    T[de.upper() + "-RENNEN: %d Tore, Ziel unter %d s  (Sprungtaste = aussteigen)"] = en.upper() + " RACE: %d gates, finish under %d s  (jump = get out)"
T["ZIEL! %.1f s – unter %d s!"] = "FINISH! %.1f s – under %d s!"
T["ZIEL! %.1f s (Zielzeit: unter %d s)"] = "FINISH! %.1f s (target: under %d s)"
T["NEUE BESTZEIT!"] = "NEW BEST TIME!"
