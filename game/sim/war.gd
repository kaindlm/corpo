class_name War
extends RefCounted
## Fights one quarter of an ongoing war and settles it. WarActions.declare_war starts one.


## Returns what happened: "gained", how the score moved for the player, "raided", the cash each
## corp took, by index, and once the war is over "winner" (a corp index, or
## -1 for a draw), "paid", "district" (an index, or -1) and "votes". Empty in peacetime.
static func fight(state: GameState) -> Dictionary:
	if not state.is_at_war():
		return {}
	var war := state.war
	var attacker := state.corps[war.attacker]
	var defender := state.opponent(attacker)
	war.turns += 1
	var luck := state.rng.randf_range(-Rules.WAR_LUCK, Rules.WAR_LUCK)
	var before := player_score(state)
	war.score += edge(attacker, defender) * Rules.WAR_SWING + luck
	war.score += attacker.skill("war_score") - defender.skill("war_score")
	var news := {"gained": player_score(state) - before, "raided": [0, 0]}
	for corp in state.corps:
		if corp.team_level > 0 and corp.plan == "raid":
			news.raided[corp.index] = _pay(state.opponent(corp), corp, raid_cash(corp))
	if absf(war.score) >= Rules.WAR_GOAL or war.turns >= Rules.WAR_TURNS:
		news.merge(_settle(state, attacker, defender))
	return news


## What the corp's mercs cost each quarter.
static func upkeep(corp: Corp) -> int:
	if corp.has_tech("infantry"):
		return 0
	return maxi(corp.team_level * Rules.TEAM_UPKEEP - int(corp.skill("upkeep")), 0)


static func raid_cash(corp: Corp) -> int:
	return Rules.RAID_CASH + int(corp.skill("raid"))


## The most a corp pays for losing, or that the winner gets.
static func reparations(loser: Corp) -> int:
	return roundi(Rules.REPARATIONS * (1.0 - loser.skill("loss_cut")))


## How many team levels ahead a corp fights, counting a better plan as one level.
static func edge(corp: Corp, other: Corp) -> int:
	return strength(corp) - strength(other) + plan_edge(corp, other)


## The level its mercs fight at.
static func strength(corp: Corp) -> int:
	if corp.team_level == 0:
		return 0
	return corp.team_level + (Trees.COMBAT_LEVELS if corp.has_tech("combat") else 0)


## 1 if the corp's plan beats the other's, -1 if it loses, and 0 if neither does.
static func plan_edge(corp: Corp, other: Corp) -> int:
	if corp.team_level == 0 or other.team_level == 0 or corp.plan == other.plan:
		return 0
	var next := (Rules.PLANS.find(corp.plan) + 1) % Rules.PLANS.size()
	return 1 if Rules.PLANS[next] == other.plan else -1


## The war score as the player sees it, from -WAR_GOAL to WAR_GOAL.
static func player_score(state: GameState) -> int:
	var score := roundi(state.war.score) if state.is_at_war() else 0
	if state.is_at_war() and state.war.attacker != GameState.PLAYER:
		score = -score
	return clampi(score, -Rules.WAR_GOAL, Rules.WAR_GOAL)


static func _settle(state: GameState, attacker: Corp, defender: Corp) -> Dictionary:
	var war := state.war
	state.war = {}
	state.peace_until = state.turn + 1 + Rules.PEACE_TURNS
	var news := {"winner": -1, "paid": 0, "district": -1, "votes": 0}
	if war.score > Rules.WAR_DRAW:
		news.winner = attacker.index
		# The loser may no longer own the district, or the last election may be over. Then it pays.
		if war.aim == "district" and state.districts[war.target].owner == defender.index:
			WarActions.occupy(state.districts[war.target], attacker)
			news.district = war.target
		elif war.aim == "votes" and Elections.next_turn(state.turn) > 0:
			var toward_player := 1 if attacker.index == GameState.PLAYER else -1
			state.vote_shift = Rules.WAR_VOTES * toward_player
			news.votes = Rules.WAR_VOTES
		else:
			news.paid = _pay(defender, attacker, reparations(defender))
	elif war.score < -Rules.WAR_DRAW:
		news.winner = defender.index
		news.paid = _pay(attacker, defender, reparations(attacker))
	if news.winner >= 0:
		var winner := state.corps[news.winner]
		winner.cash += int(winner.skill("spoils"))
	return news


static func _pay(from: Corp, to: Corp, most: int) -> int:
	var paid := mini(most, from.cash)
	from.cash -= paid
	to.cash += paid
	return paid
