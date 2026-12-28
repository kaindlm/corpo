class_name Economy
extends RefCounted
## Works out income, anger and prices. Nothing here changes the game.


static func income(state: GameState, district: District, tier := district.tier) -> int:
	if district.owner == District.NOBODY or district.is_vacant():
		return 0
	var corp := state.corps[district.owner]
	var amount: float = Rules.INDUSTRIES[district.industry].income
	amount *= Rules.LEVEL_INCOME[district.level] * Rules.TIER_INCOME[tier]
	amount *= 1.0 + neighbor_bonus(state, district)
	if corp.has_tech("billing"):
		amount *= 1.0 + Rules.BILLING_BONUS
	return roundi(amount * _mood_income(corp, district.anger))


static func neighbor_bonus(state: GameState, district: District) -> float:
	var bonus := 0.0
	for other in state.neighbors(district):
		if other.is_vacant():
			continue
		if other.industry == "power":
			bonus += Rules.POWER_BONUS
		if district.industry == "clinic" and other.industry == "factory":
			bonus += Rules.SICKNESS_BONUS
		if district.industry == "housing" and other.industry != "housing":
			bonus += Rules.WORKERS_BONUS
	return bonus


static func corp_income(state: GameState, corp: Corp) -> int:
	var total := 0
	for district in state.owned_by(corp):
		total += income(state, district)
	return total


## How much anger changes at the end of a turn. Independent districts stay as they are.
static func anger_change(state: GameState, district: District, tier := district.tier) -> int:
	if district.owner == District.NOBODY:
		return 0
	var corp := state.corps[district.owner]
	var change := Rules.TIER_ANGER[tier]
	for other in state.neighbors(district):
		if other.industry == "factory":
			change += Rules.SMOG_ANGER
		if other.industry == "media" and other.owner == district.owner:
			change -= Rules.MEDIA_CALM
	if corp.has_tech("sedatives"):
		change -= Rules.SEDATIVES_CALM
	return change


static func value(district: District) -> int:
	if district.is_vacant():
		return Rules.LOT_COST
	var yearly: float = Rules.INDUSTRIES[district.industry].income
	return roundi(yearly * Rules.LEVEL_INCOME[district.level] * Rules.VALUE_PER_INCOME)


## What an independent district costs this corp.
static func price(state: GameState, corp: Corp, district: District) -> int:
	var owned := state.owned_by(corp).size()
	return roundi(value(district) * (1.0 + Rules.EXPANSION_PREMIUM * maxi(owned - 2, 0)))


static func forced_sale_price(state: GameState, corp: Corp, district: District) -> int:
	return roundi(price(state, corp, district) * Rules.FORCED_SALE_PRICE)


static func upgrade_cost(corp: Corp, district: District) -> int:
	if district.level >= Rules.MAX_LEVEL:
		return 0
	var cost := float(Rules.UPGRADE_COST[district.level])
	if corp.has_tech("concrete"):
		cost *= Rules.CONCRETE_DISCOUNT
	cost *= Rules.CORPS[corp.id].upgrade_price
	return roundi(cost)


static func campaign_cost(corp: Corp, district: District) -> int:
	return roundi(Rules.CAMPAIGN_COST[district.level] * Rules.CORPS[corp.id].campaign_price)


static func campaign_calm(corp: Corp) -> int:
	return Rules.CAMPAIGN_CALM + (Rules.APOLOGY_EXTRA if corp.has_tech("apologies") else 0)


static func is_guarded(state: GameState, district: District) -> bool:
	if district.industry == "security":
		return true
	return state.neighbors(district).any(
		func(other: District) -> bool:
			return other.industry == "security" and other.owner == district.owner
	)


static func corp_value(state: GameState, corp: Corp) -> int:
	var total := corp.cash
	for district in state.owned_by(corp):
		total += value(district)
	return total


## The next quarter the board checks, or 0 when there are no more targets.
static func next_board_turn(turn: int) -> int:
	for due: int in Rules.BOARD_TARGETS:
		if due >= turn:
			return due
	return 0


static func _mood_income(corp: Corp, anger: int) -> float:
	if anger >= Rules.STRIKE:
		return Rules.SCABS_INCOME if corp.has_tech("scabs") else Rules.STRIKE_INCOME
	return Rules.PROTEST_INCOME if anger >= Rules.PROTEST else 1.0
