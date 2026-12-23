class_name StageBase
extends Node2D

## Nền chung cho 3 màn Neo-Noir (stage_01..03):
## Quản lý mục tiêu, mở ExitZone, Camera Look-Ahead theo chuột, mưa chéo, đèn neon nhấp nháy & dây điện đung đưa.

const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud.tscn")
const VHS_OVERLAY_SCENE: PackedScene = preload("res://scenes/ui/vhs_overlay.tscn")

@export var stage_index: int = 0
@export var stage_title: String = "01 // NEON RAIN CORRIDOR"
@export var rain_amount: int = 85
@export var floor_y: float = 320.0

@onready var enemies_container: Node2D = $Enemies
@onready var exit_zone: Area2D = $ExitZone
@onready var player: Player = $Player
@onready var camera: Camera2D = $Camera2D
@onready var bg_mid: Sprite2D = get_node_or_null("Background/BgMid") as Sprite2D
@onready var lighting_node: Node2D = get_node_or_null("Lighting") as Node2D

var _remaining_enemies: int = 0
var _time: float = 0.0
var _cables: Array[Line2D] = []
var _light_base_energies: Dictionary = {}


func _ready() -> void:
	GameManager.current_stage_index = stage_index
	add_child(HUD_SCENE.instantiate())
	add_child(VHS_OVERLAY_SCENE.instantiate())
	EventBus.enemy_killed.connect(_on_enemy_killed)

	_remaining_enemies = enemies_container.get_child_count()
	EventBus.stage_info_updated.emit(stage_index, stage_title, _remaining_enemies)
	if _remaining_enemies == 0:
		_unlock_exit()

	_setup_rain()
	_setup_swaying_cables()
	_cache_lights()


func _process(delta: float) -> void:
	_time += delta
	_update_camera_lookahead(delta)
	_update_parallax()
	_update_flickering_lights()
	_update_swaying_cables()


func _on_enemy_killed(_enemy: Node2D, _pos: Vector2) -> void:
	_remaining_enemies = maxi(0, _remaining_enemies - 1)
	EventBus.stage_info_updated.emit(stage_index, stage_title, _remaining_enemies)
	if _remaining_enemies == 0:
		EventBus.stage_cleared.emit(stage_index)
		_unlock_exit()


func _unlock_exit() -> void:
	if exit_zone != null and exit_zone.has_method("unlock"):
		exit_zone.call("unlock")


func _update_camera_lookahead(delta: float) -> void:
	if camera == null:
		return
	var mouse_rel: Vector2 = get_global_mouse_position() - Vector2(320.0, 180.0)
	var look_offset := Vector2(
		clampf(mouse_rel.x * 0.045, -14.0, 14.0),
		clampf(mouse_rel.y * 0.04, -8.0, 8.0)
	)
	camera.position = camera.position.lerp(Vector2(320.0, 180.0) + look_offset, clampf(delta * 8.0, 0.0, 1.0))


func _update_parallax() -> void:
	if bg_mid != null and is_instance_valid(player):
		bg_mid.position.x = 320.0 + (player.global_position.x - 320.0) * -0.045


func _setup_rain() -> void:
	var rain := CPUParticles2D.new()
	rain.position = Vector2(360.0, -10.0)
	rain.z_index = 30
	rain.amount = rain_amount
	rain.lifetime = 0.85
	rain.preprocess = 1.0
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(380.0, 4.0)
	rain.direction = Vector2(-0.32, 1.0)
	rain.spread = 3.0
	rain.gravity = Vector2.ZERO
	rain.initial_velocity_min = 380.0
	rain.initial_velocity_max = 460.0
	rain.scale_amount_min = 1.0
	rain.scale_amount_max = 1.6
	rain.color = Color(0.55, 0.90, 1.0, 0.34)
	add_child(rain)


func _setup_swaying_cables() -> void:
	var spans: Array = [
		[Vector2(20, 18), Vector2(210, 18)],
		[Vector2(230, 18), Vector2(440, 18)],
		[Vector2(455, 18), Vector2(624, 18)],
	]
	for span in spans:
		var line := Line2D.new()
		line.width = 1.2
		line.default_color = Color(0.08, 0.07, 0.14, 0.92)
		line.z_index = 5
		line.set_meta("p0", span[0])
		line.set_meta("p1", span[1])
		line.set_meta("phase", randf() * TAU)
		add_child(line)
		_cables.append(line)


func _update_swaying_cables() -> void:
	for cable in _cables:
		var p0: Vector2 = cable.get_meta("p0")
		var p1: Vector2 = cable.get_meta("p1")
		var phase: float = float(cable.get_meta("phase"))
		var sag: float = 20.0 + sin(_time * 1.9 + phase) * 4.0
		var sway_x: float = cos(_time * 1.3 + phase) * 5.0
		var mid: Vector2 = (p0 + p1) * 0.5 + Vector2(sway_x, sag)
		var pts := PackedVector2Array()
		for i in range(9):
			var t: float = float(i) / 8.0
			var q0: Vector2 = p0.lerp(mid, t)
			var q1: Vector2 = mid.lerp(p1, t)
			pts.append(q0.lerp(q1, t))
		cable.points = pts


func _cache_lights() -> void:
	if lighting_node == null:
		return
	for child in lighting_node.get_children():
		if child is PointLight2D:
			_light_base_energies[child.get_instance_id()] = (child as PointLight2D).energy


func _update_flickering_lights() -> void:
	if lighting_node == null:
		return
	var idx: int = 0
	for child in lighting_node.get_children():
		if child is PointLight2D:
			var pl: PointLight2D = child as PointLight2D
			var base_e: float = float(_light_base_energies.get(pl.get_instance_id(), 1.1))
			# Nhấp nháy đèn neon huỳnh quang nhẹ, không gây chói
			var wave: float = sin(_time * (5.5 + float(idx) * 2.1)) * 0.08
			var glitch: float = -0.22 if (int(_time * 17.0 + float(idx) * 11.0) % 37 == 0) else 0.0
			pl.energy = maxf(0.35, base_e + wave + glitch)
			idx += 1
