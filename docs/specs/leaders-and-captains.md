# District leaders and merc captains

Each district a corp owns has a leader, and each merc team has a captain. Both gain experience, and every new rank gives one point to spend on a skill. The rival's leaders and captains work the same way.

Claude chose this design and every number in it. Matt asked for merc upgrades like those in Total War: Rome 2, and asked whether districts need leaders. Matt will judge both by playing.

## Rules

A leader arrives with the district and leaves when it changes hands. A captain arrives with the first level of the team and leaves with the last one.

Ranks take 4, 10, 18, 28, 40 and so on experience in total. There is no top rank, so the same rules suit longer games and more cities.

| Who | Earns experience from |
|---|---|
| Leader | 1 each quarter that the district stays under 50 anger, 2 for a finished upgrade |
| Captain | 1 each quarter of peace, 3 each quarter of war, 2 for finished training, 5 for a war won |

Skills lie on three paths of three. Each one needs the skill before it on its path. Points can be saved, and skills can't be changed.

| Leader | First | Second | Third |
|---|---|---|---|
| Product strategy | 6% more income | 8% more income | 12% more income |
| Community care | 1 less anger a quarter | apology pop-ups take off 10 more anger | 2 less anger a quarter |
| Development | upgrades cost 20% less cash | upgrades take one quarter less | 2 power |

| Captain | First | Second | Third |
|---|---|---|---|
| Field operations | 3 war score a quarter | 4 war score a quarter | 5 war score a quarter |
| Asset recovery | $4M less upkeep | raids take $6M more | wars won pay $30M more |
| Client protection | 8 security in every district | wars add 1 less anger | wars lost cost half as much |

## Screens

The district strip has a Leader cell, and the merc screen has a row for the captain. Both open a screen with the three paths. The recap says when somebody reached a new rank, and its line opens that district or the merc screen.

Everyone has a portrait and one line from their staff file, in `game/sim/people.gd`. The strip, the rows and their own screen show the portrait. None of them is a real person. `art/portraits/portraits.py` makes the pictures with Z-Image-Turbo, which is free and runs without a graphics card.

## Changing it

All skills are in `game/sim/skills.gd`, and experience is in `rules.gd`. To take leaders out, leave `District.leader` empty. Every rule already copes with that.
