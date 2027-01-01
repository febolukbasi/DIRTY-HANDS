# First playtest, 1 Jan 2027

The player's first session on a real Windows PC: title, options, pause, and part of the opening. **Nothing here is built. Wait for their go.** Spoiler-free.

Verdict: "it's good, but it's not something I'd want to play currently", "not really playable yet". The problem is how the game is handled and introduced, so that comes before any new content.

**Good, leave alone:** no lag at all; the sound of walking; difficulty; length (shorter is fine, so stop padding cases); the Windows build runs; photo mode; the look of the UI in general.
**Not tried yet:** driving.

## What they said, and the cause

"Cause" is read from the code unless it says otherwise.

### A. Broken: first
| # | What they said | Cause | Fix |
|---|---|---|---|
| A1 | At the piano, "Play a note" is lit up but clicking does nothing | `hands.gd` `_menu` lights the first choice by itself, and `_input` keeps the last one lit after the mouse leaves. A click only counts if the cursor is exactly on the words | Mouse: light only what's under the cursor, and nothing otherwise. Keys/controller: light the chosen one, and the touch key presses it |
| A2 | "You have to go to the whole paper" after pressing E | The cursor starts mid-screen and the paper sits at the far right edge (`_place_panel`) | See B1 |
| A3 | "I cannot step back" | Not reproduced. Likeliest: in a conversation the step-away key (X) only skips the line while someone talks (`talk_ui.gd` `_process`). Esc pauses instead of stepping back, and nothing on screen says X | Step-away always leaves, from any line. Right mouse button steps back too. Always show the key. Test every way out of every screen |
| A4 | Lines move on by themselves | `hud.gd` `say` sets a timer, and `talk_ui.gd` goes on when the text runs out | Lines wait for a click. See B2 |
| A5 | The jacket isn't hung up properly | Seen in a picture: the coat floats in front of the wall and touches no hook. The hat does the same | Hang both from real hooks; look at every other coat, hat and hanging thing in the game |

### B. Handling
- **B1. Looking at things.** Replace the far-off paper with a short list right beside the object, near the cursor. Number keys 1-5 also choose. "Step back" always in the same place, with its key.
- **B2. Conversations like a visual novel.** Click to go on, never by itself. Buttons under the text: **Back** (earlier lines), **Auto** (off by default, with a speed slider), **Log** (the whole conversation), **Skip** (only lines already heard). "Back" only rereads; it doesn't undo a choice.
- **B3. Controls on screen.** A small strip at the bottom with the keys that work right now (walking, holding, talking, notebook). Can be turned off.
- **B4. Controls page.** A real list of every key, in the main menu, the pause menu and the options, with keys you can change.

### C. Menus
- **C1. Main menu** is sparse. Continue (with place and time), New game, Load game, Options, Controls, Credits, Quit. Plain words instead of "Go on", "Begin", "Leave".
- **C2. Save files.** Several slots, each with a small picture, the case, the place and the date; automatic saves listed separately; delete with a question first. Loading from the main menu and from pause. Today there are only three fixed slots (manual, quick, auto) and no load screen.
- **C3. Pause menu.** "Rain check" goes: put the game's name there. Resume, Save, Load, Options, Controls, Photo mode, Main menu, Quit to desktop. Each says exactly where it goes. "Measure this room" moves to the graphics options.
- **C4. Saving at the start.** Save and Load vanish whenever you aren't walking about freely (`pause_menu.gd` `free`), with one small grey line to say why. Load must always be there. Save should be there while looking at something; where it can't be, show it greyed out with the reason.
- **C5. Options.** Tabs: Graphics, Sound, Controls, Gameplay, Accessibility. Sliders with the number beside them:
  - volume, music, effects, voices: 0-100 in steps of 1 (effects jumps 0, 45, 90, 100 today)
  - field of view: 60-100 in steps of 1 (today only 60, 68, 76, 85)
  - look speed, text size
  - **brightness** (new), with a picture to set it by, offered on first start as well
  - a line explaining the option you're on, and "Back to defaults"

### D. The beginning
- **D1. "You just spawn into the deep end."** One card, 4.6 seconds, and you're standing in a room. Needs a proper introduction: who Silas is, what he does, why he's at this house, what's wanted of him. A short playable scene before the parlor (the newspaper office, the job handed to him, the walk to the door) instead of a wall of text. Skippable.
- **D2. A real tutorial inside that scene.** One thing at a time, and it waits until you've done it: look, walk, touch, turn over, write down, talk, go back over, notebook, step back. Now there's one line at the top for 13 seconds (`tutor.gd`), easy to miss.
- **D3. What am I doing?** A current task in the notebook, and on a key press ("Find out about Mr Lisle for the notice"). It states the job, never the clue, so the rule against pointing at evidence stands.

### E. Taste
- **E1. "The water that's flowing" is really annoying.** Confirmed by the player: the drops running down the main menu. Take them out and keep the blurred street lights, still (`assets/shaders`, the title's window shader). Leave the rain on windows in the rooms and the rain sound as they are.
- **E2. Voices are "just a robot", Silas too.** They're built from tones, not speech. Options: (a) off by default, with soft text sounds instead; (b) real generated speech from a free, properly licensed voice model, a different voice per person, made here and shipped as files. The game already plays a recording if there is one (`sound.gd` `voice`). (b) is what would fix it, but it needs a download site allowed, and may add a lot to the game's size. Until then do (a).

## Ideas of my own, for the same problem
1. The name of a thing and its key beside the dot: "E  Look at the piano".
2. Mark choices you've already asked as done, so a conversation never feels like guesswork.
3. A "where was I?" line when you load: case, place, current task (the recap exists; show it on the save file as well).
4. A short click, hover and page sound on every menu, and one look for all of them.
5. Notebook: a first-time walk-through of linking two notes, on two easy ones.
6. Double-check that everything works with only a mouse, only a keyboard, and only a controller.
7. Ask before quitting if the last save is more than a minute old.
8. Skip for every card and cutscene, by holding a key.
9. Go over every room for more floating or sunken objects like the coat: a test that lists anything touching neither floor, wall nor another thing.
10. Driving: a first drive with its own short lesson, and a "take me there" choice for people who don't want to drive.
11. Spoken-line volume and text speed shown as an example while you move the slider.
12. Let someone who has never seen the game play ten minutes, and write down every place they stop.

## Order and time (my working time, guesses)
1. A1-A5, what's broken: 30 min
2. B1-B4, handling and conversations: 1 h
3. C1-C5, menus, saves, options: 1 h 15
4. D1-D3, introduction and tutorial: 1 h
5. E1, E2(a), water and voices off: 15 min
6. Own ideas 1-9: 1 h
7. Tests, pictures of every screen, new Windows version: 30 min

About 5 h 30. Real voices (E2b) come on top: about 1 h, if the download site is allowed.

After steps 1-4: send a new version and ask for a second ten-minute try before doing more.
