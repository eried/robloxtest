# Catch an Egg!

Catch falling eggs, hatch cute animals, grow your zoo. For kids 5 to 10, no reading needed, nobody can steal anything.

## Store text

**Name:** Catch an Egg!

**Description:**
Eggs are falling from the sky! 🥚 Run under the shadow and catch them, carry them home on your head and hatch them in your nest.

🐣 Hatch 16 cute animals, plus a secret one
💰 Your animals fill your coin pot, even while you are away
🧺 Bigger basket, faster shoes, quicker nest
🌈 Golden Sun and Rainbow Rain make shiny and rainbow animals
🥚 The Big Egg lands: bounce on it with everyone for a better prize
🐈 Find Pianka the black cat when she runs by
🎁 A present egg every day

Kind and fair: no stealing, no trading, no paid random items.

**Genre:** Simulator · **Age:** All ages · **Max players:** 8 · **Devices:** computer, phone, tablet, console, VR

Controller: X taps the egg in the nest, Y flies home, D-pad up opens the Zoo Book (L1/R1 switch pages, B closes). In VR the trip home is a quick fade and the camera is never moved for you.

## Make it live

1. In Creator Hub, create a new experience (or publish an empty baseplate from Studio).
2. In Creator Hub, open the API key used by this repo and add the new experience to its permissions:
   - universe-places: write
   - universe: write
   - asset-permissions: write (for the sounds)
3. Put the experience ids in `zoo/publish.json` (place id from the game page URL):
   ```json
   { "universe": 1234567890, "place": 9876543210 }
   ```
4. Push. The workflow playtests, uploads sounds, publishes, sets the name and restarts servers.
5. In Creator Hub, Places > Access, set the server size to 8 (one zoo per player).
6. Run the workflow by hand with "Make the game public" when ready.

Until the ids are set, every run still builds the place file, kept as the `CatchAnEgg-place` artifact on the workflow run (open it in Studio and publish by hand if you like).

Icon and thumbnails: `zoo/art/icon.png`, `zoo/art/thumbnail.png`, `zoo/art/thumbnail2.png` (upload in Creator Hub, Places > Thumbnails).

## Build

- `zoo/src`: server, client and shared Luau (Rojo project `zoo/default.project.json`).
- `zoo/tests/zoo.spec.luau`: bot playtest in a mock engine, `lune run tests/zoo.spec.luau` from `zoo/`.
- `zoo/tools/make_music.py`: music written as MIDI, rendered with FluidSynth and the FluidR3 GM soundfont.
- `zoo/tools/make_sfx.py`: sound effects and animal voices in one sprite. Pianka's meow comes from Find Pianka.
- After changing audio, set its id in `Config.Sounds` back to 0 so CI uploads the new file.
