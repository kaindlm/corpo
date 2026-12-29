class_name Smoke
extends Node3D
## Steam over the cooling towers of power plants, and the brown smoke of working factories, which
## drifts over the districts next door that it angers.

const Shaders := preload("gritty_shaders.gd")
const SMOG := Vector3(0.17, 0.11, 0.06)
const STEAM := Vector3(0.34, 0.33, 0.3)
## Puffs on the way from a factory to each district next door.
const DRIFT := 3
const HEIGHT := 46.0
## Most that can show at once.
const MOST := 48
## Where the smoke starts, in metres from the middle of the building at a scale of 1.
const TOWERS: Array[Vector3] = [Vector3(-4.7, 18.0, -4.6), Vector3(4.9, 14.5, -5.2)]
const CHIMNEYS: Array[Vector3] = [Vector3(-4.4, 21.0, -8.0), Vector3(2.2, 17.0, -8.0)]

var materials: Array[ShaderMaterial] = []

var _puffs: Array[MeshInstance3D] = []
var _used := 0


func _init() -> void:
	for i in MOST:
		var material := Shaders.make(Shaders.STEAM)
		material.set_shader_parameter("seed", fmod(i * 0.31, 1.0))
		materials.append(material)
		_puffs.append(BlockView.make_sprite(Vector3.ZERO, Vector2.ONE, material))
		_puffs[-1].hide()
		add_child(_puffs[-1])


func show_state(state: GameState) -> void:
	_used = 0
	for district in state.districts:
		if district.is_vacant() or district.anger >= Rules.STRIKE:
			continue
		if district.industry == "power":
			for tower in TOWERS:
				_rise(district, tower, STEAM, 0.55)
		elif district.industry == "factory":
			for chimney in CHIMNEYS:
				_rise(district, chimney, SMOG, 0.95)
			for next in Rules.neighbors(district.index):
				if not state.districts[next].is_vacant():
					_drift(district.index, next)
	for i in MOST:
		_puffs[i].visible = i < _used


func puffs() -> int:
	return _used


func _rise(district: District, from: Vector3, tint: Vector3, strength: float) -> void:
	var scaled := from * MainBuilding.SIZES[district.level]
	var at := MainBuilding.middle_in(district.index) + scaled
	var size := Vector2(22, 34) * MainBuilding.SIZES[district.level]
	_show(at + Vector3.UP * size.y * 0.5, size, tint, strength)


func _drift(from: int, to: int) -> void:
	var start := MainBuilding.middle_in(from)
	for i in DRIFT:
		var share := (i + 0.7) / DRIFT
		var at := start.lerp(CityLayout.middle(to), share) + Vector3.UP * HEIGHT
		_show(at, Vector2(70, 44) * lerpf(0.7, 1.3, share), SMOG, 0.75 - 0.3 * share)


func _show(at: Vector3, size: Vector2, tint: Vector3, strength: float) -> void:
	if _used == MOST:
		return
	_puffs[_used].position = at
	_puffs[_used].scale = Vector3(size.x, size.y, 1)
	materials[_used].set_shader_parameter("tint", tint)
	materials[_used].set_shader_parameter("strength", strength)
	_used += 1
