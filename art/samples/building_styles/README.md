# Building style samples

One building in three looks, so Matt can pick the style for the rest of the city. Nothing here ships in the game. Images are in `images/` and were rendered in Godot with the renderer that old phones use.

| Style | Triangles | Materials | Textures |
| --- | --- | --- | --- |
| `low_poly.glb` | 3,418 | 13 | The ad only |
| `detailed.glb` | 4,966 | 9 | The ad and three 1024 px wall textures |
| `neon_line.glb` | 4,034 | 6 | The ad only |

Rebuild the models with `python art/samples/building_styles/build.py`, after `tools/setup.sh --art`. Render them with `art/samples/building_styles/render.sh`.
