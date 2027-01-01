class_name Relations
extends RefCounted
## Community relations: the ways a corp calms its own districts. Each district gets one a quarter.


static func cost(corp: Corp, district: District, program: String) -> int:
	return roundi(Economy.campaign_cost(corp, district) * Rules.PROGRAMS[program].price)


static func units(district: District, program: String) -> int:
	return Rules.PROGRAMS[program].units * district.level


## What it takes off at once.
static func calm(corp: Corp, district: District, program: String) -> int:
	if program == "apology":
		return Economy.campaign_calm(corp, district)
	return Rules.PROGRAMS[program].calm


static func money_back(corp: Corp, district: District, program: String) -> int:
	return roundi(cost(corp, district, program) * Rules.PROGRAMS[program].get("back", 0.0))


static func risk(state: GameState, district: District) -> float:
	var extra := Economy.security(state, district) - Rules.BASE_SECURITY
	return clampf(
		Rules.BACKFIRE - extra * Rules.SECURITY_HELP, Rules.LEAST_BACKFIRE, Rules.BACKFIRE
	)


static func can_run(corp: Corp, district: District, program := "apology") -> bool:
	return (
		district.owner == corp.index
		and not district.campaigned
		and district.anger > 0
		and not (program == "wellness" and district.wellness > 0)
		and corp.cash >= cost(corp, district, program)
		and corp.get(Rules.PROGRAMS[program].resource) >= units(district, program)
	)


## Returns "calmed", "backfired", or "" if the move isn't allowed.
static func run(state: GameState, corp: Corp, district: District, program := "apology") -> String:
	if not can_run(corp, district, program):
		return ""
	var resource: String = Rules.PROGRAMS[program].resource
	corp.refund += money_back(corp, district, program)
	var taken_off := calm(corp, district, program)
	corp.cash -= cost(corp, district, program)
	corp.set(resource, corp.get(resource) - units(district, program))
	district.campaigned = true
	if program == "relocation":
		if state.rng.randf() < risk(state, district):
			_backfire(state, corp, district)
			return "backfired"
		district.population = roundi(district.population * (1.0 - Rules.RELOCATED))
	elif program == "wellness":
		district.wellness = Rules.PROGRAMS.wellness.quarters
	district.add_anger(-taken_off)
	return "calmed"


## Pays back donations and lets wellness programs run out. Returns what the player got back.
static func end_turn(state: GameState) -> int:
	var back := state.player().refund
	for corp in state.corps:
		corp.cash += corp.refund
		corp.refund = 0
	for district in state.districts:
		district.wellness = maxi(district.wellness - 1, 0)
	return back


static func _backfire(state: GameState, corp: Corp, district: District) -> void:
	for other in state.owned_by(corp):
		other.add_anger(Rules.BACKFIRE_ANGER if other == district else Rules.BACKFIRE_ELSEWHERE)
