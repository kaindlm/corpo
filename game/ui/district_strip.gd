class_name DistrictStrip
extends RefCounted
## Fills the strip with a district and what the player can do there. DistrictSheet has the details.

const NAME_WIDTH := 140.0
## How much wider the first cell gets than the ones after it.
const NAME_SHARE := 1.2
const OFFER_WIDTH := 78.0
const PORTRAIT := 60.0


## "act" takes a Callable that makes a move. "open_details" opens the district on a full screen,
## "open_leader" the one who runs it, and "open_tree" its upgrades.
static func fill(
	strip: Strip,
	state: GameState,
	district: District,
	act: Callable,
	open_details: Callable,
	open_leader: Callable,
	open_tree: Callable,
	open_community: Callable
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
		strip.add(_upgrade(state, district, open_tree))
		strip.add(_community(state.player(), district, open_community))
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
	_keep_words(title, Look.DISPLAY_BOLD, Look.BODY)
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
	cell.content.add_child(SkillSheet.portrait(leader, PORTRAIT))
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
	var locked := tier > district.harshest_tier()
	var move := Actions.set_tier.bind(state.player(), district, tier)
	var cell := (
		ActionRow
		. new(district.tier_name(tier), act.bind(move, false), locked, chosen, true)
		. as_cell()
	)
	var ink := Look.ON_ACCENT if chosen else (Look.quiet if locked else Look.text)
	cell.content.add_child(_cell_name(cell.title, ink))
	cell.content.add_child(_filler())
	var figures := Look.row(4)
	if locked:
		for part in DistrictSheet.lock(tier, Look.SMALL):
			figures.add_child(part)
		cell.content.add_child(figures)
		return cell
	var income := Look.money(Economy.income(state, district, tier))
	figures.add_child(Look.label(income, Look.SMALL, ink, Look.TEXT_BOLD))
	figures.add_child(Look.space())
	figures.add_child(Look.picture("anger", ink, 24))
	var change := Look.change(Economy.anger_change(state, district, tier))
	figures.add_child(Look.label(change, Look.SMALL, ink, Look.TEXT_BOLD))
	cell.content.add_child(figures)
	return cell


## Opens the upgrade tree. Bright once the next level can be built.
static func _upgrade(state: GameState, district: District, open_tree: Callable) -> ActionRow:
	var row := DistrictSheet.tree_row(state, district, open_tree)
	var can := district.building > 0 or Actions.can_upgrade(state, state.player(), district)
	var cell := ActionRow.new(row.title, open_tree, false, false, true).as_cell()
	var figure := row.price_words if row.price_words else "%d/%d" % [district.level, district.level]
	_narrow(cell, row.about.icon, figure, can)
	row.free()
	return cell


## Opens the ways to calm people. Bright while one of them can start.
static func _community(player: Corp, district: District, open: Callable) -> ActionRow:
	var cell := ActionRow.new("Community", open, false, false, true).as_cell()
	var can := Rules.PROGRAMS.keys().any(
		func(program: String) -> bool: return Relations.can_run(player, district, program)
	)
	_narrow(cell, Look.icon("flowers"), "", can)
	return cell


## A move that costs something. Tapping it brings up what it does, with a button to go ahead.
## "make_row" makes that button. "figure" replaces the price on the strip.
static func _offer(make_row: Callable, named := false, figure := "") -> ActionRow:
	var row: ActionRow = make_row.call()
	var cell := ActionRow.new(row.title, Callable(), false, false, true).as_cell()
	var can := not row.button.disabled
	var price := figure if figure else row.price_words
	if named:
		var ink := Look.me if can else Look.quiet
		var icon := _icon(row.about.icon, ink)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		cell.content.add_child(icon)
		cell.content.add_child(_cell_name(cell.title, Look.text if can else Look.quiet))
		cell.content.add_child(_filler())
		cell.content.add_child(Look.label(price, Look.SMALL, ink, Look.TEXT_BOLD))
	else:
		_narrow(cell, row.about.icon, price, can)
	row.free()
	cell.button.pressed.connect(
		func() -> void: cell.get_tree().call_group(Fact.NOTES, "offer", cell, make_row.call())
	)
	return cell


## Fills a small cell at the end of the strip.
static func _narrow(cell: ActionRow, texture: Texture2D, figure: String, can: bool) -> void:
	var ink := Look.me if can else Look.quiet
	cell.custom_minimum_size.x = OFFER_WIDTH
	cell.size_flags_horizontal = Control.SIZE_FILL
	cell.content.alignment = BoxContainer.ALIGNMENT_CENTER
	cell.content.add_theme_constant_override("separation", 6)
	cell.content.add_child(_icon(texture, ink))
	var title := Look.label(cell.title, Look.SMALL, Look.text if can else Look.quiet, Look.DISPLAY)
	title.name = Strip.WIDE_ONLY
	cell.content.add_child(title)
	var price := Look.label(figure, Look.SMALL, ink, Look.TEXT_BOLD)
	for words: Label in [title, price]:
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.content.add_child(price)


static func _icon(texture: Texture2D, ink: Color) -> TextureRect:
	var made := TextureRect.new()
	made.texture = texture
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	made.custom_minimum_size = Vector2(40, 40)
	made.modulate = Icons.tint(texture, ink)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func _cell_name(words: String, ink: Color) -> Label:
	var made := Look.paragraph(words, Look.SMALL, ink, Look.DISPLAY)
	made.add_theme_constant_override("line_spacing", -2)
	_keep_words(made, Look.DISPLAY, Look.SMALL)
	return made


## Lets a label break between words but never inside one.
static func _keep_words(made: Label, font: Font, size: int) -> void:
	for word in made.text.split(" "):
		var width := font.get_string_size(word, 0, -1, size).x + 2
		made.custom_minimum_size.x = maxf(made.custom_minimum_size.x, width)


static func _filler() -> Control:
	var made := Look.space()
	made.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return made
