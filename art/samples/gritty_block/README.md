# Gritty block sample

One block of the city look sample, rebuilt to look realistic and worn, so Matt can compare the two. It does not ship in the game. `images/compare.png` shows both from the same camera angle.

- `textures.py` makes nine worn surfaces: concrete, brick, plaster, rust and so on. `photos.py` then replaces all but the cloth with CC0 photo textures from Poly Haven, listed in `photo-licenses.csv`.
- `block.py` rebuilds the block listed in `plan.json` and uses Blender to work out its soft light, which is stored at each corner. It writes `block.bin`, which is too big to commit, so run this before rendering.
- `scene.gd` and `shaders.gd` add what is live: smog, rain, steam, wet reflections, a searchlight and moving shadows.
- `render.sh gritty` renders the picture, `render.sh gritty 120` also saves 120 video frames, `render.sh gritty cost` compares the effects, and `render.sh current` renders the older look and rewrites `plan.json`.

The block has about 105,000 triangles, or 190,000 with the copy used for reflections. Drawing a frame takes about 380,000, as shadows draw much of the block again. That is one block, so a whole city needs simpler distant blocks.

Time for one frame on the workspace's processor, which has no graphics chip, so only the order means anything: everything 1,362 ms, without live shadows 731, without steam and glow 1,271, without reflections 1,288, without rain and color grading 1,321. None of this has been measured on a phone.
