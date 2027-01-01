# Decisions

| Date | Decision | Reason |
| --- | --- | --- |
| 2026-12-27 | Matt chose a public repository | Free builds, and GitHub can block changes that fail checks |
| 2026-12-27 | Matt set free and open source tools as a requirement | Applies to every tool and asset |
| 2026-12-27 | Godot 4.8 and Blender, Android first (Claude's recommendation) | Open source, scriptable by agents, free to test on Matt's phone |
| 2026-12-27 | `com.example.corpo` as a temporary app ID | Must change before any store upload, and is permanent after that |
| 2026-12-27 | The game starts with one mega city | Matt's choice from three directions; it can grow to more cities later |
| 2026-12-27 | Buildings use the detailed style in `art/samples/building_styles` | Matt's choice from three samples, with a slow scrolling ad |
| 2026-12-27 | Music follows the calm sample | Matt's choice from three samples |
| 2026-12-27 | The first playable city is locked to portrait (Claude's choice) | The panels are made for one hand; landscape can come back later |
| 2026-12-27 | Godot's Compatibility renderer on phones instead of Mobile (Claude's choice) | Matt's building sample and the screenshot check use it, and the Mobile renderer shows the same scene with different brightness |
| 2026-12-28 | The game runs in landscape instead of portrait | Matt's request. The layout is in `docs/specs/interface.md` |
| 2026-12-27 | The city uses the realistic, gritty look in `art/samples/gritty_block`, with clean, high-income areas as well as run-down ones | Matt's choice after seeing the sample block; how much of it a phone can draw is still being measured |
| 2026-12-28 | Every area has one of six income levels, from High to Slums, with four or five building skins each, and an area's level can change during a game | Matt's choice, to reduce repeats and to show what the player's prices do to people |
| 2026-12-28 | The companies, ad lines and skins in `docs/world.md` | Matt approved Claude's draft; the names still need a trademark check before release |
| 2026-12-28 | No live shadows in the full city view (Claude's recommendation) | On Matt's phone, nine blocks ran at 48 frames a second with them and 78 without |
| 2026-12-28 | The advisor is a hologram that only says what the player is short of | Matt's choice, instead of advice on strategy |
| 2026-12-29 | The game lowers the city's detail by itself when a phone is too slow (Claude's choice) | The full city hasn't been measured on a phone, and slower phones than Matt's need it |
| 2026-12-29 | The advisor also walks a new player through the first game | Matt missed the election and where to hire mercs. It shows what exists and where to tap, and still gives no advice on strategy |
| 2026-12-29 | The advisor is a realistic hologram woman, animated from one picture (`art/advisor/face.png`) instead of a 3D model | Matt made the picture with ChatGPT and approved the animation; five drawn or 3D faces didn't work. OpenAI's terms give Matt the output. She looks close to Microsoft's Cortana, so her hair and suit should change before a public release |
| 2026-12-29 | Each kind of district has three branches, and the pick at level 2 is for good | Matt chose three over two, with Rome: Total War as the example. What the branches do is Claude's design |
| 2027-01-01 | The advisor speaks with the Kokoro 82M voice (Apache 2.0), recorded ahead by `art/advisor/speak.py` | Matt agreed to try a free computer voice. Recording it means the model stays out of the app |
| 2027-01-01 | A shader bends one picture of the advisor while the game runs, instead of playing filmed sheets (Claude's choice) | Her lips follow the voice, a new line only needs a small sound file, and 13 MB of pictures are gone |
| 2027-01-01 | Building, upgrades, research and merc training take whole quarters and are paid at the start | Matt's request for a sense of progress. Times are short counts of quarters, tied neither to one city nor to 24 quarters, because the game will grow past both |
| 2027-01-01 | One leader per district and one captain per merc team share one skill system (Claude's choice) | Matt asked for both. One system is less to learn, and leaders can go without touching the mercs |
| 2027-01-01 | Saved games from before build times can't be continued (Claude's choice) | Nearly every rule changed, and no version has been released |
| 2027-01-01 | The corp and its advisor are always serious; the humor is in what they do | Matt's rule for all text. Details are in `docs/specs/community-relations.md` |
| 2027-01-01 | Leader portraits come from Z-Image-Turbo (Apache 2.0), made ahead by `art/portraits/portraits.py` (Claude's choice) | Matt asked for portraits. It is free, runs without a graphics card, and stays out of the app |
