class_name Refusals
extends RefCounted
## Why the player can't make a move, as the names of the advisor's lines, the most important first.
## An empty list means the move is allowed, or that nothing the player lacks would change it.


static func buy(state: GameState, corp: Corp, district: District) -> Array[String]:
	if district.refuses(corp.index, state.turn):
		return ["grudge"]
	var materials := Rules.BUILD_MATERIALS if district.is_vacant() else 0
	return _short(corp, Economy.price(state, corp, district), materials)


static func upgrade(state: GameState, corp: Corp, district: District) -> Array[String]:
	var materials := Economy.upgrade_materials(corp, district)
	return _short(corp, Economy.upgrade_cost(state, corp, district), materials)


static func campaign(corp: Corp, district: District) -> Array[String]:
	if district.campaigned or district.anger == 0:
		return []
	return _short(corp, Economy.campaign_cost(corp, district))


static func research(corp: Corp, tech: String) -> Array[String]:
	if corp.has_tech(tech) or corp.researching in ["", tech]:
		return []
	return ["lab_busy"]


static func stir(state: GameState, corp: Corp) -> Array[String]:
	return _scheme(state, corp, Rules.STIR_COST)


static func force_sale(state: GameState, corp: Corp, district: District) -> Array[String]:
	if district.anger < Rules.STRIKE:
		return ["no_strike"]
	return _scheme(state, corp, Economy.forced_sale_price(state, corp, district))


static func steal(state: GameState, corp: Corp) -> Array[String]:
	if Actions.stealable(state, corp).is_empty():
		return []
	return _scheme(state, corp, Rules.STEAL_COST)


static func truce(state: GameState, corp: Corp) -> Array[String]:
	return [] if state.is_at_war() else _scheme(state, corp, Rules.TRUCE_COST)


static func hire_team(corp: Corp) -> Array[String]:
	return _short(corp, Rules.TEAM_COST)


static func train_team(state: GameState, corp: Corp) -> Array[String]:
	return _short(corp, Economy.train_cost(state, corp), Rules.TRAIN_MATERIALS)


static func war(state: GameState, corp: Corp) -> Array[String]:
	if state.is_at_war():
		return []
	if corp.team_level == 0:
		return ["no_team"]
	if state.turn < state.peace_until:
		return []
	return _scheme(state, corp, Rules.WAR_COST)


## What is wrong at the start of a quarter: "power", "lab_idle" or both.
static func at_quarter_start(state: GameState, corp: Corp) -> Array[String]:
	var wrong: Array[String] = []
	if Economy.power_share(state, corp) < 1.0:
		wrong.append("power")
	if corp.researching.is_empty() and corp.techs.size() < Rules.TECHS.size():
		wrong.append("lab_idle")
	return wrong


static func _scheme(state: GameState, corp: Corp, cost: int) -> Array[String]:
	if state.has_truce():
		return ["truce"]
	if corp.schemes >= Economy.scheme_limit(state, corp):
		return ["schemed"]
	return _short(corp, cost)


static func _short(corp: Corp, cost: int, materials := 0) -> Array[String]:
	var missing: Array[String] = []
	if corp.cash < cost:
		missing.append("cash")
	if corp.materials < materials:
		missing.append("materials")
	return missing
