# Music samples

Three 30-second loops, so Matt can pick a mood for the game. Nothing here ships in the game.

| File | Mood | Speed |
| --- | --- | --- |
| `calm.ogg` | Slow and a little lonely, for building the city | 80 beats a minute |
| `tense.ogg` | A driving pulse, for corp wars and takeovers | 112 beats a minute |
| `hold_music.ogg` | Cheerful bossa nova, as if the city has you on hold | 128 beats a minute |

`python art/samples/music/build.py` makes them as WAV files in `build/music/`, using only NumPy. The OGG files were made from those with `ffmpeg -i calm.wav -c:a libvorbis -q:a 6 calm.ogg`.
