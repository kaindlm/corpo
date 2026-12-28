# Resources, income levels and population

Goal: give the player more to plan each turn than cash and anger. Matt approved the design on 2026-12-28 together with wars, merc teams and elections, which follow in later changes. The numbers below live in `game/sim/rules.gd`.

- Science comes from clinics and pays for research instead of cash. A project finishes at the end of the turn when there is enough.
- Materials come from factories. Building on a lot and upgrading need them as well as cash.
- Power is a limit. Every level of a district that isn't a power district uses 1, and a shortage cuts all income to the same share. It replaces the bonus for districts next to a power plant.
- Security is a rating from 20 to 90 for each district, raised by security districts. The chance to stir up trouble is 90% minus the rating.
- Each district has one of six income levels, which sets how much its residents pay. The gentlest tier slowly raises it, the two harshest lower it, and an upgrade raises it by one.
- Each district has a population. Empty homes earn less, calm districts fill up, and from 50 anger people leave for the calmest district with room, whoever owns it. Vacant lots start with 20,000 people and the rest with 60,000.
- The rival follows the same rules and counts science and materials when it decides what to buy.
- Winning by districts now takes seven of the nine.

Limits: influence is left out until elections, because nothing else uses it.

Done when: both corps gather and spend under the same rules; the quarter report says when people leave or power runs short; an alert reports each change of income level in the player's districts; saved games keep everything; and in simulated games adjusting the tiers beats both extremes.

How to test: play one game to the end on a phone. Run short of power once, and squeeze one district until it drops an income level and people leave. Automated tests cover the rules, the rival and saving.
