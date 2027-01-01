class_name Actions
extends RefCounted
## Every move a corp can make during its turn. The player and the rival both go through here.
## Each move checks its own rules and returns false, changing nothing, if it isn't allowed.


static func set_tier(corp: Corp, district: District, tier: int) -> bool:
	if district.owner != corp.index or tier < 0 or tier > district.harshest_tier():
		return false
	district.tier = tier
	return true


## A vacant lot needs the industry to build on it. Other districts keep the one they have.
static func can_buy(state: GameState, corp: Corp, district: District) -> bool:
	return (
		district.owner == District.NOBODY
		and not district.refuses(corp.index, state.turn)
		and corp.cash >= Economy.price(state, corp, district)
		and (not district.is_vacant() or corp.materials >= Rules.BUILD_MATERIALS)
	)


## A new building needs spare power, unless it makes power.
static func can_build(state: GameState, corp: Corp, district: District, industry: String) -> bool:
	return (
		can_buy(state, corp, district)
		and (industry == "power" or Economy.spare_power(state, corp) >= 1)
	)


static func buy(state: GameState, corp: Corp, district: District, industry := "") -> bool:
	if not can_buy(state, corp, district):
		return false
	if district.is_vacant() != Rules.INDUSTRIES.has(industry):
		return false
	if district.is_vacant() and not can_build(state, corp, district, industry):
		return false
	corp.cash -= Economy.price(state, corp, district)
	if district.is_vacant():
		corp.materials -= Rules.BUILD_MATERIALS
		transfer(district, corp)
		district.industry = industry
		district.opening = true
		district.building = Rules.BUILD_TIME
	else:
		transfer(district, corp)
	return true


## At FORK_LEVEL it also has to pick a branch. See upgrade.
static func can_upgrade(state: GameState, corp: Corp, district: District) -> bool:
	var project := Trees.needed_project(district)
	return (
		district.owner == corp.index
		and district.level < Rules.MAX_LEVEL
		and district.building == 0
		and (project.is_empty() or corp.has_tech(project))
		and corp.cash >= Economy.upgrade_cost(state, corp, district)
		and corp.get(Costs.upgrade_resource(district)) >= Costs.upgrade_units(corp, district)
		and (district.industry == "power" or Economy.spare_power(state, corp) >= 1)
	)


## Starts an upgrade, which Works finishes. "branch" is a key of Trees.BRANCHES for the industry.
## Only a district without one needs it.
static func upgrade(state: GameState, corp: Corp, district: District, branch := "") -> bool:
	if not can_upgrade(state, corp, district):
		return false
	if district.branch.is_empty():
		if not Trees.BRANCHES[district.industry].has(branch):
			return false
		district.next_branch = branch
	corp.cash -= Economy.upgrade_cost(state, corp, district)
	var resource := Costs.upgrade_resource(district)
	corp.set(resource, corp.get(resource) - Costs.upgrade_units(corp, district))
	district.building = Costs.upgrade_time(state, corp, district)
	return true


static func can_campaign(corp: Corp, district: District) -> bool:
	return (
		district.owner == corp.index
		and not district.campaigned
		and district.anger > 0
		and corp.cash >= Economy.campaign_cost(corp, district)
		and corp.influence >= Costs.campaign_influence(district)
	)


static func campaign(corp: Corp, district: District) -> bool:
	if not can_campaign(corp, district):
		return false
	corp.cash -= Economy.campaign_cost(corp, district)
	corp.influence -= Costs.campaign_influence(district)
	district.campaigned = true
	district.add_anger(-Economy.campaign_calm(corp, district))
	return true


## A project is paid in science when it starts, and cash buys what is missing. Works finishes it.
static func can_research(corp: Corp, tech: String) -> bool:
	return (
		Rules.TECHS.has(tech)
		and corp.researching.is_empty()
		and not corp.has_tech(tech)
		and corp.cash >= Costs.research_cost(corp, tech)
		and Trees.is_open(corp, tech)
	)


static func research(corp: Corp, tech: String) -> bool:
	if not can_research(corp, tech):
		return false
	corp.cash -= Costs.research_cost(corp, tech)
	corp.science = maxi(corp.science - Rules.TECHS[tech].science, 0)
	corp.researching = tech
	corp.research_left = Costs.research_time(tech)
	return true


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
	transfer(district, corp)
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


## Hands a district over. Its prices start again at the gentlest tier.
static func transfer(district: District, corp: Corp) -> void:
	Works.drop(district)
	district.owner = corp.index
	district.tier = 0
	district.campaigned = false
	district.grudge_against = District.NOBODY
	district.appoint_leader()
