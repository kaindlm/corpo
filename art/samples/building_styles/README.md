# Building style sample

Matt chose this detailed style on December 27, 2026, over low-poly and neon line versions of the same building. New buildings should match it: stained concrete, lit rooms, air conditioners, balconies, neon trim, a tall scrolling ad and power lines. The ad takes 16 seconds to scroll through once.

`detailed.glb` has 4,966 triangles, 9 materials and three 1024 px wall textures. It has not been measured on a phone, and it does not ship in the game.

Rebuild it with `python art/samples/building_styles/build.py`, after `tools/setup.sh --art`. Render it with `art/samples/building_styles/render.sh`.
