# Roadmap (spoiler-free)
Written 30 Dec 2026. The player said go on 31 Dec. Items 1 to 12 are done; 13 is next.
Read this and "Where to pick up" in `PLAN.md`; that is enough to start. Solutions are in `SPOILERS.md`.
Times are my own working time, and are estimates.

**Next up: `docs/FEEDBACK.md`**, the player's first playtest (1 Jan). It comes before anything below. Wait for their go.

## Order of work
Commit and push after every numbered item. Each one leaves the game playable, so it is safe to stop after any.

| # | Item | Time | Done when |
|---|---|---|---|
| 1 | Measure and slim (O1, O2, O3 below) | 30 min | smaller models, same look in before/after pictures |
| 2 | Lesser killer: Mr. Tuesday | 25 min | every outcome reached, only the true theory fits |
| 3 | The Tailor | 25 min | same |
| 4 | The Landlord | 25 min | same |
| 2b | **The chess killer** (player's request, 31 Dec; he plays at about 1000 on chess.com, measured): a fifth lesser serial killer. A real, playable chess board against the suspects; how they play is evidence. Winning earns something; never required, so non-players can solve it too | 45 min | legal chess, both routes solve it |
| 5 | The Understudy (last: it leans on the main case) | 25 min | same |
| 6 | Main chapters 1-4 | 1 h | each can be finished or failed, and the story goes on |
| 7 | The offer and the double life | 45 min | refuse, accept and pretend all play through |
| 8 | Main chapters 5-8 | 1 h | all three routes reach the last chapter |
| 9 | Endings and Silas's final obituary | 45 min | the test robot reaches every ending |
| 10 | City: driving to cases, traffic, routines, day/night, weather | 1 h | a drive across town without a loading stall |
| 11 (done) | Staging for the five older cases | 30 min | every theory tried, only the true one fits |
| 12 | Better textures if the hosts get allowed, Windows build, polish | 30 min | build made; player tests it |
| 13 | The crazy version (its own table below) | 5 h | one at a time |

The offer (7) sits between the chapters because chapters 5-8 depend on the answer.

## The crazy version (confirmed by the player, 31 Dec: "I also want the crazy version")
Build in this order, once items 1-12 are closed. Test, commit and push after every line. Premises are in `PLAN.md`, answers in `SPOILERS.md` 8b.

| # | What | Time | Status |
|---|---|---|---|
| C1 | "Story so far": a recap in Silas's voice when a save is loaded | 15 min | done |
| C2 | First impressions: a one-line obituary for anyone you meet | 20 min | done |
| C3 | Letters page in the newspaper, about your last case | 15 min | done |
| C4 | One thing moved in the apartment, and nothing says so | 15 min | done |
| C5 | Say it wrong on purpose, and see who corrects you | 25 min | done |
| C6 | Cases 13 and 14: The Understain, Dead Air | 24 min | done |
| C7 | Cases 15 and 16: The Twelve O'Clock Widow, A Good Address | 24 min | done |
| C8 | Cases 17 and 18: Second Helping, The Quiet Carriage of Bees | 24 min | done |
| C9 | Cases 19 and 20: Lot 19, The Man Who Won Twice | 24 min | done |
| C10 | Cases 21 and 22: Fog Signal, Understudies' Night | 24 min | done |
| C11 | Cases 23 and 24: Paid in Full, Last Orders | 24 min | done |
| C12 | Full recheck: every test, every new room in pictures, new Windows build | 60 min | done (pictures on Low only; Windows build loads here but has never run on Windows) |

Every new case needs what the first twelve have: three clues per conclusion, a staged theory only the truth fits, set dressing, and a different puzzle.

## Working faster
- Write two cases at a time, then do models, people, import and tests once for both.
- Design on paper first: culprit, three clues per conclusion, `@recon` truth and misfits. Then write the case file in one go.
- Reuse rooms and props before modelling new ones; aim for at most 8 new models a case.
- While writing, test only the case in hand; run the full `tests/run.sh` before each commit.
- Pictures: one job at a time, four views a job, new rooms only.
- Main chapters should use the same case file format. Extend the compiler once, at item 6, not per chapter.

## Optimization
Done 31 Dec: people models halved (292 to about 150 MB; no visible change), textures compressed with mipmaps (about 510 to 170 MB on the card), places load in the background, shadow budget per preset, still faces and people behind you cost less. Godot already draws repeated props together, so O4 isn't needed.
**Measured 31 Dec, without a graphics card.** `tests/cpu.tscn`: scripts and physics take under 0.6 ms a frame in all 64 places (16.6 is the budget). `tests/budget.tscn`: from the door, the street is about 235 draw calls and 214k triangles plus as much again in shadows; station, agency and apartment are lighter. So geometry and scripts aren't the risk; the lighting effects are (SDFGI, reflections, fog, soft shadows).
What the game does about that: it lowers the 3D size first, and if half size isn't enough it gives up effects one at a time (`Builder.ease`, `Perf.next_ease`). The frame counter shows how many are off.
**All 90 places counted 1 Jan (High):** at most 212k triangles, and under 950 draw calls with shadows everywhere but the laundry (1,890, seven lamps over one room and a car). Graphics memory about 250 MB and flat from place to place. When a card can't keep up, the farthest lamps now stop casting shadows too.
Frame rate has still never been measured on a real graphics card. "Measure this room" in the laundry, the street and the train platform will tell us.
Still open: O7 baked light, O8 city in blocks. The rest is done or turned out not to be needed.

- **O1. Slim the models.** Find the biggest files; cut triangles nobody can see, and share repeated parts. Keep faces and examinable objects detailed.
- **O2. Lighter distant versions** of people and large props; check that Godot's automatic LOD is on for every import.
- **O3. Load in the background** during the title card, so changing place never freezes.
- **O4. Draw repeats together** (MultiMesh): windows, bricks, chairs, bottles, parcels, street furniture.
- **O5. Shadow budget:** only the few lamps nearest the player cast shadows; the rest fade theirs out.
- **O6. Warm up shaders** behind the title card, so the first look at rain or glass doesn't stutter.
- **O7. Baked light** for indoor rooms whose lamps never change; SDFGI stays for the street. Try one room, compare, then decide.
- **O8. City in blocks:** load the next block while driving, drop the one behind, simple fronts for far streets.
- **O9. Sleep what is out of sight:** faces, breathing, cloth and routines update rarely when unseen.
- **O10. Rain by quality level:** drops, ripples and reflections each get their own cheaper Low and Medium version.
- **O11. A frame budget test:** count triangles, lights and draw calls per scene, and fail the tests if a scene goes over.

## New ideas
Marked S (under 20 min), M (up to an hour), L (more).

**Being Silas**
- S: *First impressions.* Write a one-line obituary for anyone you meet. The game keeps it, and it can look foolish later.
- S: *Say it wrong on purpose.* State a false detail and see who corrects you.
- M: *Coat pockets.* What you carry is real and limited, and people can notice a bulge or a smell.
- M: *Case files you wrote yourself.* Court reads out your own notebook wording.

**A city that remembers**
- S: *Letters page.* Readers write to the paper about your last case, and some are wrong in useful ways.
- S: *Tab at the cafe.* The owner's mood, prices and gossip follow your reputation.
- M: *Favours.* People you helped, or ruined, turn up in later cases as witnesses.
- M: *Rook's own notebook.* You can sneak a look at what she has written about you. She may know you did.
- M: *The rival's column.* He solves your open cases in print, almost correctly.

**Unease**
- S: *One thing moved.* Rarely, one object at home is not where you left it, and nothing says so.
- S: *Wrong number.* The phone rings at home; what you hear depends on how you work.
- M: *Quiet nights.* A night with no case, only the apartment, the rain and your own bad ideas.

**Comfort and replay**
- S: *Story so far.* A short recap in Silas's voice when you load an old save.
- S: *Photo mode*, usable while paused.
- M: *Cold case mode.* Replay a finished case with no hints and a stricter court.
- L: *Case-maker guide*, so the player can write a case in one text file.

First picks, for most effect per hour: first impressions, say it wrong on purpose, letters page, one thing moved, story so far.

## Needed from the player
- "Measure this room" on High in three places: the laundry, the street and the train platform. Also the graphics card's name.
- One small case timed, with a note on whether it felt fair.
- Whether the car, lock picking and starting volume feel right.
- Later, a yes to allowing the free asset sites, for better textures and sounds.

## Movement gap (found 31 Dec, the player asked)
People blink, breathe, look at you, move their mouths and show tells, but they stand or sit where the case puts them. Nobody walks and hands hardly move while talking. Do this right after the current killers, before the main chapters:
1. A walk cycle on the existing bones, people going from place to place in a room (scene data: `goes`), and entering or leaving.
2. Hand gestures while speaking, by mood: open, point, count, wring, wave off. Used hands show tells too.
3. (done) Silas's own hands: `tools/gen_arms.py` makes them, `scripts/play/arms.gd` moves them, `tests/look.tscn part=arms` takes their picture.

## Off-the-shelf tools: what was looked at, and why most of it isn't here

A list of twenty game-development repositories was suggested (31 Dec). Almost all of it is a
browser/JavaScript stack and cannot be used in a native Godot 4 game; where it can, Godot
already ships the mature version. Recorded so nobody evaluates it twice.

| Suggested | Verdict here |
| --- | --- |
| Three.js, Babylon.js, PlayCanvas, LittleJS, Q1K3 | Engines. We are on Godot 4.8, Forward+. Not applicable. |
| Rapier (physics) | Godot ships Jolt, which we already use. |
| pmndrs/postprocessing | Godot's WorldEnvironment does bloom, DoF, grading, grain; already in the quality presets. |
| LYGIA shaders | **Licence is not permissive.** Do not use: this project is CC0/original only. |
| WebGL fluid, Spark (gaussian splats), Procedural Terrains, EZ-Tree | Web/GPU-web only, or need an asset pipeline we don't have. Our trees and terrain are generated in `tools/gen_models.py`. |
| WaveFunctionCollapse | **Worth doing.** The algorithm (not the code) suits generating varied city blocks and filler interiors instead of placing every building by hand. Done: `scripts/world/district.gd` uses the idea for the streets on the way to a case; MIT, and a from-scratch solver is about 120 lines of typed GDScript. |
| ZzFX | Same idea as our own synthesis: sounds are generated in `tools/gen_audio.py`, voices in `scripts/world/voice_synth.gd`. |
| Camera Controls, anime.js, nipplejs, Trystero, vite-plugin-singlefile | Web UI, mobile joystick, P2P, web bundling. None apply to a single-player desktop build. |

The point behind the list is right and is already the rule here: prefer the engine's own mature
systems and properly licensed assets over writing everything from scratch, and check the licence
before anything ships.

## Sense check done 1 Jan, 01:35 Amsterdam (after the last content change)
All tests pass. Every case is in the tray, in SPOILERS.md and has an ending for every verdict. Shared surnames between unrelated people removed; the build refuses two people, two places or two models with one id. Traffic keeps left.

## Depth
Every smaller case got a second round of questions on 1 Jan (about ten each): what suspects say about each other, and more small slips. They now hold 7-10 minutes of talk each, up from 4-6. With the searching, theory and hearing that is probably 15-30 minutes, which is a guess: nobody has timed one. If a real playthrough runs short of 20, the next things to add are a second conversation after the key clue, and one more thing to do by hand.


## Missing from the brief (found 1 Jan, in build order)
- [x] (understudies) Steal a body, drive it in the passenger seat, talk past a checkpoint (the road: `scripts/play/road.gd`)
- [x] Search a stomach for a swallowed key (paid_in_full)
- [x] Impersonate a priest (regrets)
- [x] Blackmail somebody (pockets)
- [x] Plant evidence in more places (second_helping, bees)
- [-] More talk in ch5: left short on purpose. It's a quiet chapter with one person to talk to
- [x] Daily routines: everybody outside already kept hours; the station's people now do too
- [ ] Baked lighting, if High lags on the player's PC
Extras: [x] the rival's column (`pell` in data/main.json), [x] photographs from the pause menu, [x] letters from people you helped or ruined (`witnesses`), [x] the bottom drawer: closed cases again, harder (`State.begin_replay`).
