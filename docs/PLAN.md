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

## Where to pick up (saved 31 Dec, 22:00 UTC)
- Also done since: five lesser killers, all eight main chapters, the offer, eleven endings, the city (traffic, weather, hours), set dressing, staged theories everywhere, Silas's hands, photo textures, effect step-down on High.
- Next: the crazy version in `docs/ROADMAP.md` item 13, one at a time. Regenerating textures: `gen_textures.py`, then `photo_textures.py`.
- One crash on 31 Dec was traced to Godot's sound thread reading a volume record as it was replaced (`Sound._toward` explains). A silent `pockets` failure the same evening was probably the same thing, but that isn't proven. `tests/run.sh` now prints exit codes and last lines.
- Done before that: opening, all twelve smaller cases (House Arrest, The Ninth Time, Dead by Eight, Every Clock in the Grand, Low Season, One More Outside, Something Borrowed, Berth Eleven, Twelve Angry Exhibits, By Hand, Regrets Only, The Lost Property Office), apartment, wall, station, a city block, driving, pause anywhere.
- **The logic robots don't have hands.** They apply the rules directly, so on 1 Jan every test passed while 91 drawers and letters gave a player nothing, three cases had no door to their other rooms, and two couldn't be ended. Now `drive.gd` does it by the buttons: `reach` (walk to it, point at it, open it), `uses` (press everything), `finish` (every case with a hearing, proved and out the other side). Any new way of handling something needs a test there, not only in `logic.gd`.
- A Godot sound-thread crash turns up about once in several hundred test runs (exit 134, `AudioServer` in the trace). It can't be provoked on demand. The game saves itself every two minutes partly because of it.
- New cases are one text file each in `cases/`, compiled by `tools/build_cases.py`. Then run `gen_models.py` / `gen_people.py` for new names, `godot --headless --import`, `tests/run.sh`. Add the case to `tray` in `data/main.json`. `tests/run.sh` picks new cases up by itself.
- Known gaps: `k_guest_page` and `k_chair_moved` are set in `cases/home.txt` after two and four closed cases: chapter 2 should take that over. Lock and saw screens have been looked at; a whole staging has not been watched in pictures.
- Commit and push after every case, and at least every 30 minutes (player's request).

## Twelve more smaller cases (spoiler-free premises; confirmed 31 Dec, to be built in the order in `ROADMAP.md`) Answers are in SPOILERS.md, section 8b.
13. **The Understain**: a restorer cleans an old painting and finds a murder under it. It happened last week.
14. **Dead Air**: a radio host is killed during his own live programme, and never stops talking.
15. **The Twelve O'Clock Widow**: three widows arrive to identify one husband. They've brought sandwiches to share.
16. **A Good Address**: a man is found dead at an address the city has no record of. He got post there every day.
17. **Second Helping**: a restaurant critic gives a rave review to the meal that killed the chef.
18. **The Quiet Carriage of Bees**: a beekeeper vanishes, and his bees won't go home.
19. **Lot 19**: at an auction, somebody pays a fortune for a worthless wardrobe, and won't have it opened.
20. **The Man Who Won Twice**: a lighthouse keeper is winning a chess game by post. He's been dead for some time.
21. **Fog Signal**: a ship follows the right bell onto the wrong rocks.
22. **Understudies' Night**: a wax museum unveils a new murder scene. The police haven't found the body yet.
23. **Paid in Full**: a moneylender is killed, and overnight somebody pays off everyone's debts in small change.
24. **Last Orders**: five regulars each swear they were the last to leave the pub.
