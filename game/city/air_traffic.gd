class_name AirTraffic
extends Node3D
## Each corp's advertising blimp, drones that carry samples from its clinics to its other
## districts, and patrol drones from its security districts.

const Shaders := preload("gritty_shaders.gd")
const SAMPLES := Color(0.1, 1.0, 0.7)
const PATROL := Color(0.15, 0.4, 1.0)
const MOST_DRONES := 18
## How far a drone leans into its flight, in turns of a radian for each metre a second.
const TILT := 0.035

var materials: Array[ShaderMaterial] = [Shaders.make(Vehicles.SHADER)]
var blimps: Array[Blimp] = []
var flock := DroneFlock.new()

var _shown := MultiMesh.new()


func _init(surfaces: CitySurfaces) -> void:
	_shown.transform_format = MultiMesh.TRANSFORM_3D
	_shown.use_colors = true
	_shown.mesh = Vehicles.drone()
	_shown.instance_count = MOST_DRONES * 2
	_shown.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _shown
	node.material_override = materials[0]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = StreetTraffic.REACH.expand(Vector3(0, 120, 0))
	add_child(node)
	for i in 2:
		blimps.append(Blimp.new(surfaces, i))
		add_child(blimps[-1])


func _process(delta: float) -> void:
	flock.step(minf(delta, 0.1))
	_shown.visible_instance_count = mini(flock.drones.size(), _shown.instance_count)
	for i in _shown.visible_instance_count:
		var drone := flock.drones[i]
		var lean := drone.speed.rotated(Vector3.UP, -drone.facing) * TILT
		var turned := Basis(Vector3.UP, drone.facing) * Basis(Vector3.RIGHT, lean.z)
		turned *= Basis(Vector3.BACK, -lean.x)
		_shown.set_instance_transform(
			i, Transform3D(turned.scaled(Vector3.ONE * drone.size), drone.at)
		)
		_shown.set_instance_color(i, drone.color)


func show_state(state: GameState) -> void:
	for blimp in blimps:
		blimp.show_state(state)
	flock.assign(jobs_for(state))


## One job for each drone that should be in the air: its color and the districts it flies between.
static func jobs_for(state: GameState) -> Dictionary:
	var jobs := {}
	for district in state.districts:
		if district.owner == District.NOBODY or district.anger >= Rules.STRIKE:
			continue
		if district.industry == "clinic":
			for other in state.districts:
				if other.owner == district.owner and other != district:
					_add_jobs(jobs, district, other.index, SAMPLES, ceili(district.level / 2.0))
		elif district.industry == "security":
			# Patrols watch the district itself and those next door that it protects.
			for index: int in [district.index] + Rules.neighbors(district.index):
				if state.districts[index].owner == district.owner:
					_add_jobs(jobs, district, index, PATROL, ceili(district.level / 2.0))
	return jobs


func drones() -> int:
	return flock.count()


static func _add_jobs(jobs: Dictionary, by: District, to: int, color: Color, count: int) -> void:
	for i in count:
		if jobs.size() < MOST_DRONES:
			var from := to if color == PATROL else by.index
			jobs["%d %d %d" % [by.index, to, i]] = {"color": color, "from": from, "to": to}
