# gdlint: disable=max-public-methods
class_name Economy
extends RefCounted
## Works out income, anger and prices. Nothing here changes the game.


static func income(state: GameState, district: District, tier := district.tier) -> int:
	return roundi(_earned(state, district, tier) + _extra_income(state, district))


## What a district earns without the buildings that take from elsewhere. See _extra_income.
static func _earned(state: GameState, district: District, tier: int) -> float:
	if district.owner == District.NOBODY or district.is_vacant() or district.opening:
		return 0.0
	var corp := state.corps[district.owner]
	var amount: float = Rules.INDUSTRIES[district.industry].income
	amount *= Rules.LEVEL_INCOME[district.level] * Rules.TIER_INCOME[tier]
	amount *= 1.0 + neighbor_bonus(state, district)
	if corp.has_tech("billing"):
		amount *= 1.0 + Rules.BILLING_BONUS
	amount *= _tree_income(state, corp, district) * (1.0 + district.skill("income"))
	amount *= Rules.INCOME_LEVEL_PAY[district.income_level] * _homes_pay(corp, district)
	amount *= power_share(state, corp)
	if state.city_hall == corp.index:
		amount *= 1.0 + Rules.CITY_HALL_INCOME
	return amount * _mood_income(state, corp, district)


## The share that branches and projects add to a district's income, or take from it.
static func _tree_income(state: GameState, corp: Corp, district: District) -> float:
	var share := 1.0
	share *= 1.0 + Trees.METERS_INCOME * district.steps("meters")
	share *= 1.0 + Trees.CONTRACTS_INCOME * district.steps("contracts")
	share *= 1.0 + Trees.PRIVATE_INCOME * district.steps("private")
	share *= 1.0 + Trees.GATED_INCOME * district.steps("gated")
	share *= 1.0 + Trees.ADS_INCOME * district.steps("ads")
	if district.has_top("private") and district.income_level >= Trees.PENTHOUSE_LEVEL:
		share *= 1.0 + Trees.PENTHOUSE_INCOME
	if district.industry != "housing" and _is_next_to_top(state, district, "staff"):
		share *= 1.0 + Trees.LIVE_IN_INCOME
	if corp.has_tech("profiles"):
		share *= 1.0 + Trees.PROFILES_INCOME
	if corp.has_tech("overtime") and district.industry in ["power", "factory"]:
		share *= 1.0 + Trees.OVERTIME_INCOME
	if corp.has_tech("bundles") and district.industry in ["clinic", "housing"]:
		share *= 1.0 + Trees.BUNDLES_INCOME
	return share * (1.0 - blackout(state, district))


## The share of its income a district loses to another corp's outages. Only the worst one counts.
static func blackout(state: GameState, district: District) -> float:
	var worst := 0.0
	var nearby := state.neighbors(district)
	for other in state.districts:
		if other.owner in [district.owner, District.NOBODY]:
			continue
		if other.has_top("blackout"):
			worst = maxf(worst, Trees.BLACKOUT)
		if other in nearby:
			worst = maxf(worst, Trees.BLACKOUT * other.steps("blackout"))
	return worst


static func _extra_income(state: GameState, district: District) -> float:
	if district.owner == District.NOBODY or district.anger >= Rules.STRIKE:
		return 0.0
	var corp := state.corps[district.owner]
	var extra := 0.0
	if district.has_top("grid"):
		var unused := power_supply(state, corp) - power_use(state, corp)
		extra += Trees.SURPLUS_PRICE * clampi(unused, 0, Trees.MOST_SURPLUS)
	if district.has_top("meters"):
		for other in state.neighbors(district):
			extra += Trees.BILL_SHARE * _earned(state, other, other.tier)
	if district.has_top("ads"):
		for other in state.owned_by(corp):
			extra += Trees.SKY_PAY * other.population / Trees.SKY_PEOPLE
	return extra


## Whether a private city keeps the income level from falling.
static func keeps_income_level(state: GameState, district: District) -> bool:
	return _is_near_top(state, district, "gated")


## Whether the district or one next door with the same owner has the last building of a branch.
static func _is_near_top(state: GameState, district: District, branch: String) -> bool:
	return district.has_top(branch) or _is_next_to_top(state, district, branch)


static func _is_next_to_top(state: GameState, district: District, branch: String) -> bool:
	return state.neighbors(district).any(
		func(other: District) -> bool:
			return other.has_top(branch) and other.owner == district.owner
	)


static func neighbor_bonus(state: GameState, district: District) -> float:
	var bonus := 0.0
	for other in state.neighbors(district):
		if other.is_vacant() or other.opening:
			continue
		if district.industry == "clinic" and other.industry == "factory":
			var licence := Trees.LICENCE_SICKNESS if district.has_top("air") else 1
			bonus += Rules.SICKNESS_BONUS * licence
		if district.industry == "housing" and other.industry != "housing":
			bonus += Rules.WORKERS_BONUS + Trees.STAFF_WORKERS * district.steps("staff")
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
			change += _smog(state, other, district)
		if other.runs("media") and other.owner == district.owner:
			change -= Rules.MEDIA_CALM + Trees.NEWS_CALM * other.steps("news")
	change += _broadcasts(state, district) - int(district.skill("calm"))
	change -= Rules.WELLNESS_CALM if district.wellness > 0 else 0
	if tier == Rules.TIER_ANGER.size() - 1:
		change -= Trees.LIFETIME_CALM if district.has_top("contracts") else 0
		change -= Trees.TOTAL_CALM if corp.has_tech("total") else 0
	if corp.has_tech("sedatives"):
		change -= Rules.SEDATIVES_CALM
	if state.is_at_war():
		change += Rules.WAR_ANGER - int(corp.skill("war_calm"))
		if corp.team_level > 0 and corp.plan == "press":
			change += Rules.PRESS_ANGER
	return change


## The anger a factory next door adds.
static func _smog(state: GameState, factory: District, district: District) -> int:
	var clean := district.steps("air")
	for other in state.neighbors(district):
		if other.owner == district.owner:
			clean = maxi(clean, other.steps("air"))
	var smog := Rules.SMOG_ANGER - Trees.ROBOT_SMOG * factory.steps("robots")
	return maxi(smog - Trees.AIR_CALM * clean, 0)


## The anger that media reaching the whole city adds or takes off. Districts next door to their own
## corp's channel are already calmed by it.
static func _broadcasts(state: GameState, district: District) -> int:
	var change := 0
	var nearby := state.neighbors(district)
	for other in state.districts:
		if other.owner == District.NOBODY:
			continue
		var is_mine := other.owner == district.owner
		if is_mine and other.has_top("news") and other != district and other not in nearby:
			change -= Trees.CHANNEL_CALM
		if not is_mine and other.has_top("campaigns"):
			change += Trees.ATTACK_ANGER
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


static func upgrade_cost(state: GameState, corp: Corp, district: District) -> int:
	if district.level >= Rules.MAX_LEVEL:
		return 0
	var cost := float(Rules.UPGRADE_COST[district.level])
	if corp.has_tech("concrete"):
		cost *= Rules.CONCRETE_DISCOUNT
	cost *= 1.0 - kit_discount(state, corp, district)
	cost *= Rules.CORPS[corp.id].upgrade_price * (1.0 - district.skill("discount"))
	return roundi(cost)


static func upgrade_materials(corp: Corp, district: District) -> int:
	if district.level >= Rules.MAX_LEVEL or corp.has_tech("selfbuild"):
		return 0
	return Rules.UPGRADE_MATERIALS[district.level]


## The share that factories making building kits take off an upgrade. Only the best one counts.
static func kit_discount(state: GameState, corp: Corp, district: District) -> float:
	var best := district.steps("kits")
	for other in state.neighbors(district):
		if other.owner == corp.index:
			best = maxi(best, other.steps("kits"))
	if has_top(state, corp, "kits"):
		best = Rules.MAX_LEVEL - Trees.FORK_LEVEL
	return Trees.KIT_DISCOUNT * best


## Quarters taken off every upgrade. An upgrade still takes at least one.
static func upgrade_time_saved(state: GameState, corp: Corp) -> int:
	return Trees.KIT_TIME if has_top(state, corp, "kits") else 0


## Whether any of the corp's districts has the last building of a branch.
static func has_top(state: GameState, corp: Corp, branch: String) -> bool:
	return state.owned_by(corp).any(func(d: District) -> bool: return d.has_top(branch))


## The most buildings of a branch, up to two, that any one of the corp's districts has.
static func best_steps(state: GameState, corp: Corp, branch: String) -> int:
	var best := 0
	for district in state.owned_by(corp):
		best = maxi(best, district.steps(branch))
	return best


static func train_cost(state: GameState, corp: Corp) -> int:
	return Rules.TRAIN_COST - Trees.BARRACKS_DISCOUNT * best_steps(state, corp, "barracks")


static func top_team_level(state: GameState, corp: Corp) -> int:
	return Rules.MAX_TEAM_LEVEL + int(has_top(state, corp, "barracks"))


## How many schemes the corp can run in a quarter.
static func scheme_limit(state: GameState, corp: Corp) -> int:
	return Rules.SCHEMES + int(has_top(state, corp, "agents"))


## What is added to the chance of every scheme that can fail.
static func scheme_bonus(state: GameState, corp: Corp) -> float:
	var bonus := Trees.AGENT_ODDS * best_steps(state, corp, "agents")
	return bonus + (Trees.WALLS_ODDS if corp.has_tech("walls") else 0.0)


static func stir_odds(state: GameState, corp: Corp, district: District) -> float:
	return clampf(stir_chance(state, district) + scheme_bonus(state, corp), 0, Rules.BEST_ODDS)


static func steal_odds(state: GameState, corp: Corp) -> float:
	return clampf(Rules.STEAL_CHANCE + scheme_bonus(state, corp), 0, Rules.BEST_ODDS)


static func stir_anger(corp: Corp) -> int:
	return Rules.STIR_ANGER + (Trees.OUTRAGE_ANGER if corp.has_tech("outrage") else 0)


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
	var loyal := corp.has_tech("audience")
	for district in state.owned_by(corp):
		if district.is_on_strike() or district.opening:
			continue
		if district.industry == "clinic":
			var each := Rules.CLINIC_SCIENCE
			each += Trees.GENES_SCIENCE if corp.has_tech("genes") else 0
			made.science += each * district.level + Trees.LAB_SCIENCE * district.steps("labs")
		elif district.industry == "factory":
			made.materials += Rules.FACTORY_MATERIALS * district.level
			made.materials += Trees.ROBOT_MATERIALS * district.steps("robots")
		elif district.industry == "media":
			var influence := Rules.MEDIA_INFLUENCE * district.level
			influence += Trees.CAMPAIGN_INFLUENCE * district.steps("campaigns")
			made.influence += influence * (Trees.AUDIENCE_INFLUENCE if loyal else 1)
	return made


static func power_supply(state: GameState, corp: Corp) -> int:
	var supply := Rules.BASE_POWER
	for district in state.owned_by(corp):
		if district.runs("power") and district.anger < Rules.STRIKE:
			var each := Rules.PLANT_POWER + (Trees.CONTROL_POWER if corp.has_tech("control") else 0)
			supply += each * district.level + Trees.GRID_POWER * district.steps("grid")
			supply += int(district.skill("power"))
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
			rating += Trees.PATROL_SECURITY * other.steps("patrols")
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
	return most * (1 + district.level) / 2 + Trees.STACK_HOMES * district.steps("stacks")


## Stacked homes don't have to be full for a district to earn its normal income.
static func filled_homes_pay(district: District) -> float:
	var normal := homes(district) - Trees.STACK_HOMES * district.steps("stacks")
	var filled := minf(float(district.population) / normal, 1.0)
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


static func _homes_pay(corp: Corp, district: District) -> float:
	return 1.0 if corp.has_tech("tenants") else filled_homes_pay(district)


static func _mood_income(state: GameState, corp: Corp, district: District) -> float:
	if district.anger >= Rules.STRIKE:
		if district.has_top("robots"):
			return Trees.ROBOT_STRIKE_INCOME
		return Rules.SCABS_INCOME if corp.has_tech("scabs") else Rules.STRIKE_INCOME
	if district.anger < Rules.PROTEST or _is_near_top(state, district, "patrols"):
		return 1.0
	return Rules.PROTEST_INCOME
