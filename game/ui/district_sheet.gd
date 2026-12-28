class_name DistrictSheet
extends RefCounted
## Fills a sheet with one district and everything the player can do there.
## "act" takes a Callable that makes a move and says whether it worked.

const BIG_ICON := 46
const COLUMN := 118


static func fill(sheet: Sheet, state: GameState, district: District, act: Callable) -> void:
	var color := Look.me if district.owner == District.NOBODY else Look.owner_color(district.owner)
	var speaker := "%s, resident" % Residents.resident(district)
	var facts: Array[Fact] = [Fact.new("talk", "", speaker, Residents.thought(district))]
	if district.is_vacant():
		var price := Look.money(Economy.price(state, state.player(), district))
		facts.append(Fact.new("tag", price, "Price", "What it costs to build here."))
	else:
		var industry: Dictionary = Rules.INDUSTRIES[district.industry]
		var what := "This is what the district sells."
		facts.append(Fact.new(district.industry, "", industry.name, what, color))
	sheet.heading(district.title(), facts, true, color)
	if district.is_vacant():
		_build(sheet, state, district, act)
		return
	sheet.facts(_traits(state, district))
	_figures(sheet, state, district, color)
	if district.owner == GameState.PLAYER:
		_mine(sheet, state, district, act)
	elif district.owner == GameState.RIVAL:
		_theirs(sheet, state, district, act)
	else:
		_for_sale(sheet, state, district, act)


## The change that an industry makes next door, as an icon and a figure.
static func neighbor_fact(industry: String, color := Look.text) -> Fact:
	var parts := {
		"power": ["coin", Look.percent(Rules.POWER_BONUS)],
		"factory": ["anger", Look.change(Rules.SMOG_ANGER)],
		"clinic": ["factory", Look.percent(Rules.SICKNESS_BONUS)],
		"housing": ["coin", Look.percent(Rules.WORKERS_BONUS)],
		"media": ["anger", Look.change(-Rules.MEDIA_CALM)],
		"security": ["security", ""],
	}
	var part: Array = parts[industry]
	return Fact.new(part[0], part[1], "Neighbors", Rules.INDUSTRIES[industry].effect, color)


static func _traits(state: GameState, district: District) -> Array[Fact]:
	var level := "%d/%d" % [district.level, Rules.MAX_LEVEL]
	var name_of_level := "Level %d of %d" % [district.level, Rules.MAX_LEVEL]
	var made: Array[Fact] = [
		Fact.new("level", level, name_of_level, "Each level earns more."),
		neighbor_fact(district.industry),
	]
	if district.owner != District.NOBODY:
		if district.industry != "security" and Economy.is_guarded(state, district):
			var guarded := "Nobody can stir up trouble here, thanks to the security next door."
			made.append(Fact.new("security", "", "Guarded", guarded))
		if district.owner == GameState.RIVAL:
			var service := "What residents pay for here."
			made.append(Fact.new("bill", district.tier_name(), "Service", service))
	return made


static func _figures(sheet: Sheet, state: GameState, district: District, color: Color) -> void:
	var for_sale := district.owner == District.NOBODY
	var income := Economy.income(state, district)
	var about := "What it earns a quarter at this service."
	if for_sale:
		income = _income_if_bought(state, district, district.industry)
		about = "What it would earn you a quarter at the lowest service."
	elif district.anger >= Rules.STRIKE:
		about = "It is on strike until anger is below %d." % Rules.STRIKE
	elif district.anger >= Rules.PROTEST:
		about = "People are protesting, so it earns 25% less."
	var next := next_anger(state, district)
	var row := Look.row(0)
	row.add_child(_big("coin", Look.money(income), "Income", about, color))
	row.add_child(Look.space())
	var mood := "It stays below %d next quarter, so nobody protests." % Rules.PROTEST
	if for_sale:
		mood = "Anger stays the same until somebody owns the district."
	elif next >= Rules.REVOLT:
		mood = "It reaches %d next quarter, and the district throws its owner out." % Rules.REVOLT
	elif next >= Rules.STRIKE:
		mood = "It is at %d or more next quarter, so the district earns nothing." % Rules.STRIKE
	elif next >= Rules.PROTEST:
		mood = "It is at %d or more next quarter, so the district earns 25%% less." % Rules.PROTEST
	var now_color := _loud(district.anger)
	row.add_child(_big("anger", str(district.anger), "Anger", mood, now_color))
	if not for_sale:
		var arrow := Look.label(" →", 44, Look.quiet, Look.DISPLAY)
		row.add_child(arrow)
		var after := Look.label(" %d" % next, Look.FIGURE, _loud(next), Look.DISPLAY_BOLD)
		row.add_child(after)
	sheet.add(row)
	var meter := Look.column(0)
	var bar := CellBar.new(50, 24)
	bar.show_anger(district.anger, next)
	meter.add_child(bar)
	meter.add_child(_thresholds(maxi(district.anger, next)))
	sheet.add(meter)


## The icons under the bar, each centered on the anger where it starts.
static func _thresholds(worst: int) -> Control:
	var marks := Control.new()
	marks.custom_minimum_size.y = Look.TOUCH - 14
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var steps: Array[Array] = [
		[Rules.PROTEST, "protest", "Protest", "The district earns 25% less.", Look.WARNING],
		[Rules.STRIKE, "strike", "Strike", "The district earns nothing.", Look.DANGER],
		[Rules.REVOLT, "exit", "Revolt", "The district throws its owner out.", Look.DANGER],
	]
	for step in steps:
		var share: float = float(step[0]) / Rules.REVOLT
		var color: Color = step[4] if worst >= step[0] else Look.quiet
		var fact := Fact.new(step[1], "", "%s at %d" % [step[2], step[0]], step[3], color)
		fact.anchor_left = share
		fact.anchor_right = share
		var end := share >= 1
		fact.offset_left = (-Look.TOUCH + 22) if end else -Look.TOUCH / 2.0
		fact.offset_right = 22 if end else Look.TOUCH / 2.0
		fact.offset_top = -10
		fact.offset_bottom = Look.TOUCH - 10
		marks.add_child(fact)
	return marks


static func _mine(sheet: Sheet, state: GameState, district: District, act: Callable) -> void:
	var player := state.player()
	var services := Look.column(8)
	var headings := Look.row(0)
	headings.add_child(Look.space())
	var earns := "What each service earns a quarter."
	var moves := "How much anger moves each quarter with each service."
	for heading: Array in [["coin", "Income", earns], ["anger", "Anger", moves]]:
		var fact := Fact.new(heading[0], "", heading[1], heading[2], Look.quiet)
		fact.custom_minimum_size.x = COLUMN
		fact.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		headings.add_child(fact)
	var edge := Control.new()
	edge.custom_minimum_size.x = ActionRow.SIDE
	headings.add_child(edge)
	services.add_child(headings)
	for tier in Rules.TIER_INCOME.size():
		services.add_child(_service(state, district, tier, act))
	sheet.add(services)
	var row := Look.row(12)
	if district.level < Rules.MAX_LEVEL:
		row.add_child(_upgrade(state, district, act))
	var calm := Economy.campaign_calm(player)
	var can := Actions.can_campaign(player, district)
	var about := "An apology campaign calms people now. You can run one a quarter."
	if district.campaigned:
		about = "You have already apologized this quarter."
	elif district.anger == 0:
		about = "Nobody here is angry."
	elif not can:
		about = "You can't afford it yet."
	row.add_child(
		_deal(
			Fact.new("horn", "", "Apologize", about),
			act.bind(Actions.campaign.bind(player, district), false),
			Fact.new("anger", Look.change(-calm), "Anger", "Taken off now."),
			Look.money(Economy.campaign_cost(player, district)),
			not can
		)
	)
	sheet.add(row)


static func _service(state: GameState, district: District, tier: int, act: Callable) -> ActionRow:
	var chosen := tier == district.tier
	var move := Actions.set_tier.bind(state.player(), district, tier)
	var row := ActionRow.new(district.tier_name(tier), act.bind(move, false), false, chosen)
	row.custom_minimum_size.y = Look.TOUCH
	var ink := Look.ON_ACCENT if chosen else Look.text
	var edge := Control.new()
	edge.custom_minimum_size.x = 20
	row.content.add_child(edge)
	row.content.add_child(Look.paragraph(row.title, Look.BODY, ink, Look.DISPLAY))
	for words: String in [
		Look.money(Economy.income(state, district, tier)),
		Look.change(Economy.anger_change(state, district, tier))
	]:
		var figure := Look.label(words, Look.BODY, ink, Look.DISPLAY)
		figure.custom_minimum_size.x = COLUMN
		figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.content.add_child(figure)
	return row


static func _upgrade(state: GameState, district: District, act: Callable) -> ActionRow:
	var player := state.player()
	var can := Actions.can_upgrade(player, district)
	var about := "Raises the district to level %d." % (district.level + 1)
	if not can:
		about += " You can't afford it yet."
	var gain := Look.money_change(_upgrade_gain(state, district))
	return _deal(
		Fact.new("up", "", "Upgrade", about),
		act.bind(Actions.upgrade.bind(player, district), true),
		Fact.new("coin", gain, "Income", "What it adds a quarter at this service."),
		Look.money(Economy.upgrade_cost(player, district)),
		not can
	)


## A small row for two side by side: what it is, what it does and what it costs.
static func _deal(
	about: Fact, action: Callable, effect: Fact, price: String, disabled: bool
) -> ActionRow:
	var row := ActionRow.new(about.title, action, disabled)
	Look.color_button(about, Look.quiet if disabled else Look.me)
	about.custom_minimum_size.x = 72
	row.content.add_child(about)
	row.content.add_child(effect)
	var color := Look.quiet if disabled else Look.me
	var figure := Look.label(price, Look.BODY, color, Look.DISPLAY)
	figure.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.content.add_child(figure)
	return row


static func _for_sale(sheet: Sheet, state: GameState, district: District, act: Callable) -> void:
	var player := state.player()
	var refuses := district.refuses(player.index, state.turn)
	var can := Actions.can_buy(state, player, district)
	var about := "The district is yours at once, at the lowest service."
	var facts: Array[Fact] = []
	if refuses:
		about = "They won't deal with you until Q%d." % district.grudge_until
		var until := "Q%d" % district.grudge_until
		facts.append(Fact.new("clock", until, "Grudge", about, Look.WARNING))
	elif not can:
		about = "You can't afford it yet."
	sheet.add(
		ActionRow.listed(
			Fact.new("tag", "", "Buy the district", about),
			act.bind(Actions.buy.bind(state, player, district), true),
			facts,
			Look.money(Economy.price(state, player, district)),
			not can
		)
	)


static func _build(sheet: Sheet, state: GameState, district: District, act: Callable) -> void:
	var player := state.player()
	var can := Actions.can_buy(state, player, district)
	for industry: String in Rules.INDUSTRIES:
		var rule: Dictionary = Rules.INDUSTRIES[industry]
		var about := "Build this here." if can else "You can't afford to build here yet."
		var earns := Look.money(_income_if_bought(state, district, industry))
		var income := "What it would earn you a quarter at the lowest service."
		sheet.add(
			ActionRow.listed(
				Fact.new(industry, "", rule.name, about),
				act.bind(Actions.buy.bind(state, player, district, industry), true),
				[neighbor_fact(industry), Fact.new("coin", earns, "Income", income, Look.me)],
				"",
				not can
			)
		)


static func _theirs(sheet: Sheet, state: GameState, district: District, act: Callable) -> void:
	var player := state.player()
	var blocked := scheme_block(state)
	var stir := "Send agents to make people angrier. You can run one scheme a quarter."
	if blocked:
		stir = blocked
	elif Economy.is_guarded(state, district):
		stir = "Their security district protects this one."
	elif player.cash < Rules.STIR_COST:
		stir = "You can't afford it yet."
	var odds := (
		"How often it works. If they are caught, anger rises by %d in all your districts."
		% Rules.CAUGHT_ANGER
	)
	sheet.add(
		ActionRow.listed(
			Fact.new("fire", "", "Stir up trouble", stir),
			act.bind(Actions.stir.bind(state, player, district), false),
			[
				Fact.new("dice", "%d%%" % roundi(Rules.STIR_CHANCE * 100), "Chance", odds),
				Fact.new("anger", Look.change(Rules.STIR_ANGER), "Anger", "Added here if it works.")
			],
			Look.money(Rules.STIR_COST),
			not Actions.can_stir(state, player, district)
		)
	)
	var price := Economy.forced_sale_price(state, player, district)
	var sale := "The district is yours at once. It counts as your scheme this quarter."
	if district.anger < Rules.STRIKE:
		sale = "Only possible while the district is on strike."
	elif blocked:
		sale = blocked
	elif player.cash < price:
		sale = "You can't afford it yet."
	var needed := "The district has to be on strike, which starts at this much anger."
	sheet.add(
		ActionRow.listed(
			Fact.new("land", "", "Force a sale", sale),
			act.bind(Actions.force_sale.bind(state, player, district), true),
			[Fact.new("strike", str(Rules.STRIKE), "Strike", needed)],
			Look.money(price),
			not Actions.can_force_sale(state, player, district)
		)
	)


## Why no scheme is possible at all right now, or an empty string.
static func scheme_block(state: GameState) -> String:
	if state.has_truce():
		return "The truce holds until Q%d." % state.truce_until
	if state.player().schemed:
		return "You have already schemed this quarter."
	return ""


## Anger after this turn if nothing else happens.
static func next_anger(state: GameState, district: District) -> int:
	return clampi(district.anger + Economy.anger_change(state, district), 0, Rules.REVOLT)


static func _big(
	icon_name: String, figure: String, title: String, note: String, color: Color
) -> Fact:
	return Fact.new(icon_name, figure, title, note, color).resize(
		BIG_ICON, Look.FIGURE, Look.DISPLAY_BOLD
	)


static func _loud(anger: int) -> Color:
	return Look.anger_color(anger) if anger >= Rules.PROTEST else Look.text


static func _upgrade_gain(state: GameState, district: District) -> int:
	var now := Economy.income(state, district)
	district.level += 1
	var then := Economy.income(state, district)
	district.level -= 1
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
