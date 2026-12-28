class_name DistrictSheet
extends RefCounted
## Fills a sheet with one district and everything the player can do there.
## "act" takes a Callable that makes a move and says whether it worked.


static func fill(sheet: Sheet, state: GameState, district: District, act: Callable) -> void:
	sheet.heading(district.title())
	sheet.text(_summary(state, district), Look.QUIET)
	if not district.is_vacant():
		_anger(sheet, state, district)
		sheet.text(_neighborhood(state, district), Look.QUIET)
	var quote := "%s, resident: “%s”" % [Residents.resident(district), Residents.thought(district)]
	sheet.text(quote)
	if district.owner == GameState.PLAYER:
		_mine(sheet, state, district, act)
	elif district.owner == GameState.RIVAL:
		_theirs(sheet, state, district, act)
	else:
		_for_sale(sheet, state, district, act)


static func _summary(state: GameState, district: District) -> String:
	if district.is_vacant():
		return "Vacant lot"
	var industry: Dictionary = Rules.INDUSTRIES[district.industry]
	var words := "%s, level %d." % [industry.name, district.level]
	if district.owner != District.NOBODY:
		var earns := Look.money(Economy.income(state, district))
		words = "%s, level %d. Earns %s a quarter." % [industry.name, district.level, earns]
	if district.owner == GameState.RIVAL:
		words += " Owned by %s." % state.rival().title()
	return words + " " + industry.effect


static func _neighborhood(state: GameState, district: District) -> String:
	var people := roundi(district.population / 1000.0)
	var homes := roundi(Economy.homes(district) / 1000.0)
	var words := "%s. %dk residents, homes for %dk." % [district.income_level_name(), people, homes]
	if district.owner != District.NOBODY:
		words += " Security %d." % Economy.security(state, district)
	return words


static func _anger(sheet: Sheet, state: GameState, district: District) -> void:
	var change := Economy.anger_change(state, district)
	var words := "Anger %d" % district.anger
	if district.owner != District.NOBODY:
		words += ", %+d a quarter" % change
	if district.anger >= Rules.STRIKE:
		words += ". On strike, earning nothing."
		if state.corps[district.owner].has_tech("scabs"):
			words = words.replace("earning nothing", "earning half")
	elif district.anger >= Rules.PROTEST:
		words += ". Protesting, earning 25% less."
	sheet.text(words)
	var bar := AngerBar.new()
	bar.show_anger(district.anger)
	sheet.add(bar)


static func _mine(sheet: Sheet, state: GameState, district: District, act: Callable) -> void:
	var player := state.player()
	for tier in Rules.TIER_INCOME.size():
		var detail := "%+d anger a quarter" % Economy.anger_change(state, district, tier)
		var earns := Look.money(Economy.income(state, district, tier))
		var choice := Look.choice(
			district.tier_name(tier),
			earns,
			detail,
			act.bind(Actions.set_tier.bind(player, district, tier), false)
		)
		if tier == district.tier:
			var style := Look.box(Look.PRESSED)
			style.set_border_width_all(3)
			style.border_color = Look.ACCENT
			choice.add_theme_stylebox_override("normal", style)
			choice.add_theme_stylebox_override("hover", style)
		sheet.add(choice)
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	sheet.add(gap)
	if district.level < Rules.MAX_LEVEL:
		var gain := _upgrade_gain(state, district)
		var upgrade := Look.choice(
			"Upgrade to level %d" % (district.level + 1),
			Look.money(Economy.upgrade_cost(player, district)),
			(
				"Needs %d materials. Earns %s more a quarter"
				% [Rules.UPGRADE_MATERIALS[district.level], Look.money(gain)]
			),
			act.bind(Actions.upgrade.bind(player, district), true)
		)
		upgrade.disabled = not Actions.can_upgrade(player, district)
		sheet.add(upgrade)
	var calm := "%d less anger now" % Economy.campaign_calm(player)
	if district.campaigned:
		calm = "Already done this quarter"
	var campaign := Look.choice(
		"Run an apology campaign",
		Look.money(Economy.campaign_cost(player, district)),
		calm,
		act.bind(Actions.campaign.bind(player, district), false)
	)
	campaign.disabled = not Actions.can_campaign(player, district)
	sheet.add(campaign)


static func _for_sale(sheet: Sheet, state: GameState, district: District, act: Callable) -> void:
	var player := state.player()
	var price := Economy.price(state, player, district)
	if district.refuses(player.index, state.turn):
		sheet.text("They won't deal with you until Q%d." % district.grudge_until, Look.WARNING)
		return
	if not district.is_vacant():
		var earns := _income_if_bought(state, district, district.industry)
		var buy := Look.choice(
			"Buy the district",
			Look.money(price),
			"Earns %s a quarter at the lowest tier" % Look.money(earns),
			act.bind(Actions.buy.bind(state, player, district), true)
		)
		buy.disabled = not Actions.can_buy(state, player, district)
		sheet.add(buy)
		return
	var words := "Build here for %s and %d materials. Income is at the lowest tier."
	sheet.text(words % [Look.money(price), Rules.BUILD_MATERIALS])
	for industry: String in Rules.INDUSTRIES:
		var build := Look.choice(
			Rules.INDUSTRIES[industry].name,
			Look.money(_income_if_bought(state, district, industry)),
			Rules.INDUSTRIES[industry].effect,
			act.bind(Actions.buy.bind(state, player, district, industry), true)
		)
		build.disabled = not Actions.can_buy(state, player, district)
		sheet.add(build)


static func _theirs(sheet: Sheet, state: GameState, district: District, act: Callable) -> void:
	var player := state.player()
	sheet.text("Service: %s." % district.tier_name())
	var reason := scheme_block(state)
	var stir_detail := (
		"%d%% chance to add %d anger. If caught, +%d in all your districts"
		% [roundi(Economy.stir_chance(state, district) * 100), Rules.STIR_ANGER, Rules.CAUGHT_ANGER]
	)
	if reason:
		stir_detail = reason
	var stir := Look.choice(
		"Stir up trouble",
		Look.money(Rules.STIR_COST),
		stir_detail,
		act.bind(Actions.stir.bind(state, player, district), false)
	)
	stir.disabled = not Actions.can_stir(state, player, district)
	sheet.add(stir)
	var sale_detail := "The district changes hands now"
	if district.anger < Rules.STRIKE:
		sale_detail = "Only possible during a strike, from %d anger" % Rules.STRIKE
	elif reason:
		sale_detail = reason
	var sale := Look.choice(
		"Force a sale",
		Look.money(Economy.forced_sale_price(state, player, district)),
		sale_detail,
		act.bind(Actions.force_sale.bind(state, player, district), true)
	)
	sale.disabled = not Actions.can_force_sale(state, player, district)
	sheet.add(sale)


## Why no scheme is possible at all right now, or an empty string.
static func scheme_block(state: GameState) -> String:
	if state.has_truce():
		return "The truce holds until Q%d" % state.truce_until
	if state.player().schemed:
		return "You have already schemed this quarter"
	return ""


static func _upgrade_gain(state: GameState, district: District) -> int:
	var before := district.to_data()
	var now := Economy.corp_income(state, state.player())
	district.upgrade()
	var then := Economy.corp_income(state, state.player())
	for field: String in before:
		district.set(field, before[field])
	return then - now


static func _income_if_bought(state: GameState, district: District, industry: String) -> int:
	var before := district.to_data()
	district.owner = GameState.PLAYER
	district.industry = industry
	district.tier = 0
	var earns := Economy.income(state, district)
	district.owner = before.owner
	district.industry = before.industry
	district.tier = before.tier
	return earns
