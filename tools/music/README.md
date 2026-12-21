# Musik-Engine

Rendert die 16 Jukebox-Tracks nach `godot/assets/music/` (Stereo, Ogg Vorbis q3, Master auf -13 LUFS).

```
python3 songs.py          # alle Tracks
python3 songs.py 0 4      # einzelne Tracks (Index ab 0)
python3 analyze.py a.ogg b.ogg out.png   # Spektrum/Lautheit prüfen
```

Benötigt `numpy scipy soundfile pyloudnorm` und ffmpeg.

## Instrument-Aufnahmen (alle CC0 1.0)

Liegen nicht im Repo (zu groß). Ordner per Umgebungsvariable `CC_SAMPLES` (Standard `/home/claude/samples`):

```
git clone --filter=blob:none https://github.com/sfzinstruments/karoryfer.unruly-drums
git clone --filter=blob:none https://github.com/sfzinstruments/karoryfer.growlybass
git clone --filter=blob:none https://github.com/sfzinstruments/karoryfer.emilyguitar
git clone --filter=blob:none https://github.com/sfzinstruments/jlearman.jRhodes3d
```

Vom Schlagzeug werden nur Kick, Snare 14", HiHat, Crash, Ride und die beiden Toms gebraucht (Sparse-Checkout reicht).

Soundeffekte: `python3 tools/sfx3.py` (nutzt dieselbe Engine).
