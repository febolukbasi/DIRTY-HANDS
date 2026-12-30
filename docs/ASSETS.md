# Assets and licences

| What | Where | Source | Licence |
|---|---|---|---|
| Models, people | `assets/models/` | `tools/gen_models.py`, `tools/gen_people.py` | Original, CC0 |
| Textures, pictures | `assets/textures/` | `tools/gen_textures.py`, `tools/gen_pictures.py` | Original, CC0 |
| Sound, music | `assets/audio/` | `tools/gen_audio.py` | Original, CC0 |
| Shaders | `assets/shaders/` | written for this game | Original, CC0 |
| Special Elite | `assets/fonts/SpecialElite.ttf` | Google Fonts | Apache 2.0 (text beside it) |
| Caveat, EB Garamond, Reenie Beanie | `assets/fonts/` | Google Fonts | SIL OFL 1.1 (texts beside them) |

## Swapping one
Keep the file name and it is used at once. Textures are three files per folder: `albedo.webp`, `normal.webp` (OpenGL), `rough.webp`. Models are `.glb`, metres, +Z front, origin on the floor; keep named parts (a clock's `hour`, a car's `door_fl`) because the game moves them.

## Worth adding by hand, best value first (all CC0)
| Replace | With | From |
|---|---|---|
| `textures/floor_wood`, `wood_dark`, `wood_mid` | a worn plank floor and two varnished woods, 2K | ambientCG, Poly Haven |
| `textures/cobble`, `brick`, `plaster_*` | wet cobblestone, old brick, stained plaster, 2K | Poly Haven |
| `textures/wool_grey`, `linen`, `velvet_ox`, `leather_*` | woven fabric and leather, 2K | ambientCG |
| `audio/rain_window.ogg`, `rain_street.ogg`, `sea.ogg` | real field recordings, loopable | Freesound, CC0 filter only |
| `audio/step_*.wav`, `saw_*.wav`, `metal_*.wav` | recorded foley | Freesound, CC0 filter only |
