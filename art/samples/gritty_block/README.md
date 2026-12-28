# Gritty block sample

One block of the city look sample, rebuilt to look realistic and worn, so Matt can compare the two. Matt liked it on December 27, 2026, and wants clean, high-income areas in the same style as well. It does not ship in the game. `images/compare.png` shows both from the same camera angle.

- `textures.py` makes nine worn surfaces. `photos.py` then replaces all but the cloth with CC0 photo textures from Poly Haven, listed in `photo-licenses.csv`.
- `block.py` rebuilds the block listed in `plan.json` and uses Blender to work out its soft light, which is stored at each corner. It writes `block.bin`, which is not committed.
- `uptown.py` builds the high-income block on the same lot with cleaner surfaces, and writes `uptown.bin`. Add `ads` to remake its ads. `render.sh pack uptown` and `render.sh gritty uptown` then work as below. It has about 87,000 triangles.
- `render.sh pack` turns `block.bin` into the meshes in `game/prototypes/gritty_block/`, which holds the scene, its shaders and the phone test app.
- `render.sh gritty` renders the picture, `render.sh gritty 120` also saves 120 video frames, `render.sh gritty cost` compares the effects, and `render.sh current` renders the older look and rewrites `plan.json`.

The block has about 105,000 triangles. Drawing one frame takes about 296,000, as shadows and reflections draw much of the block again. That is one block, so a whole city needs simpler distant blocks.

Time for one frame on the workspace's processor, which has no graphics chip, so only the order means anything: everything 1,362 ms, without live shadows 731, without steam and glow 1,271, without reflections 1,288, without rain and color grading 1,321. None of this has been measured on a phone.
