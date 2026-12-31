# Assets and licences

| What | Where | Source | Licence |
|---|---|---|---|
| Models, people | `assets/models/` | `tools/gen_models.py`, `tools/gen_people.py` | Original, CC0 |
| Textures, pictures | `assets/textures/` | `tools/gen_textures.py`, `tools/gen_pictures.py` | Original, CC0 |
| Grain, weave, mortar in 21 textures | `assets/textures/` | Poly Haven photos, recoloured by `tools/photo_textures.py` | CC0 (list below) |
| Sound, music | `assets/audio/` | `tools/gen_audio.py` | Original, CC0 |
| Shaders | `assets/shaders/` | written for this game | Original, CC0 |
| Special Elite | `assets/fonts/SpecialElite.ttf` | Google Fonts | Apache 2.0 (text beside it) |
| Caveat, EB Garamond, Reenie Beanie | `assets/fonts/` | Google Fonts | SIL OFL 1.1 (texts beside them) |

## Swapping one
Keep the file name and it is used at once. Textures are three files per folder: `albedo.webp`, `normal.webp` (OpenGL), `rough.webp`. Models are `.glb`, metres, +Z front, origin on the floor; keep named parts (a clock's `hour`, a car's `door_fl`) because the game moves them.

## Photo textures (Poly Haven, all CC0)
The photo gives the detail; the colour and the big stains are still the painted ones from `tools/gen_textures.py`. If you run that one again, run `python3 -I tools/photo_textures.py` after it.

| Ours | Theirs |
|---|---|
| `floor_wood` | [wood_floor](https://polyhaven.com/a/wood_floor) |
| `floor_grey` | [weathered_planks](https://polyhaven.com/a/weathered_planks) |
| `wood_dark` | [wood_table_worn](https://polyhaven.com/a/wood_table_worn) |
| `wood_mid` | [oak_veneer_01](https://polyhaven.com/a/oak_veneer_01) |
| `wood_pale` | [plywood](https://polyhaven.com/a/plywood) |
| `plaster_cream` | [white_plaster_02](https://polyhaven.com/a/white_plaster_02) |
| `plaster_green` | [painted_plaster_wall](https://polyhaven.com/a/painted_plaster_wall) |
| `plaster_blue` | [plastered_wall](https://polyhaven.com/a/plastered_wall) |
| `concrete` | [concrete_wall_008](https://polyhaven.com/a/concrete_wall_008) |
| `brick` | [red_brick_03](https://polyhaven.com/a/red_brick_03) |
| `cobble` | [cobblestone_floor_08](https://polyhaven.com/a/cobblestone_floor_08) |
| `leather_ox, leather_black` | [leather_red_02](https://polyhaven.com/a/leather_red_02) |
| `leather_brown` | [brown_leather](https://polyhaven.com/a/brown_leather) |
| `velvet_ox, velvet_green` | [velour_velvet](https://polyhaven.com/a/velour_velvet) |
| `linen` | [rough_linen](https://polyhaven.com/a/rough_linen) |
| `wool_grey, wool_navy, wool_brown` | [poly_wool_herringbone](https://polyhaven.com/a/poly_wool_herringbone) |
| `paint_green` | [green_metal_rust](https://polyhaven.com/a/green_metal_rust) |

## Worth adding by hand, best value first (all CC0)
| Replace | With | From |
|---|---|---|
| `audio/rain_window.ogg`, `rain_street.ogg`, `sea.ogg` | real field recordings, loopable | Freesound, CC0 filter only |
| `audio/step_*.wav`, `saw_*.wav`, `metal_*.wav` | recorded foley | Freesound, CC0 filter only |
