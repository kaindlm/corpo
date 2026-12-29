# Living map

Goal: the map shows what is happening in the game, so that the player can read the city without opening a panel. Matt asked for this on 2026-12-28 and chose the first set on 2026-12-29: no power lines, and blimps and drones as extra effects. It changes no rule and no number.

| On the map | What it means |
|---|---|
| Colored outline | Who owns the district |
| Main building on the front block | Its industry, and its level by the size of the building. Housing has none |
| Homes on the other blocks | The income level of the people |
| Cars around a district | How much it earns |
| Orange trucks | Materials going from a corp's factory to its other districts |
| Teal drones | Samples going from a corp's clinic to its other districts |
| Blue drones | The districts a security district protects |
| Brown smoke | A factory, and the districts next door that it angers |
| Steam and a yellow glow | A power plant |
| Blimp | The district with an ad campaign, or else the corp's best earner |
| Police | A protest |
| Dark windows, empty streets and no smoke | A strike |

Avenues between the districts are wide enough to see the traffic from the game's camera.

Matt asked on 2026-12-29 for clearer streets without the wash of puddles, and for cars with as much detail as the people. So the road has plain asphalt, painted lanes, arrows, stop lines and crosswalks, and medians with hedges and street lamps. Lines are never drawn thinner than a pixel. Puddles only gather along the curb. Cars come as sedans, taxis, vans and low sports cars, with a simpler version for the zoomed-out view.

Limits: cranes, protest crowds, moving vans, war convoys, scenes for events and playing a quarter on the map come in later steps. Trucks and drones show who supplies whom, and no rule depends on when they arrive.

Done when:

- Every row in the table follows the state of the game, with a test for each.
- The city keeps 40 frames a second or more on Matt's phone, zoomed out and zoomed in. Nobody has measured it there yet.

How to test: install `corpo-debug.apk`, buy a factory and a second district, and look for the trucks between them. Upgrade the factory and watch it grow. Then run an ad campaign and see where the blimp goes.
