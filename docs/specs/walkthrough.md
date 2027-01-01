# Walkthrough

Goal: in a first game, the advisor brings up each part of the game when it starts to matter and lights up where to tap. After almost a full game on 2026-12-29, Matt hadn't followed the election or found where to hire mercs. Matt approved this the same day.

She talks like a person showing a colleague around, in full sentences. Matt asked for this on 2027-01-01, because the first short lines sounded choppy and creepy. She is completely serious and believes the corp makes people's lives better. Any joke is in what the corp does, never in her tone.

## Steps

| When | What the advisor says | What lights up |
| --- | --- | --- |
| Q1, first alert | Hello, Director, and congratulations on your promotion! My name is Perpetua, and I’m here to help you get acquainted with your new position. / You’re now in charge of our work in Port Clause, where we make people’s lives better every single day. / The city is divided into nine districts. Once seven of them belong to us, Port Clause is ours, and everyone can finally relax. | The districts to win |
| Q1, first alert | The board of directors takes a warm interest in your work. Every year it sets a target for what we should earn in a quarter. / The board is also very patient. It has never let a director go before the third missed target. | The board target |
| Q1 | Let me show you around. The highlighted district is already ours, and its residents are delighted about it. / Please tap the highlighted district to open it, and we’ll take a closer look together. | The first district |
| Q1, own district open | Here you can see the name of the district, what it earns us each quarter, and a small flame. / The flame shows how much anger there is in the district. When it grows too large, residents start to protest, and we earn less. | The district's name, income and anger |
| Q1, own district open | These are our services. Each one was carefully designed to make daily life here a little better. / The more advanced plans earn us more. Some residents need time to appreciate all the benefits, so anger grows faster with those. | Its services |
| Q1, own district open | Why don’t you try it yourself? Choose a different plan for this district. You can change it again whenever you like. | Its services |
| Q1 | Some districts don’t belong to anyone yet, which must be very hard for the residents. / Those are the ones with a dashed outline. Please tap one of them, and we’ll see what we can do. | Every district for sale |
| Q1, district for sale open | This is what it costs to welcome the district into our family. You can buy it as soon as we have the money, and we’ll let the residents know. | Its price |
| Q1 | Up here you’ll find everything that keeps our company running, such as science, materials, influence and power. / If you’re ever unsure what one of them is for, just tap it, and you’ll get a short explanation. | The figures at the top |
| Q1 | This is our laboratory, where the top scientists in the world are constantly working on new ways to build a better world. / Right now it’s waiting for its next assignment. Please open Research and choose a project that speaks to you. | Research |
| Q1 | That’s everything for your first quarter, Director. You’re doing wonderfully. / When you’re ready, tap the highlighted button to end the quarter. I’ll be right here when the next one begins. | The main button |
| Q2, first recap | Welcome back! Every quarter begins with a report on what has happened in the city since the last one. / You’ll find our finished projects here, along with any news about the competition. Take all the time you need. | The recap |
| From Q2, once one can be paid for | I have good news. We can now afford to upgrade one of our districts, and I can’t think of a better gift for its residents. / Open the highlighted district and tap Upgrade, and I’ll explain how it works. | The district, then its upgrade |
| That district open, at level 1 | Every district can develop in one of three directions, and its first upgrade decides which one. / That choice is permanent, so please take a moment to read about all three before you decide. | Its upgrade |
| Once one is being built | Construction has begun! It will take a few quarters, and the district shows you how many are left. | The district, with the quarters left |
| First district at level 2 | Congratulations, one of our districts has reached level two! We can now offer its residents an even more advanced plan. | The district |
| A leader has a point to spend | Each of our districts has a leader who looks after it for us. This one has gained enough experience to learn a new skill. / Open the district and tap its leader to choose one. We believe in investing in our people. | The district |
| The captain has a point to spend | The captain of our mercs has gained enough experience to learn a new skill. Tap Mercs to choose one. | Mercs |
| From Q3 | You may have noticed that we’re not the only company in Port Clause. Our competitor also claims to make people’s lives better. / Tap the highlighted button to see how the competition is doing, and what we can do about it. | Rival |
| From Q4, in peacetime | Now let’s talk about safety. Mercs are trained professionals who protect our districts, and sometimes other people’s districts. / You can hire a team under Mercs. It takes a quarter to arrive, so please let me show you where that is before we ever need one. | Mercs |
| The quarter before an election, and its own | There’s an election coming up. We believe deeply in democracy, which is why we contribute to it so generously. / Under Election, you can decide how much influence we spend on helping voters make up their minds. | Election |
| First protest, once an apology can be paid for | Some of our residents have gathered in the street to share their feedback. There are signs, and a few of them are quite creative. / We take community relations very seriously. Open the highlighted district and tap Community, and we’ll help everyone feel better. | The district, then its apology |
| First war, with a team | I’m sorry to bring you difficult news, Director. We’re at war with our competitor. Please don’t take it personally. / Our mercs are waiting for your instructions. Tap Mercs to give the team a plan for this quarter. | Mercs |

## Behavior

- Her words and her name, Perpetua, are in `assets/advisor/lines.json`. After changing them, run `art/advisor/speak.py` to record them. A slash in the table marks a new page.
- Every page but the last has "Next" under it, and a tap goes on. When a step comes back, she only repeats its last page.
- One step shows at a time. A step that explains something has "Next" under it, and a tap on the advisor goes on. Any other step ends when the player does it, and a tap repeats it.
- The first quarter can't end before its steps are done. The main button then repeats the step that comes first. This is Matt's wish from 2026-12-29, after ending Q1 had cut the walkthrough short. The switch in the menu still turns it off, for someone who knows the game.
- Later steps wait for the player and hold nothing up. If something is already done, its step never comes up.
- The map moves so that the advisor doesn't cover what is lit. Full screens are free of the walkthrough.
- What the player is short of comes first, and the step returns after it. A power shortage lights up the power figure.
- Progress is saved with the game. A new game starts with the walkthrough until one game has got through every step but the protest and the war. A switch in the menu turns it off at once, or on for the next new game.
- She says every line out loud, and the words appear with her voice. A switch in the menu turns the voice off.

Limits: no rule or number changes, no strategy.

Done when:

- Every step comes up in its quarter for both corps, and can be done.
- A done step stays gone after the app is closed and opened again.
- The advisor never covers what is lit.

How to test: start a new game on the phone and play six quarters.
