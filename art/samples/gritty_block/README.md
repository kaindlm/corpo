# Gritty block samples

One sample block for each income level and one building for each company, in the realistic look Matt chose on December 27, 2026. The game uses the 30 blocks, the police stop and the ads of the levels and of the two corps you can play. `images/areas.png` shows all six from the game's camera angle, and `images/compare.png` shows the Low block beside the older city look.

- `textures.py` makes nine worn surfaces. `photos.py` then replaces all but the cloth with CC0 photo textures from Poly Haven, listed in `photo-licenses.csv`.
- `ads.py` makes four scrolling ads and four billboards for each level and company. The companies and their lines are in `docs/world.md`.
- `high.py`, `high_middle.py`, `middle.py`, `low_middle.py`, `low.py` and `slums.py` each build one block and use Blender to work out its soft light, which is stored at each corner. Each writes a `.bin` file, which is not committed. Add a number to change the light samples; the committed blocks use 128.
- `skins.py <name>` builds one of the 24 other looks, such as `tram_plaza`, so that each income level has five. The looks are in the `skins_*.py` file of their level, and `images/skins.jpg` shows all 30. Packing one also makes the simpler version that is drawn when the camera is far away, by leaving out everything narrower than 20 centimetres.
- `companies.py <name>` builds the building of one company from `docs/world.md`, such as `gristwell` or `tres_sombras`, on a small lot of its own. The six corps you can play are in `headquarters.py`, and `lot.py` holds the lot. `images/companies.png` shows all 16. They have between 16,000 and 40,000 triangles each.
- `industry.py <name>` builds `power_plant` and `factory`, the two main buildings of the game that belong to no company. The game bakes them with 128 samples. The packed models of the five main buildings go to `assets/city/buildings/`.
- `events.py <name>` builds the vehicles and people of one street event: `police`, `ambulance` or `fire`. Pack it like a level, then see it with `render.sh gritty low fire`. The walking people, lights, flames and water are made in `street_life.gd`.
- `block.py` and `parts.py` hold the shapes the blocks share.
- `render.sh pack <level or company>` turns a `.bin` file into the meshes in `assets/city/blocks/`, or for a company in `game/prototypes/gritty_block/companies/`. The shaders are in `game/city/` and the phone test app in `game/prototypes/gritty_block/`.
- `render.sh gritty <level or company>` renders the picture. Add `120` to save 120 video frames as well, or `cost` to compare the effects. `render.sh current` renders the older look and rewrites `plan.json`.

| Block | Triangles |
| --- | --- |
| High | 86,888 |
| High-middle | 82,564 |
| Middle | 69,300 |
| Low-middle | 90,016 |
| Low | 105,976 |
| Slums | 109,112 |

## Measured on a phone

Matt's Galaxy S23 on December 28, 2026, one run, with copies of the Low block and every effect on: 73 frames a second with 1 block, 76 with 2, 60 with 4, 51 with 6 and 48 with 9. With 9 blocks, turning off live shadows raised that to 78. Turning off reflections, steam and glow, or rain and color grading changed it by 2 at most. No cheaper phone has been tested.
