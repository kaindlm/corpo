class_name Schemes
extends RefCounted
## The moves against the other corp. Each corp has a number of them a quarter.


static func can_scheme(state: GameState, corp: Corp, cost: int) -> bool:
	return (
		corp.schemes < Economy.scheme_limit(state, corp)
		and not state.has_truce()
		and corp.cash >= cost
	)


static func can_stir(state: GameState, corp: Corp, district: District) -> bool:
	return can_scheme(state, corp, Rules.STIR_COST) and district.owner == state.opponent(corp).index


## Returns "worked", "caught", or "" if the move isn't allowed.
static func stir(state: GameState, corp: Corp, district: District) -> String:
	if not can_stir(state, corp, district):
		return ""
	corp.cash -= Rules.STIR_COST
	corp.schemes += 1
	if state.rng.randf() >= Economy.stir_odds(state, corp, district):
		return _get_caught(state, corp)
	district.add_anger(Economy.stir_anger(corp))
	return "worked"


static func stealable(state: GameState, corp: Corp) -> Array[String]:
	return state.opponent(corp).techs.filter(
		func(tech: String) -> bool: return not corp.has_tech(tech) and tech != corp.researching
	)


static func can_steal(state: GameState, corp: Corp) -> bool:
	return can_scheme(state, corp, Rules.STEAL_COST) and not stealable(state, corp).is_empty()


## Stealing skips the projects that come before one. Returns the stolen tech, "caught", or ""
## if the move isn't allowed.
static func steal(state: GameState, corp: Corp) -> String:
	if not can_steal(state, corp):
		return ""
	corp.cash -= Rules.STEAL_COST
	corp.schemes += 1
	if state.rng.randf() >= Economy.steal_odds(state, corp):
		return _get_caught(state, corp)
	var options := stealable(state, corp)
	var tech := options[state.rng.randi_range(0, options.size() - 1)]
	corp.techs.append(tech)
	return tech


static func can_force_sale(state: GameState, corp: Corp, district: District) -> bool:
	return (
		district.owner == state.opponent(corp).index
		and district.anger >= Rules.STRIKE
		and can_scheme(state, corp, Economy.forced_sale_price(state, corp, district))
	)


## The old owner is paid what the district is worth. The rest goes to lawyers.
static func force_sale(state: GameState, corp: Corp, district: District) -> bool:
	if not can_force_sale(state, corp, district):
		return false
	corp.cash -= Economy.forced_sale_price(state, corp, district)
	corp.schemes += 1
	state.opponent(corp).cash += Economy.value(district)
	Actions.transfer(district, corp)
	return true


static func can_make_truce(state: GameState, corp: Corp) -> bool:
	return not state.is_at_war() and can_scheme(state, corp, Rules.TRUCE_COST)


static func make_truce(state: GameState, corp: Corp) -> bool:
	if not can_make_truce(state, corp):
		return false
	corp.cash -= Rules.TRUCE_COST
	corp.schemes += 1
	state.opponent(corp).cash += Rules.TRUCE_COST
	state.truce_until = state.turn + Rules.TRUCE_TURNS
	return true


static func _get_caught(state: GameState, corp: Corp) -> String:
	for district in state.owned_by(corp):
		district.add_anger(Rules.CAUGHT_ANGER)
	return "caught"
