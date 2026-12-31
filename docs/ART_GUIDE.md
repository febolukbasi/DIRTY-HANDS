# Art guide

**One sentence:** a wet city painted in oil on dark wood. Warm lamps lose slowly to cold rain.

## Style decision
Photoreal faces are not achievable with procedural assets, so the whole game uses one **painterly noir** style: sculpted, slightly
simplified forms, visible brush breakup in colour and roughness, but physically correct light. Nobody and nothing is photoreal, so nothing falls into the valley.

## Colour
| Role | Hex | Use |
|---|---|---|
| Ink | `#0d1014` | Shadows. Never pure black. |
| Rain | `#3d5566` | Window light, sky, street fill. |
| Lamp | `#ffb46b` | Practical lamps, 2400-2900 K. |
| Neon | `#ff3b4e`, `#38d6c4` | One neon hue per location at most. |
| Oxblood | `#5a1f1c` | Leather, curtains. Blood is darker and glossier than this, so it stays readable. |
| Paper | `#e4d8bd` | Notebook, letters, all interface. |

Rule: each frame has one warm source, one cold source, and one thing in between that matters. **What matters is never lit specially.**

## Light
- Practicals only: every light has a visible fixture or window.
- Warm key at 1-3 m, cold fill from windows, ratio near 6:1. Volumetric fog low (0.01-0.04).
- Blinds and mullions cast real shadows.

## Materials
Triplanar, 1 m = 1 tile unless told otherwise, albedo between 0.03 and 0.75. Wear goes where hands go. Wetness = darker albedo, roughness < 0.15.
Material names are shared by every model (`wood_dark`, `leather_ox`...), so replacing one folder of textures restyles the game.

## Shape
Bevel everything (3-8 mm). Nothing perfectly aligned, except when a character would align it. Props in odd groups. Every surface has something on it that says who lives there.

## People
**Crooked on purpose (player's direction).** Faces are carved, uneven and slightly wrong: one eye lower, nose off true, mouth a little askew.
Rough chisel marks stay. It should be faintly creepy in lamplight, and never polished away. Each person's `look.crook` (0-1) sets how much.
Asymmetry is character, not evidence: a clue on a face is always a *thing* (a plaster, a stain, a pale band), never a lopsided feature.
Fix only technical faults: holes, jagged cloth edges, hair floating off the head.

Heads 5% large, hands 8% large (they must be readable). Wet, highlighted eyes. Strong planes on cheek and brow. Clothes in big folds. Each person has one silhouette feature and one hand feature.

**Silas is the exception (player's direction).** He is normal looking: `crook` 0, even features, clean surface. In mirrors and photographs he is the only straight line in the room.

## Camera
FOV 68, 48 in Focus, 34 in interrogation. Two-shots off-centre. Grain 0.03, soft vignette. AgX tonemapping.

## Interface
Paper, ink, typewriter and handwriting. No floating markers, no meters, no icons. The reticle is one dot and never tells you what is important.

## The rule of the chair
Never frame it, never sting it with music, never comment on it first.

## Performance budget (hard rule: no lag on High)
Target: High preset, 1080p, 60 FPS on a mid-range PC, with headroom. Unverified until measured on real hardware.
- Per view: under 1.5 M triangles after LOD, under 900 draw calls, at most 6 shadow-casting lights (nearest win).
- People under 90 k triangles each, with automatic LOD. Props under 15 k.
- Costly effects (SDFGI, SSIL, SSR, fog) each have their own step in the presets. Dynamic resolution steps in before frames are dropped.
- Everything is loaded and shaders are warmed up behind the fade between scenes, never during play.
- The menu has an FPS readout and a benchmark that writes its result to a file.

## Set dressing
Rooms should look used. `scripts/world/dressing.gd` fills every place with things that mean nothing: switches, radiators, curtains, shelves, ashtrays, stains, drains, trees, pigeons. What goes where is in `data/dressing.json`, by kind of place.
- It can't be picked up, so it can't pass for a clue. It never covers or blocks a real object, and it keeps clear of doors, roads and footpaths. `tests/dressing.tscn` checks this.
- A place always gets the same things.
- Stains are grey and brown, and faint. Nothing here may be mistaken for blood.
- To swap a piece, replace its `d_*.glb` in `assets/models`. Stains are in `assets/textures/decals`.
