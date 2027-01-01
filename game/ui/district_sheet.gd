class_name DistrictSheet
extends RefCounted
## Fills a full screen with everything about one district. DistrictStrip shows it in short.
## "act" takes a Callable that makes a move and says whether it worked.

const BIG_ICON := 46
const COLUMN := 86


static func fill(
	sheet: Sheet,
	state: GameState,
	district: District,
	act: Callable,
	open_leader: Callable,
	open_tree: Callable
) -> void:
	var color := Look.me if district.owner == District.NOBODY else Look.owner_color(district.owner)
	var speaker := "%s, resident" % Residents.resident(district)
	var facts: Array[Fact] = [Fact.new("talk", "", speaker, Residents.thought(district))]
	if district.is_vacant():
		var stock := str(Rules.BUILD_MATERIALS)
		facts.append(Fact.new("materials", stock, "Materials", "What it takes to build here."))
	else:
		var industry: Dictionary = Rules.INDUSTRIES[district.industry]
		var level := "%d/%d" % [district.level, Rules.MAX_LEVEL]
		var what := "Level %d of %d. %s" % [district.level, Rules.MAX_LEVEL, industry.effect]
		facts.append(Fact.new(district.industry, level, industry.name, what, color))
		if district.owner == GameState.RIVAL:
			var service := "Residents pay for this: %s." % district.tier_name().to_lower()
			facts.append(Fact.new("bill", "", "Service", service))
	sheet.heading(district.title(), facts, color)
	if district.is_vacant():
		_build(sheet, state, district, act)
		return
	sheet.split()
	sheet.facts(traits(state, district))
	_figures(sheet, state, district, color)
	if district.owner == GameState.PLAYER:
		_mine(sheet, state, district, act, open_leader, open_tree)
	elif district.owner == GameState.RIVAL:
		_theirs(sheet, state, district, act)
	else:
		sheet.next_column()
		sheet.add(buy_row(state, district, act))


## What an industry does besides earning money, as an icon and a figure.
static func effect_fact(industry: String, level := 1, color := Look.text) -> Fact:
	var parts := {
		"power": ["bolt", Look.change(Rules.PLANT_POWER * level)],
		"factory": ["materials", Look.change(Rules.FACTORY_MATERIALS * level)],
		"clinic": ["science", Look.change(Rules.CLINIC_SCIENCE * level)],
		"housing": ["people", "%dk" % roundi(Rules.HOUSING_HOMES / 1000.0)],
		"media": ["influence", Look.change(Rules.MEDIA_INFLUENCE * level)],
		"security": ["security", Look.change(Rules.NEXT_DOOR_SECURITY)],
	}
	var part: Array = parts[industry]
	return Fact.new(part[0], part[1], "Effect", Rules.INDUSTRIES[industry].effect, color)


static func traits(state: GameState, district: District) -> Array[Fact]:
	var people := "%dk" % roundi(district.population / 1000.0)
	var homes := "There are homes for %dk. " % roundi(Economy.homes(district) / 1000.0)
	homes += "Empty homes cut income, and people leave from %d anger." % Rules.PROTEST
	var made: Array[Fact] = [Fact.new("people", people, "Population", homes), _wealth(district)]
	if district.industry != "housing":
		made.append(effect_fact(district.industry, district.level))
	if district.owner == District.NOBODY:
		return made
	if district.owner == GameState.PLAYER and district.industry != "power":
		var use := "What this district uses. Each level uses 1."
		made.append(Fact.new("bolt", str(Economy.district_power(district)), "Power", use))
	var rating := "It lowers the chance that agents can stir up trouble here."
	made.append(Fact.new("security", str(Economy.security(state, district)), "Security", rating))
	return made


## The income level, with an arrow for where it is heading.
static func _wealth(district: District) -> Fact:
	var words := district.income_level_name().trim_suffix(" income")
	var pay := roundi(Rules.INCOME_LEVEL_PAY[district.income_level] * 100)
	var note := "People here pay %d%% of the normal price." % pay
	if district.drift:
		var rising := district.drift > 0
		words += " ↑" if rising else " ↓"
		note += (
			" It is %d of %d steps toward the next level %s."
			% [absi(district.drift), Rules.INCOME_LEVEL_STEP, "up" if rising else "down"]
		)
	return Fact.new("wallet", words, district.income_level_name(), note)


static func _figures(sheet: Sheet, state: GameState, district: District, color: Color) -> void:
	var for_sale := district.owner == District.NOBODY
	var income := Economy.income(state, district)
	var about := "What it earns a quarter at this service."
	if for_sale:
		income = income_if_bought(state, district, district.industry)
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
		mood = "It will be %d or more next quarter, so the district earns nothing." % Rules.STRIKE
	elif next >= Rules.PROTEST:
		mood = (
			"It will be %d or more next quarter, so the district earns 25%% less." % Rules.PROTEST
		)
	var now_color := Strip.loud(district.anger)
	row.add_child(_big(Icons.anger(district.anger), str(district.anger), "Anger", mood, now_color))
	if not for_sale:
		var arrow := Look.label(" →", 44, Look.quiet, Look.DISPLAY)
		row.add_child(arrow)
		var after := Look.label(" %d" % next, Look.FIGURE, Strip.loud(next), Look.DISPLAY_BOLD)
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
	marks.custom_minimum_size.y = Look.TOUCH - 22
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var steps: Array[Array] = [
		[Rules.PROTEST, "protest", "Protest", "The district earns 25% less.", Look.WARNING],
		[Rules.STRIKE, "strike", "Strike", "The district earns nothing.", Look.DANGER],
		[Rules.REVOLT, "revolt", "Revolt", "The district throws its owner out.", Look.DANGER],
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


static func _mine(
	sheet: Sheet,
	state: GameState,
	district: District,
	act: Callable,
	open_leader: Callable,
	open_tree: Callable
) -> void:
	var services := Look.column(8)
	var headings := Look.row(0)
	headings.add_child(Look.space())
	var earns := "What each service earns a quarter."
	var moves := "How much anger moves each quarter with each service."
	for heading: Array in [["coin", "Income", earns], ["anger", "Anger", moves]]:
		var fact := Fact.new(heading[0], "", heading[1], heading[2])
		fact.custom_minimum_size.x = COLUMN
		fact.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		headings.add_child(fact)
	var edge := Control.new()
	edge.custom_minimum_size.x = ActionRow.SIDE
	headings.add_child(edge)
	services.add_child(headings)
	for tier in Rules.TIER_INCOME.size():
		services.add_child(_service(state, district, tier, act))
	sheet.add(tree_row(state, district, open_tree))
	sheet.add(campaign_row(state, district, act))
	if district.leader:
		var about := "Runs the district, and learns while it stays calm."
		sheet.add(SkillSheet.row(district.leader, about, open_leader))
	sheet.next_column()
	sheet.add(services)


## What keeps the player from a move, to add to its explanation.
static func lack_words(refusals: Array[String]) -> String:
	var words := ""
	for lack in refusals:
		if lack == "cash":
			words += " You can't afford it yet."
		elif lack in ["materials", "science", "influence", "power"]:
			words += " You need more %s." % lack
	return words


static func campaign_row(state: GameState, district: District, act: Callable) -> ActionRow:
	var player := state.player()
	var calm := Economy.campaign_calm(player, district)
	var can := Actions.can_campaign(player, district)
	var about := "An apology campaign calms people now. You can run one a quarter."
	if district.campaigned:
		about = "You have already apologized this quarter."
	elif district.anger == 0:
		about = "Nobody here is angry."
	elif not can:
		about = "You can't afford it yet."
	var trust := "What it uses up. Nobody believes a corp without any."
	var units := str(Costs.campaign_influence(district))
	return (
		ActionRow
		. listed(
			Fact.new("flowers", "", "Apologize", about),
			act.bind(Actions.campaign.bind(player, district), false),
			[
				Fact.new("anger", Look.change(-calm), "Anger", "Taken off now."),
				Fact.new("influence", units, "Influence", trust)
			],
			Look.money(Economy.campaign_cost(player, district)),
			not can
		)
		. refuse(Refusals.campaign(player, district))
	)


static func _service(state: GameState, district: District, tier: int, act: Callable) -> ActionRow:
	var chosen := tier == district.tier
	var move := Actions.set_tier.bind(state.player(), district, tier)
	var locked := tier > district.harshest_tier()
	var row := ActionRow.new(district.tier_name(tier), act.bind(move, false), locked, chosen)
	row.custom_minimum_size.y = Look.TOUCH
	var ink := Look.ON_ACCENT if chosen else (Look.quiet if locked else Look.text)
	var edge := Control.new()
	edge.custom_minimum_size.x = 20
	row.content.add_child(edge)
	row.content.add_child(Look.name_label(row.title, ink))
	if locked:
		for part in lock(tier, Look.BODY):
			row.content.add_child(part)
		row.content.add_child(Look.gap(ActionRow.SIDE))
		return row
	for words: String in [
		Look.money(Economy.income(state, district, tier)),
		Look.change(Economy.anger_change(state, district, tier))
	]:
		var figure := Look.label(words, Look.BODY, ink, Look.DISPLAY)
		figure.custom_minimum_size.x = COLUMN
		figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.content.add_child(figure)
	return row


## Says which level opens a service.
static func lock(tier: int, size: int) -> Array[Control]:
	var level := "Level %d" % Rules.TIER_LEVEL[tier]
	return [Look.picture("lock", Look.quiet, size), Look.label(level, size, Look.quiet)]


## Opens the upgrade tree. It shows what the next level costs, or how long the work still takes.
static func tree_row(state: GameState, district: District, open_tree: Callable) -> ActionRow:
	if district.building > 0:
		return _work_row(district, open_tree)
	var figure := ""
	if district.level < Rules.MAX_LEVEL:
		figure = Look.money(Economy.upgrade_cost(state, state.player(), district))
	var about := "Opens what this district can become."
	return ActionRow.listed(Fact.new("up", "", "Upgrade", about), open_tree, [], figure)


## Raises the district by a level. "branch" only matters while it has none.
static func upgrade_row(
	state: GameState, district: District, branch: String, act: Callable
) -> ActionRow:
	var player := state.player()
	var can := Actions.can_upgrade(state, player, district)
	var resource := Costs.upgrade_resource(district)
	var units := Costs.upgrade_units(player, district)
	var time := Costs.upgrade_time(state, player, district)
	var about := (
		"Raises the district to level %d in %s. Until then it goes on as it is."
		% [district.level + 1, Works.left_words(time)]
	)
	about += lack_words(Refusals.upgrade(state, player, district))
	var gain := Look.money_change(_upgrade_gain(state, district, branch))
	return (
		ActionRow
		. listed(
			Fact.new("up", "", "Upgrade", about),
			act.bind(Actions.upgrade.bind(state, player, district, branch), true),
			[
				Fact.new(
					"coin",
					gain,
					"Income",
					"What it adds a quarter to all your income, at this service."
				),
				Fact.new("time", str(time), "Quarters", "How long the work takes."),
				Fact.new(resource, str(units), resource.capitalize(), "What the upgrade uses up.")
			],
			Look.money(Economy.upgrade_cost(state, player, district)),
			not can
		)
		. refuse(Refusals.upgrade(state, player, district))
	)


static func _work_row(district: District, open_tree: Callable) -> ActionRow:
	var left := Works.left_words(district.building)
	var about := "Level %d is ready in %s. A strike pauses the work." % [district.level + 1, left]
	if district.opening:
		about = "It opens in %s and earns nothing until then." % left
	return ActionRow.listed(Fact.new("build", "", "Building", about), open_tree, [], left)


static func buy_row(state: GameState, district: District, act: Callable) -> ActionRow:
	var player := state.player()
	var can := Actions.can_buy(state, player, district)
	var about := "The district is yours at once, at the lowest service."
	var facts: Array[Fact] = []
	if district.refuses(player.index, state.turn):
		about = "They won't deal with you until Q%d." % district.grudge_until
		var until := "Q%d" % district.grudge_until
		facts.append(Fact.new("calendar", until, "Grudge", about, Look.WARNING))
	elif not can:
		about = "You can't afford it yet."
	return (
		ActionRow
		. listed(
			Fact.new("tag", "", "Buy the district", about),
			act.bind(Actions.buy.bind(state, player, district), true),
			facts,
			Look.money(Economy.price(state, player, district)),
			not can
		)
		. refuse(Refusals.buy(state, player, district))
	)


static func _build(sheet: Sheet, state: GameState, district: District, act: Callable) -> void:
	sheet.split()
	var made := 0
	for industry: String in Rules.INDUSTRIES:
		if made == ceili(Rules.INDUSTRIES.size() / 2.0):
			sheet.next_column()
		made += 1
		sheet.add(build_row(state, district, industry, act))


static func build_row(
	state: GameState, district: District, industry: String, act: Callable
) -> ActionRow:
	var player := state.player()
	var can := Actions.can_build(state, player, district, industry)
	var rule: Dictionary = Rules.INDUSTRIES[industry]
	var about: String = rule.effect
	about += " It opens in %s." % Works.left_words(Rules.BUILD_TIME)
	about += lack_words(Refusals.buy(state, player, district, industry))
	var earns := Look.money(income_if_bought(state, district, industry))
	var income := "What it would earn you a quarter at the lowest service."
	return (
		ActionRow
		. listed(
			Fact.new(industry, "", rule.name, about),
			act.bind(Actions.buy.bind(state, player, district, industry), true),
			[effect_fact(industry), Fact.new("coin", earns, "Income", income)],
			Look.money(Economy.price(state, player, district)),
			not can
		)
		. refuse(Refusals.buy(state, player, district, industry))
	)


static func _theirs(sheet: Sheet, state: GameState, district: District, act: Callable) -> void:
	sheet.next_column()
	sheet.add(stir_row(state, district, act))
	sheet.add(force_sale_row(state, district, act))
	sheet.add(MercSheet.war_row(state, "district", district, act))


static func stir_row(state: GameState, district: District, act: Callable) -> ActionRow:
	var player := state.player()
	var blocked := scheme_block(state)
	var stir := "Send agents to make people angrier. You can run one scheme a quarter."
	if blocked:
		stir = blocked
	elif player.cash < Rules.STIR_COST:
		stir = "You can't afford it yet."
	var odds := (
		"How often it works. More security here lowers it. If caught, anger rises by %d in all yours."
		% Rules.CAUGHT_ANGER
	)
	var chance := "%d%%" % roundi(Economy.stir_odds(state, player, district) * 100)
	var gain := Look.change(Economy.stir_anger(player))
	return (
		ActionRow
		. listed(
			Fact.new("molotov", "", "Stir up trouble", stir),
			act.bind(Schemes.stir.bind(state, player, district), false),
			[
				Fact.new("dice", chance, "Chance", odds),
				Fact.new("anger", gain, "Anger", "Added here if it works.")
			],
			Look.money(Rules.STIR_COST),
			not Schemes.can_stir(state, player, district)
		)
		. refuse(Refusals.stir(state, player))
	)


static func force_sale_row(state: GameState, district: District, act: Callable) -> ActionRow:
	var player := state.player()
	var blocked := scheme_block(state)
	var price := Economy.forced_sale_price(state, player, district)
	var sale := "The district is yours at once. It counts as your scheme this quarter."
	if district.anger < Rules.STRIKE:
		sale = "Only possible while the district is on strike."
	elif blocked:
		sale = blocked
	elif player.cash < price:
		sale = "You can't afford it yet."
	var needed := "The district has to be on strike, which starts at this much anger."
	return (
		ActionRow
		. listed(
			Fact.new("gavel", "", "Force a sale", sale),
			act.bind(Schemes.force_sale.bind(state, player, district), true),
			[Fact.new("strike", str(Rules.STRIKE), "Strike", needed)],
			Look.money(price),
			not Schemes.can_force_sale(state, player, district)
		)
		. refuse(Refusals.force_sale(state, player, district))
	)


## Why no scheme is possible at all right now, or an empty string.
static func scheme_block(state: GameState) -> String:
	if state.has_truce():
		return "The truce holds until Q%d." % state.truce_until
	if state.player().schemes >= Economy.scheme_limit(state, state.player()):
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


static func _upgrade_gain(state: GameState, district: District, branch: String) -> int:
	var before := district.to_data()
	var now := Economy.corp_income(state, state.player())
	district.next_branch = branch
	district.upgrade()
	var then := Economy.corp_income(state, state.player())
	for field in District.FIELDS:
		district.set(field, before[field])
	return then - now


static func income_if_bought(state: GameState, district: District, industry: String) -> int:
	var before := district.to_data()
	district.owner = GameState.PLAYER
	district.industry = industry
	district.tier = 0
	district.opening = false
	var earns := Economy.income(state, district)
	district.owner = before.owner
	district.industry = before.industry
	district.tier = before.tier
	return earns
