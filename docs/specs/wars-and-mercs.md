# Wars and merc teams

Goal: give both corps a second, riskier way to gain ground, while running the city stays the main game. Matt approved the design on 2026-12-28. The numbers below live in `game/sim/rules.gd`.

- Each corp can have one merc team. Hiring costs $25M, each level costs $4M a quarter to keep, and training costs $25M and 5 materials, up to level 4. A team that can't be paid loses a level a quarter.
- The team follows one plan until it is changed. Press beats Raid, Raid beats Guard and Guard beats Press. During a war Press adds 1 anger a quarter in your own districts and Raid takes up to $8M a quarter. Guard adds 15 security, in peace too.
- From Q5 a corp with a team can declare war for $20M and that quarter's scheme. It picks what it wants: one of the other corp's districts, or up to $60M.
- Each quarter the score moves by 9 for each team level ahead, counting a better plan as one level, plus or minus up to 8 for luck. At 60 the war ends. After six quarters a score within 12 of zero is a draw.
- A defender who wins is paid up to $60M. Anger rises by 2 more a quarter in both corps' districts during a war, and no new war can start for five quarters after it.
- One alert a quarter says how the war is going. The rival hires, trains, changes plans and declares war under the same rules.

Limits: one team, no named mercs, no ending a war early by deal. Fighting for votes comes with elections.

Done when: the rules above work for both corps; saved games keep a war; every quarter of a war has exactly one alert; the player can do all of it on the screen; and in simulated games starting wars is neither required nor pointless.

How to test: play one game to the end on a phone, fight one war and change plans at least once during it. Automated tests cover the rules, the rival and saving.
