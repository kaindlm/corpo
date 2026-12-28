# Music sample

Matt chose this calm mood on December 27, 2026, over a tense one and a hold music joke. New music should match it: slow pads, soft bass and electric piano at 80 beats a minute. `calm.ogg` is a 30-second loop and does not ship in the game.

`python art/samples/music/build.py` makes it as a WAV file in `build/music/`, using only NumPy. The OGG file was made from that with `ffmpeg -i calm.wav -c:a libvorbis -q:a 6 calm.ogg`.
