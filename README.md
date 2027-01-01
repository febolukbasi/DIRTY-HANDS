# DIRTY HANDS

A first-person detective game. Vesper, a coastal city where it rains. You are Silas Crane, who used to write obituaries.

**This file has no spoilers. `SPOILERS.md`, `cases/`, `data/` and `tests/` do. Don't open them if you mean to play.**

## Play it
1. Install **Godot 4.8 stable** (built and tested with `4.8.stable.official.6b1d9928d`, standard version, not .NET).
2. In Godot: Import, choose `project.godot`, wait for the first import (a few minutes), press F5.
3. For a Windows program: Editor > Manage Export Templates > Download, then Project > Export > Windows. It writes `build/windows/`, which git ignores.

## Controls
| | Keyboard and mouse | Pad |
|---|---|---|
| Walk, look | WASD, mouse | sticks |
| Touch, talk, choose | E or left click | A |
| Write down what you're looking at | Q | X |
| Focus (hold) | Shift or right click | left trigger |
| Notebook | Tab | Y |
| Crouch | Ctrl | B |
| Turn an object over | hold left click or Space and move | right trigger, right stick |
| Step back (put down, stop talking) | X or Backspace | B |
| Pause, at any time, cutscenes too | Esc | Start |
| Quick save, quick load | F5, F9 | |

The game also saves itself when you arrive somewhere and every two minutes while you walk about. That save is kept apart from your own.

Nothing tells you what matters. Look closely, write it down, then tick notes against each other in the notebook. Crouching behind someone and touching them is a different sort of conversation.

## What exists
- [x] The opening, start to finish, with three outcomes
- [x] The first full case: four suspects and more, four outcomes, a playable hearing
- [x] Handling objects, Focus, notebook deductions, interrogation, lock picking, dismantling, staged reconstruction
- [x] Save anywhere, options, gore setting, text size, three difficulties, pad support, subtitles
- [x] Original music and sound, voice files supported later
- [x] Dynamic resolution, frame-rate readout, benchmark
- [x] Silas's apartment, evidence wall, police station, file tray, wireless, a growing obituary
- [x] Pause at any moment, cutscenes included; quiet starting volume
- [x] A first piece of the city: one block in the rain, to walk or drive
- [x] The smaller cases: all 24, counting the first full case
- [x] The lesser killers: five of them, counting one who plays chess (you can play him, at the strength of a fair club beginner)
- [x] The main story, all eight chapters, including the offer
- [x] Eleven endings, and a last obituary made from what you did
- [x] Real wood, cloth, plaster, brick and cobble textures (CC0 photos in the game's own colours)
- [x] Silas's own hands: holding, reaching, writing, knocking, lock picks, crowbar, saw, steering wheel
- [x] People walk about, turn to you, and use their hands when they talk
- [x] Crossing the line: picked locks and pockets, planted evidence, blackmail, a borrowed cassock, a stolen body and a checkpoint, and worse. There is nearly always a cleaner way
- [x] Staged theories in every small case
- [x] Set dressing: small things, furniture and wear in every room and street
- [x] The city: Constitution Street, the seafront and Larks Hill, with traffic, walkers, day and night, and changing weather
- [x] Driving all the way to a case: streets laid out afresh for each one, with Rook giving directions. She'll drive if you'd rather
- [x] One-line obituaries for people you meet, a letters page, and a story so far when you load
- [x] Playability pass: step-by-step reminders, "How this works" in the pause menu, open questions and where to finish in the notebook, pages that scroll at large text sizes
- [x] Extra cases 13-24 and the extra ideas in `docs/ROADMAP.md`

## Test on your own PC
None of this can be checked where the game is built, because there is no graphics card, screen, speaker or pad there.
1. **Frame rate.** Options > Show frame rate. In a room, pause > *Measure this room*. Results are saved in `user://benchmark.txt`. Constitution Street, the seafront and the laundry on High at 1080p are the likely worst. The counter also says how many effects the game has given up to stay smooth.
2. **Look on High and Ultra**: bounced light, reflections in the wet lane, fog, skin.
3. **Hitches** when entering a room or first turning around.
4. **Mouse feel**: look speed, turning objects over, and picking the lock.
5. **Pad**: everything, including menus.
6. **Sound**: loudness, whether the music really thins during a good lie, whether the murmured voices are pleasant or annoying.
7. **Reading**: is the text large enough from where you sit?
8. **Driving**: weight, steering, and whether you can see enough over the dashboard. Take your hand off the wheel by pressing E.
9. **Pausing**: Esc during titles, fades, talk and driving.
10. **Pace and fairness**: was a deduction unfair, obvious or fiddly?
11. **Chess**: is he about right for a player rated 1000? That's an estimate from matches against another program.
12. **Walking people**: does anybody bump into furniture or look wrong up close?

## Decisions made for you
- **Original procedural assets**, made by scripts in `tools/`. The exception is the grain in 21 textures, which comes from CC0 photos (Poly Haven), recoloured to match. See `docs/ASSETS.md` for what could be swapped and where.
- **Painterly, slightly crooked people** instead of weak realism. Silas is the exception: he looks normal.
- **High preset with FSR 2 quality upscaling and dynamic resolution** by default, so the picture gives way before the frame rate does. If half size still isn't enough, reflections, bounce and fog go one at a time. Turn both off in Options for native resolution.
- **Everyone has a voice, and nobody is recorded.** Each person's voice is built as they speak, from their own pitch and timbre: low and round, dry and quick, breathy, hoarse. Lines fall at a full stop and rise at a question mark. Real recordings can be dropped in later at `assets/voice/<person>/<md5 of the line>.ogg`, and are used instead of the built one wherever they exist. Turn them down or off under Settings, Voices.
- **Clocks run while you walk and handle things**, not while you read, talk or link notes. Talking costs a set amount.
- **Reduced gore** keeps the event and hides the picture.
- **Case files are data.** A new case is one text file in `cases/`, compiled into `data/` by `tools/build_cases.py`. The two first cases are JSON only.
- **Esc always pauses.** On a page or in the notebook it closes that first. X or Backspace steps back from objects and talk. The game also pauses if you switch to another window.
- **Volume starts at 35%**, with a limiter so nothing can jump out.
- **You choose case order** from Rook's tray at the station. Main chapters open one after another; the smaller cases can be done in between. The last chapter ends the story, so do the others first if you want them. Some of them matter to it.

## For the next working session
Read `docs/PLAN.md`, `docs/ART_GUIDE.md`, then `SPOILERS.md`. Run `tests/run.sh` (about a minute). Pictures without a graphics card: `tools/shot.sh` for places, `tests/look.tscn` for screens. Regenerate assets with `tools/gen_*.py` (Python with numpy, scipy, scikit-image, pillow, bpy; ffmpeg for audio).
Never put solutions in this file, in commit messages or in chat.
