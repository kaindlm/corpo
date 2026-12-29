extends SceneTree
## Renders a sample of the map with the game's events drawn on it. Run through render.sh.
## Nothing here is used by the game.

const Shaders := preload("res://game/city/gritty_shaders.gd")
const Flash := preload("res://game/city/street_life_shaders.gd")
const COMPANIES := "res://game/prototypes/gritty_block/companies/"
const BLOCK := 46.0
## Extra metres between districts, so that the streets around them become avenues.
const GAP := 21.0
## The middle of the avenues between districts, and of those around the city.
const AVENUE := BLOCK + GAP / 2
const RING := BLOCK * 3 + GAP * 1.5
const CORPS := {"mine": Color(1.0, 0.25, 0.75), "theirs": Color(0.1, 0.8, 1.0)}
const GOODS := Color(1.0, 0.5, 0.1)
const POWER := Color(1.0, 0.85, 0.3)
## Owner, income level, and the building that shows the industry, for each district.
const DISTRICTS: Array[Array] = [
	["theirs", "slums", "gristwell"],
	["theirs", "low_middle", "evernoon"],
	["theirs", "middle", "softglove"],
	["", "middle", "tolerable"],
	["mine", "low_middle", "evernoon"],
	["mine", "low", "tres_sombras"],
	["", "", ""],
	["mine", "high_middle", ""],
	["mine", "high", "autoplay"],
]
const STRIKE := 0
const PLOT := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform vec3 owner;
void fragment() {
	vec2 place = abs(UV - 0.5) * 110.0;
	vec2 outside = max(place - 41.6, 0.0);
	float edge = length(outside) + min(max(place.x, place.y) - 41.6, 0.0);
	float line = 1.0 - smoothstep(0.7, 1.1, abs(edge));
	float glow = exp(-abs(edge) * 0.22) * 0.4;
	ALBEDO = owner * (line + glow) * 0.34 * (1.0 - smoothstep(6.0, 11.0, edge));
}
"

var city: Node3D
var camera: Camera3D
var surfaces: CitySurfaces
var mirror := SubViewport.new()
var mirror_camera := Camera3D.new()
var dice := RandomNumberGenerator.new()


func _init() -> void:
	_run()


func _run() -> void:
	await process_frame
	root.msaa_3d = Viewport.MSAA_4X
	RenderingServer.render_loop_enabled = false
	while not CitySurfaces.is_ready():
		await process_frame
	city = load("res://game/city/city.tscn").instantiate()
	city.set_script(null)
	camera = city.get_node("Camera")
	camera.set_script(null)
	camera.cull_mask = 1
	root.add_child(city)
	dice.seed = 5
	_mirror()
	surfaces = CitySurfaces.new(mirror.get_texture())
	_ground()
	for i in DISTRICTS.size():
		_district(i)
	_scenery()
	_life()
	_rain()
	surfaces.show_time(2.0)
	surfaces.set_all("clear_radius", 215.0)
	var shots := {
		"map": [Vector3(6, 0, 6), 236.0],
		"goods": [Vector3(70, 0, 62), 100.0],
		"unrest": [Vector3(158, 0, 24), 66.0],
		"war": [Vector3(112, 0, -56), 66.0],
	}
	var wanted := OS.get_cmdline_user_args()
	for shot: String in shots:
		if wanted and shot not in wanted:
			continue
		camera.size = shots[shot][1]
		camera.position = shots[shot][0] + camera.basis.z * 250.0
		mirror_camera.global_transform = camera.global_transform
		mirror_camera.size = camera.size
		for block: BlockView in get_nodes_in_group("block"):
			block.show_far(camera.size > 100.0)
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await process_frame
		root.get_texture().get_image().save_png("res://build/living/%s.png" % shot)
		var drawn := RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME
		print("%s: %d triangles" % [shot, RenderingServer.get_rendering_info(drawn)])
		RenderingServer.render_loop_enabled = false
	quit()


func _mirror() -> void:
	mirror.size = root.size / 2
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	mirror_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	mirror_camera.far = 600
	mirror_camera.cull_mask = BlockView.MIRROR_LAYER
	mirror_camera.environment = Environment.new()
	mirror_camera.environment.background_mode = Environment.BG_COLOR
	mirror_camera.environment.background_color = Color(0.05, 0.05, 0.047)
	mirror.add_child(mirror_camera)
	root.add_child(mirror)


func _ground() -> void:
	var road: ArrayMesh = load(BlockLooks.FOLDER + "middle_road.res")
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 1200
	_mesh(plane, surfaces.dress(road, "low_middle")[0], Vector3.DOWN * 0.05)


## The corner of one of the four blocks of a district.
static func corner(district: int, part: int) -> Vector3:
	var x := (district % 3) * 2 - 3 + part % 2
	var z := floori(district / 3.0) * 2 - 3 + floori(part / 2.0)
	return place(x, z)


## The corner of a block, counted from the middle of the city.
static func place(x: int, z: int) -> Vector3:
	var shift := Vector3(floori((x + 1) / 2.0), 0, floori((z + 1) / 2.0)).clampf(-2.0, 2.0)
	return Vector3(x, 0, z) * BLOCK + shift * GAP


func _district(index: int) -> void:
	var who: String = DISTRICTS[index][0]
	var level: String = DISTRICTS[index][1]
	var landmark: String = DISTRICTS[index][2]
	var corp: String = {"mine": "lagoon", "theirs": "bridge", "": ""}[who]
	for part in 4:
		if part == 3 and landmark:
			_landmark(landmark, corner(index, 3), index == STRIKE)
			continue
		var looks: Array = BlockLooks.SKINS.get(level, [""])
		_block(
			corner(index, part),
			level,
			looks[(index + part) % looks.size()],
			corp,
			0.12 if index == STRIKE else 1.0
		)
	var line := ShaderMaterial.new()
	line.shader = Shader.new()
	line.shader.code = PLOT
	var color: Color = CORPS.get(who, Color(0.25, 0.25, 0.3))
	line.set_shader_parameter("owner", Vector3(color.r, color.g, color.b))
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 110
	_mesh(plane, line, corner(index, 3) + Vector3(0, 0.35, 0))


func _block(at: Vector3, level: String, look: String, corp: String, lit: float) -> void:
	var block := BlockView.new(surfaces, lit != 0.22)
	block.position = at + Vector3.DOWN * dice.randf() * 0.02
	block.add_to_group("block")
	city.add_child(block)
	block.show_look(level if level else "slums", look, corp)
	block.set_lit(lit)


func _landmark(title: String, at: Vector3, dark: bool) -> void:
	const GROW := 1.75
	for part: String in ["solid", "paving"]:
		var mesh: ArrayMesh = load(COMPANIES + "%s_%s.res" % [title, part])
		var materials := surfaces.dress(mesh, "middle", title)
		for upside in [false, true] if part == "solid" else [false]:
			var shown := MeshInstance3D.new()
			shown.mesh = mesh
			for i in materials.size():
				if mesh.surface_get_name(i) == "sign":
					materials[i].set_shader_parameter("ads", load(COMPANIES + title + "_ads.jpg"))
				shown.set_surface_override_material(i, materials[i])
			shown.position = at + Vector3(23, 0, 23) * (1 - GROW)
			shown.scale = Vector3(GROW, -GROW if upside else GROW, GROW)
			if upside:
				shown.layers = 2
			city.add_child(shown)
			shown.set_instance_shader_parameter("lit", 0.12 if dark else 1.0)


func _scenery() -> void:
	for x in range(-7, 7):
		for z in range(-7, 7):
			if (x >= -3 and x < 3 and z >= -3 and z < 3) or absi(x + z + 1) > 6 or absi(x - z) > 8:
				continue
			var kind: Array = CityView.AROUND[dice.randi() % CityView.AROUND.size()]
			_block(place(x, z), kind[0], kind[1], "", 0.22)


func _life() -> void:
	_markings()
	# Goods leave the factory in 5 for the building site in 7. Streets run along whole blocks.
	var goods: Array[Vector3] = [Vector3(RING - 14, 0, AVENUE - 7), Vector3(0, 0, AVENUE - 7)]
	_trail(goods, GOODS)
	_convoy(goods, 15.0, 6.0, _truck.bind(GOODS))
	_crane(corner(7, 3) + Vector3(23, 0, 23))
	# Power runs from the plant in 4 to every district of the same corp.
	var plant := corner(4, 3) + Vector3(23, 52, 23)
	for target: Vector3 in [corner(5, 2), corner(7, 1), corner(8, 0)]:
		_cable(plant, target + Vector3(23, 32, 23))
	_cable(corner(1, 3) + Vector3(23, 52, 23), corner(2, 2) + Vector3(23, 38, 23))
	_smoke(corner(5, 3) + Vector3(23, 60, 23))
	# People protest at the outer side of 5.
	_crowd(Vector3(RING - 9, 0, 20), 420, Vector2(15, 62))
	for at: Vector3 in [Vector3(-10, 3, -8), Vector3(-6, 3, 14), Vector3(-12, 3, 36)]:
		_glow(Vector3(RING, 0, 4) + at, Vector2(20, 20), Color(1.0, 0.16, 0.05) * 0.6)
	var police := StreetLife.new()
	police.add_event("police", surfaces.dress.bind("middle"))
	for material in police.materials:
		surfaces.adopt(material)
	police.position = Vector3(RING - 42, 0, 14)
	city.add_child(police)
	# War: the other corp's convoy and drones at the border between 2 and 5.
	var far := BLOCK * 3 + GAP - 6
	var front: Array[Vector3] = [Vector3(far, 0, -AVENUE - 6), Vector3(AVENUE, 0, -AVENUE - 6)]
	_trail(front, CORPS.theirs)
	_convoy(front, 14.0, 3.0, _armor.bind(CORPS.theirs))
	for at: Vector3 in [Vector3(82, 26, -58), Vector3(104, 31, -60), Vector3(128, 26, -58)]:
		_drone(at, CORPS.theirs)
	var own: Array[Vector3] = [Vector3(AVENUE + 14, 0, -AVENUE + 2), Vector3(far, 0, -AVENUE + 2)]
	_convoy(own, 17.0, 0.0, _armor.bind(CORPS.mine))
	# Ordinary traffic, denser where districts earn more.
	for lane: Array in [
		[-RING, 60.0],
		[-AVENUE, 44.0],
		[0.0, 34.0],
		[AVENUE, 22.0],
		[BLOCK * 2 + GAP, 18.0],
		[RING, 26.0]
	]:
		for aside: float in [2.0, 7.0] if absf(lane[0]) in [AVENUE, RING] else [0.0]:
			for flip in 4:
				var path: Array[Vector3] = [Vector3(-170, 0, lane[0]), Vector3(170, 0, lane[0])]
				if flip % 2:
					path = [Vector3(lane[0], 0, -170), Vector3(lane[0], 0, 170)]
				if flip > 1:
					path.reverse()
				var way := (path[1] - path[0]).normalized()
				path[0] += way.cross(Vector3.UP) * aside
				path[1] += way.cross(Vector3.UP) * aside
				_convoy(path, lane[1], dice.randf() * 9, _car)
	var walkers := StreetLife.new()
	var corners: Array[Vector3] = []
	for i in [3, 4, 5, 7, 8, 8, 7]:
		for part in 4:
			corners.append(corner(i, part))
	walkers.add_crowd("middle", corners)
	for material in walkers.materials:
		surfaces.adopt(material)
	city.add_child(walkers)


## Lane lines, and a green strip along the middle of the avenues.
func _markings() -> void:
	for at: float in [-RING, -AVENUE, AVENUE, RING]:
		for turned in 2:
			var road := _group(
				Vector3(at, 0.02, 0) if turned else Vector3(0, 0, at), turned * PI / 2
			)
			for i in 90:
				var along := -200.0 + i * 4.5
				if fposmod(along, BLOCK * 2 + GAP) < 30:
					continue
				for aside: float in [-5.6, 5.6]:
					_box(
						road,
						Vector3(2.2, 0.03, 0.18),
						Vector3(along, 0.04, aside),
						Color(0.5, 0.5, 0.46)
					)


## Calls make(at, turn) every few metres along a path, keeping to the right of the street.
func _convoy(path: Array[Vector3], gap: float, start: float, make: Callable) -> void:
	for i in path.size() - 1:
		var way := (path[i + 1] - path[i]).normalized()
		var right := way.cross(Vector3.UP)
		var gone := start
		while gone < path[i].distance_to(path[i + 1]) - 4:
			var spot := path[i] + way * gone
			gone += gap * dice.randf_range(0.8, 1.2)
			# Cars keep clear of the protest and the front line.
			if (
				make == _car
				and (
					(absf(spot.x - RING) < 12 and absf(spot.z - 20) < 42)
					or (spot.x > AVENUE and spot.x < RING - 14 and absf(spot.z + AVENUE) < 12)
				)
			):
				continue
			make.call(spot + right * 1.9, atan2(way.x, way.z))


func _truck(at: Vector3, turn: float, color: Color) -> void:
	var truck := _group(at, turn)
	_box(truck, Vector3(2.7, 2.9, 8.5), Vector3(0, 2.3, -1.5), color * 0.5, color * 0.13)
	_box(truck, Vector3(2.5, 2.6, 2.4), Vector3(0, 1.7, 4.2), Color(0.3, 0.3, 0.32))
	_lights(truck, 5.6)


func _armor(at: Vector3, turn: float, color: Color) -> void:
	var truck := _group(at, turn)
	_box(truck, Vector3(3.0, 1.9, 6.5), Vector3(0, 1.4, 0), Color(0.12, 0.12, 0.14))
	_box(truck, Vector3(2.0, 1.1, 2.6), Vector3(0, 2.8, -0.6), Color(0.16, 0.16, 0.18))
	for side: float in [-1.52, 1.52]:
		_box(truck, Vector3(0.12, 0.5, 6.4), Vector3(side, 1.7, 0), color, color * 1.3)
	_box(truck, Vector3(1.2, 0.12, 1.6), Vector3(0, 3.4, -0.6), color, color * 0.9)
	_lights(truck, 3.4)


func _car(at: Vector3, turn: float) -> void:
	var paint: Color = [
		Color(0.35, 0.35, 0.37),
		Color(0.1, 0.1, 0.12),
		Color(0.35, 0.06, 0.05),
		Color(0.08, 0.14, 0.25)
	][dice.randi() % 4]
	var car := _group(at, turn)
	_box(car, Vector3(1.9, 0.8, 4.4), Vector3(0, 0.8, 0), paint)
	_box(car, Vector3(1.6, 0.6, 2.2), Vector3(0, 1.45, -0.2), Color(0.06, 0.07, 0.09))
	_lights(car, 2.3)


func _lights(car: Node3D, front: float) -> void:
	_box(
		car,
		Vector3(1.8, 0.35, 0.2),
		Vector3(0, 0.9, front),
		Color.WHITE,
		Color(1.0, 0.92, 0.7) * 1.2
	)
	_box(
		car,
		Vector3(1.8, 0.35, 0.2),
		Vector3(0, 0.9, -front),
		Color.RED,
		Color(1.0, 0.05, 0.03) * 0.8
	)
	var beam := Color(1.0, 0.9, 0.7) * 0.05
	_flat(car, Vector2(4.5, 9), Vector3(0, 0.12, front + 4.5), beam)


## Goods and money that move get a line of light along the street.
func _trail(path: Array[Vector3], color: Color) -> void:
	for i in path.size() - 1:
		var way := path[i + 1] - path[i]
		var node := _group((path[i] + path[i + 1]) / 2, atan2(way.x, way.z))
		_flat(node, Vector2(9, way.length() + 5), Vector3(0, 0.2, 0), color * 0.22)
		# A faint copy shows through the buildings, so that the whole route can be followed.
		_flat(node, Vector2(5, way.length() + 3), Vector3(0, 0.2, 0), color * 0.05, true)


func _cable(from: Vector3, to: Vector3) -> void:
	var last := from
	for i in range(1, 25):
		var share := i / 24.0
		var spot := from.lerp(to, share) + Vector3.DOWN * 22.0 * share * (1.0 - share)
		var node := Node3D.new()
		city.add_child(node)
		node.look_at_from_position((last + spot) / 2, spot, Vector3.UP)
		_box(
			node,
			Vector3(0.35, 0.35, last.distance_to(spot) + 0.1),
			Vector3.ZERO,
			POWER,
			POWER * (1.1 if i % 6 < 3 else 0.35)
		)
		last = spot
	_glow(to, Vector2(9, 9), POWER * 0.3)


func _smoke(at: Vector3) -> void:
	for i in 7:
		var material := Shaders.make(Shaders.STEAM)
		material.set_shader_parameter("tint", Vector3(0.12, 0.085, 0.05))
		material.set_shader_parameter("strength", 1.0 - i * 0.07)
		material.set_shader_parameter("seed", i * 0.31)
		var size := 22.0 + i * 9
		_sprite(at + Vector3(-9.0 * i, 6 + 2.0 * i, 6.0 * i), Vector2(size, size * 0.9), material)


func _crowd(middle: Vector3, count: int, area: Vector2) -> void:
	for i in count:
		var at := (
			middle
			+ Vector3(dice.randf_range(-0.5, 0.5) * area.x, 0, dice.randf_range(-0.5, 0.5) * area.y)
		)
		var person := _group(at, dice.randf_range(-0.6, 0.6))
		var coat: Color = StreetLife.COATS[dice.randi() % StreetLife.COATS.size()]
		_box(person, Vector3(0.6, 1.3, 0.4), Vector3(0, 0.9, 0), coat * 1.6)
		_box(person, Vector3(0.32, 0.36, 0.32), Vector3(0, 1.75, 0), Color(0.5, 0.35, 0.27))
		if i % 5 == 0:
			_box(person, Vector3(0.08, 2.2, 0.08), Vector3(0.3, 2.2, 0), Color(0.4, 0.3, 0.2))
			_box(
				person,
				Vector3(1.9, 1.2, 0.08),
				Vector3(0.3, 3.5, 0),
				Color(0.85, 0.82, 0.72),
				Color(0.1, 0.095, 0.08)
			)


func _drone(at: Vector3, color: Color) -> void:
	var drone := _group(at, 0.4)
	drone.scale = Vector3.ONE * 1.5
	_box(drone, Vector3(5.5, 0.9, 1.4), Vector3.ZERO, Color(0.12, 0.12, 0.14))
	_box(drone, Vector3(1.4, 0.9, 5.5), Vector3.ZERO, Color(0.12, 0.12, 0.14))
	for x: float in [-2.8, 2.8]:
		_box(drone, Vector3(0.9, 0.5, 0.9), Vector3(x, 0.4, 0), color, color * 1.5)
		_box(drone, Vector3(0.9, 0.5, 0.9), Vector3(0, 0.4, x), color, color * 1.5)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.4
	cone.bottom_radius = 9.0
	cone.height = at.y - 1
	cone.cap_top = false
	cone.cap_bottom = false
	var light := MeshInstance3D.new()
	light.mesh = cone
	light.material_override = _add(color * 0.035)
	light.position.y = -at.y / 3
	light.scale = Vector3.ONE / 1.5
	drone.add_child(light)


func _crane(at: Vector3) -> void:
	var crane := _group(at, 0.5)
	var paint := Color(0.75, 0.45, 0.05)
	_box(crane, Vector3(1.6, 62, 1.6), Vector3(0, 31, 0), paint)
	_box(crane, Vector3(1.4, 1.4, 48), Vector3(0, 62, 12), paint, paint * 0.08)
	_box(crane, Vector3(3, 3, 4), Vector3(0, 60, -10), Color(0.3, 0.3, 0.3))
	_box(crane, Vector3(0.15, 26, 0.15), Vector3(0, 48, 30), Color(0.3, 0.3, 0.3))
	_box(crane, Vector3(4, 3, 6), Vector3(0, 34, 30), GOODS * 0.5, GOODS * 0.13)
	_glow(crane.to_global(Vector3(0, 64, 0)), Vector2(7, 7), Color(1, 0.1, 0.05) * 0.6)


func _group(at: Vector3, turn: float) -> Node3D:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = turn
	city.add_child(node)
	return node


func _box(to: Node3D, size: Vector3, at: Vector3, color: Color, light := Color.BLACK) -> void:
	var shown := MeshInstance3D.new()
	shown.mesh = BoxMesh.new()
	shown.mesh.size = size
	shown.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	if light != Color.BLACK:
		material.emission_enabled = true
		material.emission = light
	shown.material_override = material
	to.add_child(shown)


func _flat(to: Node3D, size: Vector2, at: Vector3, color: Color, through := false) -> void:
	var shown := MeshInstance3D.new()
	shown.mesh = PlaneMesh.new()
	shown.mesh.size = size
	shown.position = at
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform vec3 tint;
void fragment() {
	float side = 1.0 - abs(UV.x - 0.5) * 2.0;
	ALBEDO = tint * side * side;
}"
	if through:
		material.shader.code = material.shader.code.replace(
			"shadows_disabled;", "shadows_disabled, depth_test_disabled;"
		)
	material.set_shader_parameter("tint", Vector3(color.r, color.g, color.b))
	shown.material_override = material
	to.add_child(shown)


func _add(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = color
	return material


func _glow(at: Vector3, size: Vector2, color: Color) -> void:
	var material := Shaders.make(Shaders.GLOW)
	material.set_shader_parameter("tint", Vector3(color.r, color.g, color.b))
	_sprite(at, size, material)


func _sprite(at: Vector3, size: Vector2, material: ShaderMaterial) -> void:
	surfaces.adopt(material)
	var quad := QuadMesh.new()
	var shown := _mesh(quad, material, at)
	shown.scale = Vector3(size.x, size.y, 1)
	shown.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2)


func _mesh(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.material_override = material
	shown.position = at
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	city.add_child(shown)
	return shown


func _rain() -> void:
	var sheet := ColorRect.new()
	sheet.material = Shaders.make(Shaders.FINISH)
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	surfaces.adopt(sheet.material)
	var layer := CanvasLayer.new()
	layer.add_child(sheet)
	root.add_child(layer)
