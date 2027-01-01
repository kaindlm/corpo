class_name Economy
extends RefCounted
## Works out income, anger and prices. Nothing here changes the game.


static func income(state: GameState, district: District, tier := district.tier) -> int:
	if district.owner == District.NOBODY or district.is_vacant() or district.opening:
		return 0
	var corp := state.corps[district.owner]
	var amount: float = Rules.INDUSTRIES[district.industry].income
	amount *= Rules.LEVEL_INCOME[district.level] * Rules.TIER_INCOME[tier]
	amount *= 1.0 + neighbor_bonus(state, district)
	if corp.has_tech("billing"):
		amount *= 1.0 + Rules.BILLING_BONUS
	amount *= Rules.INCOME_LEVEL_PAY[district.income_level] * filled_homes_pay(district)
	amount *= power_share(state, corp) * (1.0 + district.skill("income"))
	if state.city_hall == corp.index:
		amount *= 1.0 + Rules.CITY_HALL_INCOME
	return roundi(amount * _mood_income(corp, district.anger))


static func neighbor_bonus(state: GameState, district: District) -> float:
	var bonus := 0.0
	for other in state.neighbors(district):
		if other.is_vacant() or other.opening:
			continue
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
		if other.runs("factory"):
			change += Rules.SMOG_ANGER
		if other.runs("media") and other.owner == district.owner:
			change -= Rules.MEDIA_CALM
	change -= int(district.skill("calm"))
	if corp.has_tech("sedatives"):
		change -= Rules.SEDATIVES_CALM
	if state.is_at_war():
		change += Rules.WAR_ANGER - int(corp.skill("war_calm"))
		if corp.team_level > 0 and corp.plan == "press":
			change += Rules.PRESS_ANGER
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
	cost *= Rules.CORPS[corp.id].upgrade_price * (1.0 - district.skill("discount"))
	return roundi(cost)


static func campaign_cost(corp: Corp, district: District) -> int:
	return roundi(Rules.CAMPAIGN_COST[district.level] * Rules.CORPS[corp.id].campaign_price)


static func campaign_calm(corp: Corp, district: District) -> int:
	var extra := Rules.APOLOGY_EXTRA if corp.has_tech("apologies") else 0
	return Rules.CAMPAIGN_CALM + extra + int(district.skill("apology"))


## Science, materials and influence the corp makes each quarter. Districts on strike make nothing.
static func production(state: GameState, corp: Corp) -> Dictionary:
	var made := {
		"science": Rules.BASE_SCIENCE,
		"materials": Rules.BASE_MATERIALS,
		"influence": Rules.BASE_INFLUENCE,
	}
	for district in state.owned_by(corp):
		if district.anger >= Rules.STRIKE or district.opening:
			continue
		if district.industry == "clinic":
			made.science += Rules.CLINIC_SCIENCE * district.level
		elif district.industry == "factory":
			made.materials += Rules.FACTORY_MATERIALS * district.level
		elif district.industry == "media":
			made.influence += Rules.MEDIA_INFLUENCE * district.level
	return made


static func power_supply(state: GameState, corp: Corp) -> int:
	var supply := Rules.BASE_POWER
	for district in state.owned_by(corp):
		if district.runs("power") and district.anger < Rules.STRIKE:
			supply += Rules.PLANT_POWER * district.level + int(district.skill("power"))
	return supply


## What a district uses. Every level uses 1, and its leader may save some.
static func district_power(district: District) -> int:
	return maxi(district.level - int(district.skill("power")), 0)


static func power_use(state: GameState, corp: Corp) -> int:
	var use := 0
	for district in state.owned_by(corp):
		if district.industry != "power" and not district.opening:
			use += district_power(district)
	return use


## What is left for new work. Work under way already counts.
static func spare_power(state: GameState, corp: Corp) -> int:
	var spare := power_supply(state, corp) - power_use(state, corp)
	for district in state.owned_by(corp):
		if district.building > 0 and district.industry != "power":
			spare -= 1
	return spare


## The share of its power the corp can cover. Its income is cut to the same share.
static func power_share(state: GameState, corp: Corp) -> float:
	return minf(1.0, float(power_supply(state, corp)) / maxi(power_use(state, corp), 1))


static func security(state: GameState, district: District) -> int:
	var rating := Rules.BASE_SECURITY
	if district.runs("security"):
		rating += Rules.OWN_SECURITY
	for other in state.neighbors(district):
		if other.runs("security") and other.owner == district.owner:
			rating += Rules.NEXT_DOOR_SECURITY
	if district.owner != District.NOBODY:
		var corp := state.corps[district.owner]
		if corp.team_level > 0 and corp.plan == "guard":
			rating += Rules.GUARD_SECURITY
		rating += int(corp.skill("security"))
	return mini(rating, Rules.MOST_SECURITY)


static func stir_chance(state: GameState, district: District) -> float:
	return Rules.STIR_CHANCE - security(state, district) / 100.0


## How many people the district has homes for.
static func homes(district: District) -> int:
	if district.is_vacant():
		return Rules.LOT_POPULATION
	var most := Rules.HOUSING_HOMES if district.industry == "housing" else Rules.HOMES
	return most * (1 + district.level) / 2


static func filled_homes_pay(district: District) -> float:
	var filled := minf(float(district.population) / homes(district), 1.0)
	return Rules.EMPTY_HOMES_INCOME + (1.0 - Rules.EMPTY_HOMES_INCOME) * filled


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
