# City look sample

An improved version of the detailed style, shown on a whole city from the game's camera angle. It waits for Matt's choice and does not ship in the game.

What it adds to the single building sample:

- Signs light the walls, roofs and streets around them. The light is painted into two small maps, so the city has one real light however many signs it has.
- Wet streets reflect the buildings and signs, using a mirrored copy of the city below a see-through street.
- Three kinds of wall, with rooms that have furniture, people and blinds.
- Eight ads, shops, markets, traffic, people, power lines, steam and rooftop clutter.

The zoomed out picture draws about 352,000 triangles and the closer one about 237,000, including shadows and reflections. Matt's Galaxy S23 drew about 570,000 plain triangles smoothly, but this scene has not been measured on a phone, and its textures, glow and see-through layers cost extra.

`build.py` makes the textures, after `tools/setup.sh --art`. `render.sh` renders both pictures to `build/city_look/`.
