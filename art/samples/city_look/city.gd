extends Node3D
## Builds the sample city from boxes and flat signs, grouped so each material is one draw call.

const Shaders := preload("shaders.gd")
const PITCH := 46.0
const LOT := 16.0
const HALF_WIDTH := 184.0
const MAP := 184
const STYLES: Array[String] = ["homes", "offices", "works"]

const PINK := Color(1.0, 0.06, 0.34)
const CYAN := Color(0.05, 0.62, 1.0)
const AMBER := Color(1.0, 0.45, 0.1)
const WHITE := Color(1.0, 0.85, 0.7)
const GREEN := Color(0.1, 1.0, 0.55)
const TALL_COLORS: Array[Color] = [PINK, Color(1, 0.08, 0.05), CYAN, AMBER]
const WIDE_COLORS: Array[Color] = [PINK, CYAN, AMBER, Color(0.0, 0.8, 0.55)]

const STEEL := Color(0.12, 0.125, 0.15)
const CONCRETE := Color(0.15, 0.14, 0.15)
const RUST := Color(0.3, 0.1, 0.045)

## Leave empty for the whole city, or set to keep only what stands inside this area.
var only := Rect2()
## The main pieces inside that area, for building the same block in another style.
var plan := []

var _dice := RandomNumberGenerator.new()
var _parts := {}
var _low := PackedVector3Array()
var _high := PackedVector3Array()
var _sign: ShaderMaterial


func build(folder: String) -> void:
	_dice.seed = 11
	_low.resize(MAP * MAP)
	_high.resize(MAP * MAP)
	for x in range(-4, 4):
		for z in range(-4, 4):
			_block(Vector3(x + 0.5, 0, z + 0.5) * PITCH)
	_streets()
	for key: Array in _parts:
		if key[0] in STYLES + ["sign", "tank"]:
			for part: Array in _parts[key]:
				_note_part(key[0], part[0], part[2])
	_assemble(folder)


func scroll_ads(share: float) -> void:
	_sign.set_shader_parameter("scroll", share)


func _add(kind: String, at: Transform3D, color: Color, own := Color(0, 0, 0, 0)) -> void:
	if only.has_area() and not only.has_point(Vector2(at.origin.x, at.origin.z)):
		return
	# Grouped in squares of two blocks, so whatever is off screen is skipped.
	var key := [kind, floori(at.origin.x / PITCH / 2), floori(at.origin.z / PITCH / 2)]
	if not _parts.has(key):
		_parts[key] = []
	_parts[key].append([at, color, own])


func _note(kind: String, at: Vector3, more: Dictionary) -> void:
	if only.has_point(Vector2(at.x, at.z)):
		more.merge({"kind": kind, "at": [at.x, at.y, at.z]})
		plan.append(more)


func _note_part(kind: String, at: Transform3D, own: Color) -> void:
	var size := at.basis.get_scale()
	var more := {"size": [size.x, size.y, size.z], "side": absf(at.basis.z.z) > 0.5}
	if kind == "sign":
		more.merge({"wide": own.r > 0.5, "which": roundi(own.g), "scroll": own.a})
	_note(kind, at.origin, more)


func _box(kind: String, size: Vector3, at: Vector3, color: Color, own := Color(0, 0, 0, 0)) -> void:
	_add(kind, Transform3D(Basis.from_scale(size), at), color, own)


func _beam(from: Vector3, to: Vector3, width: float, color: Color, kind := "small") -> void:
	var along := to - from
	var up := Vector3.RIGHT if absf(along.normalized().y) > 0.95 else Vector3.UP
	var turn := Basis.looking_at(along.normalized(), up)
	var size := Vector3(width, width, along.length())
	_add(kind, Transform3D(turn * Basis.from_scale(size), (from + to) / 2), color)


func _glow(at: Vector3, size: float, color: Color) -> void:
	_box("glow", Vector3(size, size, 1), at, color, Color(1, 0, 0, 0))


## Paints a sign's light into the maps that the walls and streets read.
func _shine(at: Vector3, color: Color, strength: float, reach: float, high := false) -> void:
	if only.has_area() and not only.has_point(Vector2(at.x, at.z)):
		return
	var middle := Vector2(at.x, at.z) / (HALF_WIDTH * 2) * MAP + Vector2.ONE * MAP / 2.0
	var wide := reach / (HALF_WIDTH * 2) * MAP
	var most := ceili(wide * 2.2)
	for x in range(maxi(0, int(middle.x) - most), mini(MAP, int(middle.x) + most + 1)):
		for y in range(maxi(0, int(middle.y) - most), mini(MAP, int(middle.y) + most + 1)):
			var away := Vector2(x + 0.5, y + 0.5).distance_to(middle) / wide
			var light := strength * exp(-away * away)
			var add := Vector3(color.r, color.g, color.b) * light
			if high:
				_high[y * MAP + x] += add
			else:
				_low[y * MAP + x] += add


func _pick(options: Array) -> Variant:
	return options[_dice.randi() % options.size()]


func _chance(share: float) -> bool:
	return _dice.randf() < share


func _block(middle: Vector3) -> void:
	_box("plain", Vector3(33, 0.3, 33), middle + Vector3(0, -0.1, 0), Color(0.1, 0.095, 0.105))
	var inner := 1.0 - clampf(Vector2(middle.x, middle.z).length() / 190.0, 0.0, 1.0)
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			var at := middle + Vector3(x, 0, z) * LOT / 2
			if _chance(0.14):
				_market(at)
				continue
			var tall := lerpf(3, 6.5, inner) * _dice.randf_range(0.6, 1.4)
			if _chance(0.22):
				tall *= 2.6
			_building(at, maxi(3, roundi(tall)), Vector2(x, z))


## A low market in place of a building, which opens up the view between towers.
func _market(at: Vector3) -> void:
	_note("market", at, {})
	for x in 4:
		for z in 3:
			var spot := at + Vector3((x - 1.5) * 3.8, 0, (z - 1) * 4.8)
			var color: Color = _pick([PINK, CYAN, AMBER, WHITE, AMBER, GREEN])
			_box(
				"small",
				Vector3(2.6, 1.0, 1.6),
				spot + Vector3.UP * 0.6,
				_pick([RUST, STEEL, CONCRETE])
			)
			_box("light", Vector3(2.5, 0.12, 0.1), spot + Vector3(0, 2.3, 0.9), color * 2.0)
			var cover := (
				Basis.from_euler(Vector3(0.25, 0, 0)) * Basis.from_scale(Vector3(3.2, 0.1, 2.6))
			)
			var cloth: Color = _pick(
				[
					Color(0.35, 0.05, 0.08),
					Color(0.05, 0.2, 0.26),
					Color(0.4, 0.22, 0.05),
					Color(0.3, 0.3, 0.33)
				]
			)
			_add("small", Transform3D(cover, spot + Vector3.UP * 2.6), cloth)
			_shine(spot + Vector3(0, 0, 1.5), color.lerp(WHITE, 0.4), 0.4, 3.5)
			for i in 3:
				_person(
					spot + Vector3(_dice.randf_range(-1.6, 1.6), 0, _dice.randf_range(1.6, 3.0))
				)


func _building(at: Vector3, floors: int, corner: Vector2) -> void:
	var style: String = _pick(STYLES)
	if floors > 16:
		style = _pick(["offices", "homes"])
	var tint := Color.from_hsv(_dice.randf(), 0.16, _dice.randf_range(0.7, 1.25))
	var width := float(_pick([12, 14, 14]))
	var depth := float(_pick([12, 14, 14]))
	var own := Color(_dice.randf(), _dice.randf(), _dice.randf_range(0.7, 1.3), 0)
	_shop(at, width + 0.6, depth + 0.6, corner)
	var low := 4.5
	var left := floors
	var tiers := 1 if floors < 8 else (2 if floors < 15 else 3)
	for tier in tiers:
		var part := left if tier == tiers - 1 else roundi(left * _dice.randf_range(0.45, 0.65))
		left -= part
		var high := part * 3.0
		var centre := at + Vector3(0, low + high / 2, 0)
		_box(style, Vector3(width, high, depth), centre, tint, own)
		_ledge(at + Vector3(0, low + high, 0), width, depth, tint)
		_details(centre, Vector3(width, high, depth), style)
		if tier == 0 or high > 14:
			_signs(centre, Vector3(width, high, depth), tier)
		low += high
		if tier < tiers - 1:
			width -= float(_pick([2, 4]))
			depth -= float(_pick([2, 4]))
	_roof(at + Vector3(0, low, 0), width, depth, floors)


func _ledge(at: Vector3, width: float, depth: float, tint: Color) -> void:
	var color := CONCRETE * tint
	for side: int in [-1, 1]:
		_box(
			"plain", Vector3(width + 0.5, 0.9, 0.35), at + Vector3(0, 0.2, side * depth / 2), color
		)
		_box(
			"plain", Vector3(0.35, 0.9, depth + 0.5), at + Vector3(side * width / 2, 0.2, 0), color
		)
	if _chance(0.3):
		var color_on: Color = _pick([PINK, CYAN, AMBER, CYAN])
		_box(
			"light",
			Vector3(width + 0.6, 0.14, 0.14),
			at + Vector3(0, -0.1, depth / 2 + 0.2),
			color_on * 2.2
		)
		_box(
			"light",
			Vector3(0.14, 0.14, depth + 0.6),
			at + Vector3(width / 2 + 0.2, -0.1, 0),
			color_on * 2.2
		)


## Air conditioners, balconies and pipes on the two sides the camera sees.
func _details(centre: Vector3, size: Vector3, style: String) -> void:
	var floors := roundi(size.y / 3)
	for front in 2:
		var span := size.x if front else size.z
		var out := Vector3(0, 0, 1) if front else Vector3(1, 0, 0)
		var along := Vector3(1, 0, 0) if front else Vector3(0, 0, 1)
		var face := centre + out * ((size.z if front else size.x) / 2)
		for level in floors:
			for bay in int(span / 2):
				var spot := face + along * (bay * 2 + 1 - span / 2)
				spot.y += level * 3 - size.y / 2 + 0.55
				if style == "offices" or not _chance(0.2):
					continue
				if _chance(0.6):
					_box(
						"small",
						along * 0.9 + out * 0.6 + Vector3.UP * 0.6,
						spot + out * 0.3,
						STEEL * _dice.randf_range(0.9, 1.9)
					)
				else:
					_box(
						"small",
						along * 1.9 + out * 1.0 + Vector3.UP * 0.12,
						spot + out * 0.5 - Vector3.UP * 0.25,
						CONCRETE
					)
					_box(
						"small",
						along * 1.9 + out * 0.06 + Vector3.UP * 0.6,
						spot + out * 0.98 + Vector3.UP * 0.2,
						RUST
					)
		if style != "offices":
			var pipe := face + along * (span / 2 - 0.25) + out * 0.2
			_box("small", Vector3(0.24, size.y, 0.24), pipe, _pick([RUST, STEEL]))


func _shop(at: Vector3, width: float, depth: float, corner: Vector2) -> void:
	_box("plain", Vector3(width, 4.5, depth), at + Vector3(0, 2.25, 0), CONCRETE * 0.8)
	for front in 2:
		var out := Vector3(0, 0, 1) if front else Vector3(1, 0, 0)
		var along := Vector3(1, 0, 0) if front else Vector3(0, 0, 1)
		var span := width if front else depth
		var face := at + out * ((depth if front else width) / 2)
		var on_street := (corner.y if front else corner.x) > 0
		var place := -span / 2 + 0.8
		while place < span / 2 - 2.5:
			var wide := _dice.randf_range(2.4, 4.5)
			wide = minf(wide, span / 2 - 0.6 - place)
			var spot := face + along * (place + wide / 2)
			place += wide + 0.6
			if _chance(0.2):
				_box(
					"small",
					along * wide + out * 0.1 + Vector3.UP * 2.8,
					spot + out * 0.05 + Vector3.UP * 1.6,
					STEEL
				)
				continue
			var color: Color = _pick([AMBER, WHITE, WHITE, CYAN, PINK, GREEN, AMBER])
			_box(
				"light",
				along * wide + out * 0.1 + Vector3.UP * 2.3,
				spot + out * 0.05 + Vector3.UP * 1.5,
				color.lerp(WHITE, 0.5) * _dice.randf_range(0.6, 1.2)
			)
			for post in 3:
				_box(
					"small",
					along * 0.1 + out * 0.16 + Vector3.UP * 2.4,
					spot + along * (post - 1) * wide * 0.33 + out * 0.08 + Vector3.UP * 1.5,
					Color(0.02, 0.02, 0.03)
				)
			var shelf := along * wide * 0.8 + out * 0.14 + Vector3.UP * 0.7
			_box("small", shelf, spot + out * 0.06 + Vector3.UP * 0.75, Color(0.05, 0.03, 0.04))
			if _chance(0.6):
				_box(
					"light",
					along * wide * 0.85 + out * 0.2 + Vector3.UP * 0.6,
					spot + out * 0.25 + Vector3.UP * 3.5,
					color * 2.0
				)
			var cover := Basis.from_euler(Vector3(0.3, 0, 0) if front else Vector3(0, 0, -0.3))
			cover = cover * Basis.from_scale(along * (wide + 0.3) + out * 1.6 + Vector3.UP * 0.1)
			_add(
				"small",
				Transform3D(cover, spot + out * 0.8 + Vector3.UP * 2.95),
				_pick([RUST, Color(0.05, 0.12, 0.16), Color(0.2, 0.03, 0.06)])
			)
			_shine(spot + out * 2.5, color.lerp(WHITE, 0.3), 0.5 if on_street else 0.3, 5.0)


func _signs(centre: Vector3, size: Vector3, tier: int) -> void:
	for front in 2:
		var out := Vector3(0, 0, 1) if front else Vector3(1, 0, 0)
		var along := Vector3(1, 0, 0) if front else Vector3(0, 0, -1)
		var span := size.x if front else size.z
		var face := centre + out * ((size.z if front else size.x) / 2)
		var turn := Basis(along, Vector3.UP, out)
		if size.y > 17 and _chance(0.42):
			var high := minf(size.y * _dice.randf_range(0.75, 1.1), 36.0)
			var wide := high / 8.0 * 1.15
			var which := _dice.randi() % 4
			var spot := face + along * _dice.randf_range(-0.3, 0.3) * (span - wide) + out * 1.5
			spot.y += (size.y - high) / 2 + 1.0
			_box(
				"plain",
				along.abs() * (wide + 0.5) + out * 0.5 + Vector3.UP * (high + 0.5),
				spot - out * 0.3,
				STEEL
			)
			_add(
				"sign",
				Transform3D(turn * Basis.from_scale(Vector3(wide, high, 1)), spot),
				Color.WHITE,
				Color(0, which, 1.3, _dice.randf())
			)
			_shine(spot + out * 5, TALL_COLORS[which], 1.1, 11.0, true)
			_shine(spot + out * 6, TALL_COLORS[which], 0.55, 10.0)
		elif _chance(0.4) and size.y > 7:
			var wide := minf(span * 0.8, 9.0)
			var which := _dice.randi() % 4
			var spot := face + out * 1.4
			spot.y += -size.y / 2 + wide / 4 + 1.0 if tier == 0 else size.y / 2 - wide / 4 - 1.5
			_box(
				"plain",
				along.abs() * (wide + 0.4) + out * 0.4 + Vector3.UP * (wide / 2 + 0.4),
				spot - out * 0.25,
				STEEL
			)
			_add(
				"sign",
				Transform3D(turn * Basis.from_scale(Vector3(wide, wide / 2, 1)), spot),
				Color.WHITE,
				Color(1, which, 1.3, 0)
			)
			_shine(spot + out * 4, WIDE_COLORS[which], 0.9, 8.0, tier > 0)
		if _chance(0.6) and size.y > 8:
			_blade(face + along * (span / 2 - 0.4) * _pick([-1, 1]), out, size.y)


## A narrow neon sign that sticks out from a wall, made of lit blocks.
func _blade(at: Vector3, out: Vector3, room: float) -> void:
	var color: Color = _pick([PINK, CYAN, AMBER, GREEN, PINK, CYAN])
	var count := _dice.randi_range(3, 6)
	var side := Vector3(out.z, 0, out.x)
	var spot := at + out * 1.1
	spot.y += -room / 2 + 2.0 + count * 0.65
	_box(
		"small",
		side * 0.3 + out * 1.5 + Vector3.UP * (count * 1.3 + 0.3),
		spot,
		Color(0.03, 0.03, 0.045)
	)
	for i in count:
		var tone := color if i % 2 == 0 else color.lerp(WHITE, 0.6)
		var middle := spot + Vector3.UP * (i - (count - 1) / 2.0) * 1.3
		for level in 3:
			if level == 1 or _chance(0.65):
				var reach := _dice.randf_range(0.5, 1.0)
				var bar := side * 0.4 + out * reach + Vector3.UP * 0.13
				_box("light", bar, middle + Vector3.UP * (level - 1) * 0.4, tone * 2.2)
		for edge: int in [-1, 0, 1]:
			if _chance(0.45):
				var bar := side * 0.4 + out * 0.13 + Vector3.UP * _dice.randf_range(0.45, 0.95)
				_box("light", bar, middle + out * edge * 0.42, tone * 2.2)
	_note(
		"blade", spot, {"count": count, "side": out.z > 0.5, "color": [color.r, color.g, color.b]}
	)
	_glow(spot + side * 0.4, 7.0, color * 0.16)
	_shine(spot + out * 2, color, 0.6, 6.0)


func _roof(at: Vector3, width: float, depth: float, floors: int) -> void:
	var clear := Vector2(width, depth) / 2 - Vector2(1.6, 1.6)
	for i in _dice.randi_range(3, 7):
		var size := Vector3(
			_dice.randf_range(0.9, 2.6), _dice.randf_range(0.6, 1.8), _dice.randf_range(0.9, 2.2)
		)
		var spot := (
			at
			+ Vector3(
				_dice.randf_range(-clear.x, clear.x),
				size.y / 2,
				_dice.randf_range(-clear.y, clear.y)
			)
		)
		_box("small", size, spot, _pick([STEEL, STEEL * 1.7, CONCRETE, RUST]))
		_box(
			"small",
			size * Vector3(0.7, 0.12, 0.7),
			spot + Vector3.UP * size.y * 0.54,
			Color(0.03, 0.03, 0.035)
		)
	if _chance(0.4):
		var spot := at + Vector3(-clear.x * 0.6, 0, -clear.y * 0.5)
		for x: int in [-1, 1]:
			for z: int in [-1, 1]:
				_box("small", Vector3(0.18, 1.8, 0.18), spot + Vector3(x, 0.9, z), STEEL)
		_box("tank", Vector3(3.2, 2.8, 3.2), spot + Vector3.UP * 3.2, _pick([RUST, STEEL * 1.4]))
	if _chance(0.3):
		var wide := minf(width, 10.0)
		var which := _dice.randi() % 4
		var turn := Basis.from_euler(Vector3(0, float(_pick([0.0, PI / 2])), 0))
		var spot := at + Vector3.UP * (wide / 4 + 2.0)
		var out := turn * Vector3.BACK
		var along := turn * Vector3.RIGHT
		_add(
			"sign",
			Transform3D(turn * Basis.from_scale(Vector3(wide, wide / 2, 1)), spot + out * 0.3),
			Color.WHITE,
			Color(1, which, 1.3, 0)
		)
		_box(
			"plain",
			along.abs() * (wide + 0.4) + out.abs() * 0.3 + Vector3.UP * (wide / 2 + 0.4),
			spot,
			STEEL
		)
		for post in 4:
			var foot := spot + along * (post - 1.5) * wide * 0.28
			_beam(Vector3(foot.x, at.y, foot.z), foot, 0.2, STEEL)
			_beam(Vector3(foot.x, at.y, foot.z) - out * 2.4, foot, 0.14, STEEL)
		_shine(spot + out * 5, WIDE_COLORS[which], 0.8, 9.0, true)
	if floors > 11:
		var mast := _dice.randf_range(5, 13)
		_box("small", Vector3(0.22, mast, 0.22), at + Vector3(1, mast / 2, 1), STEEL)
		_box("small", Vector3(1.6, 0.1, 0.1), at + Vector3(1, mast * 0.7, 1), STEEL)
		_box("light", Vector3(0.4, 0.4, 0.4), at + Vector3(1, mast, 1), Color(3, 0.15, 0.1))
		_glow(at + Vector3(1, mast, 1), 5.0, Color(0.5, 0.03, 0.02))
	if _chance(0.35):
		var steam := at + Vector3(clear.x * 0.5, 2, clear.y * 0.4)
		for i in 4:
			_glow(
				steam + Vector3(i * 0.9, i * 1.9, -i * 0.5),
				3.5 + i * 1.8,
				Color(0.09, 0.07, 0.11) * (1.0 - i * 0.2)
			)


func _streets() -> void:
	for line in range(-4, 5):
		var along_z := line * PITCH
		for step in range(-15, 16):
			var place := step * 11.5
			if absf(fposmod(place + PITCH / 2, PITCH) - PITCH / 2) < 9:
				continue
			_lamp(Vector3(along_z + 7.3, 0, place), Vector3.LEFT)
			_lamp(Vector3(place, 0, along_z + 7.3), Vector3.FORWARD)
		for i in 34:
			_car(Vector3(along_z, 0, _dice.randf_range(-HALF_WIDTH, HALF_WIDTH)), true)
			_car(Vector3(_dice.randf_range(-HALF_WIDTH, HALF_WIDTH), 0, along_z), false)
		for i in 60:
			_person(
				Vector3(
					along_z + _pick([-1, 1]) * _dice.randf_range(7.0, 8.6),
					0,
					_dice.randf_range(-HALF_WIDTH, HALF_WIDTH)
				)
			)
			_person(
				Vector3(
					_dice.randf_range(-HALF_WIDTH, HALF_WIDTH),
					0,
					along_z + _pick([-1, 1]) * _dice.randf_range(7.0, 8.6)
				)
			)
		_power_line(along_z - 7.6)


func _lamp(at: Vector3, out: Vector3) -> void:
	_box("small", Vector3(0.18, 6.5, 0.18), at + Vector3.UP * 3.25, STEEL)
	_box(
		"small",
		out.abs() * 1.8 + Vector3(0.12, 0.12, 0.12),
		at + out * 0.9 + Vector3.UP * 6.5,
		STEEL
	)
	var head := at + out * 1.8 + Vector3.UP * 6.4
	_box("light", Vector3(0.5, 0.12, 0.5), head, Color(2.6, 1.6, 0.8))
	_box(
		"glow",
		Vector3(5.5, 6.4, 1),
		head - Vector3.UP * 3.2,
		Color(0.16, 0.085, 0.035),
		Color(1, 1, 0, 0)
	)
	_shine(head, AMBER, 0.42, 4.5)


func _car(at: Vector3, on_z: bool) -> void:
	var way: int = _pick([-1, 1])
	var forward := (Vector3.BACK if on_z else Vector3.RIGHT) * way
	var side := Vector3(forward.z, 0, -forward.x)
	var spot: Vector3 = at - side * _pick([1.8, 4.7])
	var cross := fposmod((at.z if on_z else at.x) + PITCH / 2, PITCH) - PITCH / 2
	if absf(cross) < 8:
		return
	var color: Color = _pick(
		[
			Color(0.03, 0.03, 0.045),
			Color(0.2, 0.2, 0.24),
			Color(0.25, 0.02, 0.04),
			Color(0.3, 0.2, 0.03)
		]
	)
	var long := forward.abs()
	var wide := side.abs()
	_box("small", long * 4.4 + wide * 1.9 + Vector3.UP * 0.75, spot + Vector3.UP * 0.7, color)
	_box(
		"small",
		long * 2.3 + wide * 1.65 + Vector3.UP * 0.6,
		spot + Vector3.UP * 1.3 - forward * 0.2,
		Color(0.02, 0.025, 0.035)
	)
	_box(
		"light",
		long * 0.1 + wide * 1.7 + Vector3.UP * 0.16,
		spot + forward * 2.2 + Vector3.UP * 0.75,
		Color(2.6, 2.4, 2.0)
	)
	_box(
		"light",
		long * 0.1 + wide * 1.7 + Vector3.UP * 0.14,
		spot - forward * 2.2 + Vector3.UP * 0.85,
		Color(3.0, 0.1, 0.12)
	)
	var flat := Basis(side, forward, Vector3.UP)
	_add(
		"glow",
		Transform3D(
			flat * Basis.from_scale(Vector3(4.5, 9, 1)), spot + forward * 5.5 + Vector3.UP * 0.12
		),
		Color(0.3, 0.27, 0.2),
		Color(0, 0, 0, 0)
	)
	_add(
		"glow",
		Transform3D(
			flat * Basis.from_scale(Vector3(3.5, 4, 1)), spot - forward * 3.4 + Vector3.UP * 0.12
		),
		Color(0.3, 0.01, 0.02),
		Color(0, 0, 0, 0)
	)


func _person(at: Vector3) -> void:
	_box(
		"small",
		Vector3(0.42, 1.35, 0.34),
		at + Vector3.UP * 0.75,
		Color(0.04, 0.04, 0.06) * _dice.randf_range(0.8, 3.0)
	)
	_box("small", Vector3(0.24, 0.28, 0.24), at + Vector3.UP * 1.57, Color(0.3, 0.18, 0.13))
	if _chance(0.5):
		var color: Color = _pick(
			[
				Color(0.04, 0.04, 0.05),
				Color(0.35, 0.03, 0.07),
				Color(0.03, 0.15, 0.22),
				Color(0.4, 0.4, 0.42)
			]
		)
		_box("umbrella", Vector3(1.5, 0.45, 1.5), at + Vector3.UP * 2.1, color)


func _power_line(x: float) -> void:
	var last: Array[Vector3] = []
	for step in range(-8, 9):
		var foot := Vector3(x, 0, step * PITCH / 2 + 9.5)
		_box("small", Vector3(0.28, 9.5, 0.28), foot + Vector3.UP * 4.75, RUST * 0.6)
		var ends: Array[Vector3] = []
		for level: float in [8.2, 9.2]:
			_box("small", Vector3(2.4, 0.16, 0.16), foot + Vector3.UP * level, RUST * 0.6)
			ends.append(foot + Vector3(-1.1, level + 0.1, 0))
			ends.append(foot + Vector3(1.1, level + 0.1, 0))
		_box("small", Vector3(0.6, 1.0, 0.6), foot + Vector3(0.4, 7.0, 0), STEEL)
		for i in last.size():
			var before := last[i]
			for part in 6:
				var a := (
					before.lerp(ends[i], part / 6.0)
					- Vector3.UP * 4.8 * (part / 6.0) * (1 - part / 6.0)
				)
				var next := (part + 1) / 6.0
				var b := before.lerp(ends[i], next) - Vector3.UP * 4.8 * next * (1 - next)
				_beam(a, b, 0.07, Color(0.01, 0.01, 0.012))
		last = ends


func _light_map(values: PackedVector3Array) -> ImageTexture:
	var image := Image.create_empty(MAP, MAP, false, Image.FORMAT_RGBH)
	for y in MAP:
		for x in MAP:
			var value := values[y * MAP + x]
			image.set_pixel(x, y, Color(value.x, value.y, value.z))
	return ImageTexture.create_from_image(image)


static func _load_image(path: String) -> ImageTexture:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _assemble(folder: String) -> void:
	var box := BoxMesh.new()
	var tank := CylinderMesh.new()
	tank.height = 1.0
	tank.radial_segments = 12
	tank.rings = 0
	var umbrella := CylinderMesh.new()
	umbrella.height = 1.0
	umbrella.top_radius = 0.03
	umbrella.radial_segments = 8
	umbrella.rings = 0
	umbrella.cap_bottom = false
	var plain := Shaders.make(Shaders.PLAIN)
	_sign = Shaders.make(Shaders.SIGN)
	_sign.set_shader_parameter("ads", _load_image(folder + "/ads.png"))
	var kinds := {
		"plain": [box, plain],
		"small": [box, plain],
		"tank": [tank, plain],
		"umbrella": [umbrella, plain],
		"light": [box, Shaders.make(Shaders.LIGHT)],
		"sign": [QuadMesh.new(), _sign],
		"glow": [QuadMesh.new(), Shaders.make(Shaders.GLOW)],
	}
	for style in STYLES:
		var wall := Shaders.make(Shaders.WALL)
		for part: String in ["color", "glow", "normal"]:
			wall.set_shader_parameter(
				"wall_" + part, _load_image("%s/%s_%s.png" % [folder, style, part])
			)
		kinds[style] = [box, wall]
	var street := Shaders.make(Shaders.STREET)
	var puddles := NoiseTexture2D.new()
	puddles.seamless = true
	puddles.noise = FastNoiseLite.new()
	puddles.noise.frequency = 0.012
	puddles.generate_mipmaps = true
	street.set_shader_parameter("puddles", puddles)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2.ONE * HALF_WIDTH * 2
	ground.material_override = street
	add_child(ground)

	# The wet street is see-through, with a mirrored copy of the city below it.
	var mirror := Node3D.new()
	mirror.scale.y = -1
	mirror.position.y = -0.02
	add_child(mirror)
	var low := _light_map(_low)
	var high := _light_map(_high)
	for key: Array in _parts:
		var kind: String = key[0]
		var parts: Array = _parts[key]
		var group := MultiMesh.new()
		group.transform_format = MultiMesh.TRANSFORM_3D
		group.use_colors = true
		group.use_custom_data = true
		group.mesh = kinds[kind][0]
		group.instance_count = parts.size()
		for i in parts.size():
			group.set_instance_transform(i, parts[i][0])
			group.set_instance_color(i, parts[i][1])
			group.set_instance_custom_data(i, parts[i][2])
		for parent: Node3D in [self, mirror]:
			if parent == mirror and kind in ["small", "tank", "umbrella"]:
				continue
			var shown := MultiMeshInstance3D.new()
			shown.multimesh = group
			shown.material_override = kinds[kind][1]
			if parent == mirror or kind in ["light", "sign", "glow", "small", "umbrella"]:
				shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(shown)
	var materials: Array[ShaderMaterial] = [street, plain, _sign, kinds["light"][1]]
	for style in STYLES:
		materials.append(kinds[style][1])
	for material in materials:
		material.set_shader_parameter("street_light", low)
		material.set_shader_parameter("high_light", high)
