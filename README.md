# Concrete Combo

An original top-down pixel-art skateboarding game for the browser (HTML5 canvas, no build step).

**Play:** https://ercan1987.github.io/concrete-combo/ — or open `index.html` locally.

## Features
- 5 playable skaters with different stats (Air, Ollie, Speed, Spin, Landing, Rail and Manual balance)
- 10 large levels (Hangar 07, Schulhof Nordstadt, Pier 4, Galleria, Betonwerk, Neon Plaza, Flutkanal, Über den Dächern, Winterpark, Gießerei)
- 10 goals per level that pay cash; levels unlock with completed goals
- Shop: skill upgrades per skater, outfits, boards
- Tricks: ollie, 9 flips, 9 grabs, spins, grinds, lip tricks, manuals, specials, gaps
- Procedural chiptune music, keyboard and analog touch controls

## Controls (keyboard)
| Key | Action |
|---|---|
| Arrows / WASD | ride & steer (hold a direction = push) |
| Space (hold & release) | Ollie |
| J / K / L (+ direction) | Flip / Grab (hold) / Grind & Lip |
| ← → in the air | Spins |
| ↑↓ or ↓↑ quickly | Manual / Nose Manual |
| Special meter full | J J · K K · L L = special tricks |
| P / M / R | Pause & goals / Sound / Restart |

## Files
`index.html` loads the scripts in `js/`: core, audio, input, data (skaters, boards), world (rendering, physics geometry), levels, sprites, game, ui, main.
