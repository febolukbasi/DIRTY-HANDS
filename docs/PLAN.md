# Plan (spoiler-free)

## Shape of the code
| Layer | Where | Rule |
|---|---|---|
| Content | `data/**.json` | Cases, clues, deductions, dialogue, scenes, consequences. No code needed for a new case. |
| Rules | `scripts/core/` | Pure logic. Runs headless. Never touches nodes. This is what the tests drive. |
| World | `scripts/world/` | Turns scene JSON into rooms, props, light, people. |
| Play | `scripts/play/` | Player, examining, lock, saw, car, reconstruction. |
| Interface | `scripts/ui/` | Notebook, dialogue, menus, subtitles. |
| Assets | `assets/`, made by `tools/` | Every model/texture/sound is one replaceable file. |

### Core ideas
- **State** is a flat dictionary of flags, notes, conclusions, evidence, knowledge and time. Saving = dumping it.
- **Conditions and effects** are small JSON expressions used everywhere (dialogue, scenes, hearings, outcomes).
- **Notes** are things the *player* chose to write down. Nothing is auto-collected.
- **Conclusions** come from linking notes. Wrong ones can be made and believed; they change what is available.
- **Knowledge** tracks per character: what they know, suspect, can prove, and what Silas has told them (including lies).
- **Provenance**: every item of evidence remembers how it was got. Hearings read this.
- **Method profile**: how often the player bluffs, breaks in, plants, charms. Later chapters read this.

## Stages
1. Docs. 2. Core rules + tests. 3. Look: textures, models, people, light. 4. Opening. 5. Case One complete.
6. Polish Case One. 7. Apartment + station. 8. Smaller cases. 9. Lesser killers. 10. Main chapters + joining. 11. Endings. 12. City.

## Testing
Headless: data validation, essential conclusions keep standing when any one clue (and any two) is removed, exhaustive/random play to prove every state reaches an outcome, and every outcome is reachable.
Rendered: scripted camera shots through software Vulkan, inspected by eye.

## Added on request
- Silas looks normal; everyone else is slightly crooked.
- Smooth play on High is a requirement: budgets in the art guide, dynamic resolution, FPS readout, benchmark.
- Case replay after an ending: what you wrote down, what you walked past (never the main mystery).
- Radio that reports and gossips about what the player did.
- Side obituaries: short, optional portraits of strangers, solved by noticing.
- "Previously" recap when a save is loaded.

## Where to pick up (saved 30 Dec, 20:25 UTC)
- Done: opening, eight of the twelve smaller cases (House Arrest, The Ninth Time, Dead by Eight, Every Clock in the Grand, Low Season, One More Outside, Something Borrowed, Berth Eleven), apartment, wall, station, a city block, driving, pause anywhere.
- New cases are one text file each in `cases/`, compiled by `tools/build_cases.py`. Then run `gen_models.py` / `gen_people.py` for new names, `godot --headless --import`, `tests/run.sh`. Add the case to `tray` in `data/main.json`. `tests/run.sh` picks new cases up by itself.
- Known gaps: The Ninth Time, Dead by Eight, Every Clock, Low Season and One More Outside have no staged reconstruction yet (add `@recon` with a `truth`, as in `cases/borrowed.txt`; the tests then try every theory). `k_guest_page` and `k_chair_moved` are set in `cases/home.txt` after two and four closed cases: chapter 2 should take that over. Pictures of the staged reconstruction, newspaper, lock and saw screens have never been looked at.
- Next: the other four smaller cases, four lesser killers, eight chapters, joining route, endings, then more city.
- Commit and push after every case, and at least every 30 minutes (player's request).
