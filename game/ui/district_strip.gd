class_name DistrictStrip
extends RefCounted
## Fills the strip with a district and what the player can do there. DistrictSheet has the details.

const NAME_WIDTH := 140.0
## How much wider the first cell gets than the ones after it.
const NAME_SHARE := 1.2
const OFFER_WIDTH := 78.0


## "act" takes a Callable that makes a move. "open_details" opens the district on a full
## screen, and "open_leader" the one who runs it.
static func fill(
	strip: Strip,
	state: GameState,
	district: District,
	act: Callable,
	open_details: Callable,
	open_leader: Callable
) -> void:
	strip.add(_name_cell(state, district, open_details))
	if district.is_vacant():
		for industry: String in Rules.INDUSTRIES:
			var row := DistrictSheet.build_row.bind(state, district, industry, act)
			var earns := Look.money(DistrictSheet.income_if_bought(state, district, industry))
			strip.add(_offer(row, true, earns))
	elif district.owner == GameState.PLAYER:
		for tier in Rules.TIER_INCOME.size():
			strip.add(_service(state, district, tier, act))
		if district.level < Rules.MAX_LEVEL or district.building > 0:
			strip.add(_offer(DistrictSheet.upgrade_row.bind(state, district, act)))
		strip.add(_offer(DistrictSheet.campaign_row.bind(state, district, act)))
		strip.add(_leader_cell(district.leader, open_leader))
	elif district.owner == GameState.RIVAL:
		strip.add(_offer(DistrictSheet.stir_row.bind(state, district, act), true))
		strip.add(_offer(DistrictSheet.force_sale_row.bind(state, district, act), true))
		strip.add(_offer(MercSheet.war_row.bind(state, "district", district, act), true))
	else:
		var traits := HFlowContainer.new()
		traits.mouse_filter = Control.MOUSE_FILTER_IGNORE
		traits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		traits.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for fact in DistrictSheet.traits(state, district):
			traits.add_child(fact)
		var room := Strip.padded(traits, Strip.PADDING, 0)
		room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		room.size_flags_stretch_ratio = 2.0
		strip.add(room)
		strip.add(_offer(DistrictSheet.buy_row.bind(state, district, act), true))


static func _name_cell(state: GameState, district: District, open_details: Callable) -> ActionRow:
	var cell := ActionRow.new(district.title(), open_details, false, false, true).as_cell(true)
	cell.custom_minimum_size.x = NAME_WIDTH
	cell.size_flags_stretch_ratio = NAME_SHARE
	var top := Look.row(6)
	var color := Look.text
	if district.owner != District.NOBODY:
		color = Look.owner_color(district.owner)
	var title := Look.paragraph(district.title(), Look.BODY, Look.text, Look.DISPLAY_BOLD)
	title.add_theme_constant_override("line_spacing", -4)
	top.add_child(title)
	var more := Look.picture("more", Look.quiet, 26)
	more.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(more)
	cell.content.add_child(top)
	cell.content.add_child(_filler())
	if district.is_vacant():
		var cost := Look.row(8)
		var price := Look.money(Economy.price(state, state.player(), district))
		cost.add_child(Look.label(price, Look.STRIP_FIGURE, Look.me, Look.DISPLAY_BOLD))
		cost.add_child(Look.gap(8))
		cost.add_child(Look.picture("materials", Look.text, 28))
		cost.add_child(Look.label(str(Rules.BUILD_MATERIALS), Look.BODY, Look.text, Look.DISPLAY))
		cell.content.add_child(cost)
		return cell
	var income := Economy.income(state, district)
	if district.owner == District.NOBODY:
		income = DistrictSheet.income_if_bought(state, district, district.industry)
	var figure := Look.label(Look.money(income), Look.STRIP_FIGURE, color, Look.DISPLAY_BOLD)
	cell.content.add_child(figure)
	if district.owner != District.NOBODY:
		cell.content.add_child(
			Strip.mood(district.anger, DistrictSheet.next_anger(state, district))
		)
	return cell


static func _leader_cell(leader: Leader, open: Callable) -> ActionRow:
	var cell := ActionRow.new("Leader", open, false, false, true).as_cell()
	cell.name = Strip.ROOMY_ONLY
	cell.custom_minimum_size.x = OFFER_WIDTH
	cell.size_flags_horizontal = Control.SIZE_FILL
	cell.content.alignment = BoxContainer.ALIGNMENT_CENTER
	cell.content.add_theme_constant_override("separation", 6)
	var ink := Look.me if leader.points() > 0 else Look.text
	var icon := Look.picture("leader", ink, 40)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cell.content.add_child(icon)
	var title := Look.label(cell.title, Look.SMALL, Look.text, Look.DISPLAY)
	title.name = Strip.WIDE_ONLY
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.content.add_child(title)
	var words := "Rank %d" % leader.rank()
	if leader.points() > 0:
		words = "%d point%s" % [leader.points(), "" if leader.points() == 1 else "s"]
	var figure := Look.label(words, Look.SMALL, ink, Look.TEXT_BOLD)
	figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.content.add_child(figure)
	return cell


static func _service(state: GameState, district: District, tier: int, act: Callable) -> ActionRow:
	var chosen := tier == district.tier
	var move := Actions.set_tier.bind(state.player(), district, tier)
	var cell := (
		ActionRow
		. new(district.tier_name(tier), act.bind(move, false), false, chosen, true)
		. as_cell()
	)
	var ink := Look.ON_ACCENT if chosen else Look.text
	cell.content.add_child(_cell_name(cell.title, ink))
	cell.content.add_child(_filler())
	var figures := Look.row(4)
	var income := Look.money(Economy.income(state, district, tier))
	figures.add_child(Look.label(income, Look.SMALL, ink, Look.TEXT_BOLD))
	figures.add_child(Look.space())
	figures.add_child(Look.picture("anger", ink, 24))
	var change := Look.change(Economy.anger_change(state, district, tier))
	figures.add_child(Look.label(change, Look.SMALL, ink, Look.TEXT_BOLD))
	cell.content.add_child(figures)
	return cell


## A move that costs something. Tapping it brings up what it does, with a button to go ahead.
## "make_row" makes that button. "figure" replaces the price on the strip.
static func _offer(make_row: Callable, named := false, figure := "") -> ActionRow:
	var row: ActionRow = make_row.call()
	var cell := ActionRow.new(row.title, Callable(), false, false, true).as_cell()
	var can := not row.button.disabled
	var ink := Look.me if can else Look.quiet
	var icon := TextureRect.new()
	icon.texture = row.about.icon
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(40, 40)
	icon.modulate = Icons.tint(icon.texture, ink)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var price := Look.label(figure if figure else row.price_words, Look.SMALL, ink, Look.TEXT_BOLD)
	row.free()
	if named:
		icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		cell.content.add_child(icon)
		cell.content.add_child(_cell_name(cell.title, Look.text if can else Look.quiet))
		cell.content.add_child(_filler())
	else:
		cell.custom_minimum_size.x = OFFER_WIDTH
		cell.size_flags_horizontal = Control.SIZE_FILL
		cell.content.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.content.add_theme_constant_override("separation", 6)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.content.add_child(icon)
		var name_label := Look.label(
			cell.title, Look.SMALL, Look.text if can else Look.quiet, Look.DISPLAY
		)
		name_label.name = Strip.WIDE_ONLY
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.content.add_child(name_label)
	cell.content.add_child(price)
	cell.button.pressed.connect(
		func() -> void: cell.get_tree().call_group(Fact.NOTES, "offer", cell, make_row.call())
	)
	return cell


static func _cell_name(words: String, ink: Color) -> Label:
	var made := Look.paragraph(words, Look.SMALL, ink, Look.DISPLAY)
	made.add_theme_constant_override("line_spacing", -2)
	# Breaks between words but never inside one.
	for word in words.split(" "):
		var width := Look.DISPLAY.get_string_size(word, 0, -1, Look.SMALL).x + 2
		made.custom_minimum_size.x = maxf(made.custom_minimum_size.x, width)
	return made


static func _filler() -> Control:
	var made := Look.space()
	made.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return made
