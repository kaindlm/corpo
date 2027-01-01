# Community relations

Matt asked for more, and more expensive, ways to manage anger, ending with one that can backfire. Claude chose the numbers.

The Community cell on a district's strip opens a full screen with four programs. A district can start one program a quarter.

| Program | Cash | Also uses, for each level | Anger | What else it does |
|---|---|---|---|---|
| Apology pop-ups | 1× | 1 influence | 15 less | Skills and research can add to it |
| Charitable donation | 2.5× | 1 influence | 25 less | The corp owns the foundation, so 30% of the cash comes back next quarter |
| Wellness program | 3× | 3 science | 10 less now, 6 less in each of the next 3 quarters | Can't run twice at once |
| Relocation program | 4× | 2 influence | 50 less | 3% of residents leave. It can backfire |

1× is $10M, $18M, $28M or $38M, by the district's level. Lagoon Network pays 10% less and Ninth Bridge Robotics 10% more.

A relocation backfires 35% of the time in a district with the base security of 20. Each extra point of security takes half a percent off, down to 10%. When it backfires, anger rises by 20 there and by 8 in the corp's other districts.

The rival uses the same programs. It apologizes first, pays for more when that isn't enough, and only relocates people when a district is on strike and the risk is below 30%.

The numbers are in `Rules.PROGRAMS` and the constants around it, and the rules in `game/sim/relations.gd`.

## Wording

The corp and its advisor are completely serious and believe they improve people's lives. The humor is in what they do. So the game never says "squeeze", "harsh" or "scheme" to the player: services are "more advanced", and actions against the rival are "initiatives".

How to test: let a district pass 50 anger and try each program on it. Say if the relocation risk feels fair, and if any program is never worth its price.
