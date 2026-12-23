@tool
class_name StageBase
extends Node2D

## Nền chung cho 3 màn Neo-Noir lắp ráp mô-đun bằng TileMapLayer + Parallax2D + Modular Props.
## Hỗ trợ cả phòng 640x360 (Stage 01) và hành lang cuộn ngang 1280x360 (Stage 02 & Stage 03).

const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud.tscn")
const VHS_OVERLAY_SCENE: PackedScene = preload("res://scenes/ui/vhs_overlay.tscn")
const PAUSE_MENU_SCENE: PackedScene = preload("res://scenes/ui/pause_menu.tscn")
const DIALOGUE_BOX_SCENE: PackedScene = preload("res://scenes/ui/dialogue_box.tscn")
const RUN_SUMMARY_SCENE: PackedScene = preload("res://scenes/ui/run_summary_ui.tscn")
const SPINNER_TEX: Texture2D = preload("res://assets/sprites/props/police_spinner.png")
const REWIND_MAX_SNAPSHOTS: int = 30
const REWIND_SAMPLE_INTERVAL: float = 0.06

@export var stage_index: int = 0
@export var stage_title: String = "01 // TOKYO RAIN BALCONY"
@export var stage_width: float = 640.0
@export var rain_amount: int = 95
@export var floor_y: float = 320.0

@onready var wall_deco_layer: TileMapLayer = $WallDecoTileLayer
@onready var solid_tile_layer: TileMapLayer = $SolidTileLayer
@onready var enemies_container: Node2D = $Enemies
@onready var exit_zone: Area2D = $ExitZone
@onready var player: Player = $Player
@onready var camera: Camera2D = $Camera2D

var _remaining_enemies: int = 0
var _time: float = 0.0
var _cables: Array[Line2D] = []
var _rewind_history: Array[Dictionary] = []
var _rewind_sample_timer: float = 0.0
var _playing_rewind: bool = false
var _rewind_step_timer: float = 0.0
var _rewind_step_interval: float = 0.015
var _spinner: Sprite2D = null


func _ready() -> void:
	_build_modular_tilemap()
	if Engine.is_editor_hint():
		return

	GameManager.current_stage_index = stage_index
	var hud_node: Node = HUD_SCENE.instantiate()
	add_child(hud_node)
	add_child(VHS_OVERLAY_SCENE.instantiate())
	add_child(PAUSE_MENU_SCENE.instantiate())
	var dlg_node: Node = DIALOGUE_BOX_SCENE.instantiate()
	add_child(dlg_node)
	add_child(RUN_SUMMARY_SCENE.instantiate())
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.vhs_rewind_requested.connect(_on_vhs_rewind_requested)

	_remaining_enemies = enemies_container.get_child_count()
	EventBus.stage_info_updated.emit(stage_index, stage_title, _remaining_enemies)
	if _remaining_enemies == 0:
		_unlock_exit()

	var obj_text: String = GameManager.get_stage_objective(stage_index)
	var briefing: Array = GameManager.consume_stage_briefing(stage_index)
	if not briefing.is_empty() and dlg_node.has_method("start_dialogue"):
		dlg_node.dialogue_finished.connect(func() -> void:
			if hud_node.has_method("show_objective_banner"):
				hud_node.call("show_objective_banner", obj_text)
		)
		dlg_node.call("start_dialogue", briefing)
	elif hud_node.has_method("show_objective_banner"):
		hud_node.call("show_objective_banner", obj_text)

	_setup_rain()
	_setup_dust_motes()
	_setup_police_spinner()
	_setup_swaying_cables()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	_update_camera_lookahead(delta)
	_update_swaying_cables()
	_update_police_spinner(delta)
	_update_rewind_buffer(delta)


func _build_modular_tilemap() -> void:
	if solid_tile_layer == null or wall_deco_layer == null:
		return
	# Chỉ tự dựng mặc định khi TileMapLayer đang trống để không ghi đè chỉnh sửa thủ công trong Editor
	if not solid_tile_layer.get_used_cells().is_empty():
		return

	var tiles_w: int = int(roundf(stage_width / 16.0))
	# Viền kín phòng đấu (40 tiles cho 640px, 80 tiles cho 1280px)
	_paint_rect(solid_tile_layer, 0, 20, tiles_w, 1, Vector2i(0, 0))           # Sàn ướt Cyan
	_paint_rect(solid_tile_layer, 0, 21, tiles_w, 2, Vector2i(1, 0))           # Nền bê tông sâu
	_paint_rect(solid_tile_layer, 0, 0, 1, 20, Vector2i(2, 0))                 # Tường trái
	_paint_rect(solid_tile_layer, tiles_w - 1, 0, 1, 20, Vector2i(2, 0))       # Tường phải
	_paint_rect(solid_tile_layer, 0, 0, tiles_w, 1, Vector2i(4, 1))            # Dầm trần

	match stage_index:
		0:
			# STAGE 01 (1280px — 3 phòng nối tiếp): 01 // RAIN ALLEY
			_paint_rect(wall_deco_layer, 1, 11, 24, 6, Vector2i(4, 0))
			_paint_rect(wall_deco_layer, 1, 17, 24, 3, Vector2i(5, 0))
			_paint_rect(wall_deco_layer, 4, 13, 4, 3, Vector2i(0, 1))
			_paint_rect(solid_tile_layer, 1, 10, 24, 1, Vector2i(4, 1))
			_paint_door_wall(26)
			_paint_rect(wall_deco_layer, 27, 19, 25, 1, Vector2i(1, 1))
			_paint_supported_platform(33, 16, 11, Vector2i(3, 0), false)
			_paint_rect(solid_tile_layer, 35, 20, 6, 1, Vector2i(2, 1))
			_paint_door_wall(53)
			_paint_rect(wall_deco_layer, 54, 19, 25, 1, Vector2i(1, 1))
			_paint_supported_platform(60, 16, 12, Vector2i(3, 0), false)
			_paint_rect(solid_tile_layer, 63, 20, 8, 1, Vector2i(2, 1))
		1:
			# STAGE 02 (1600px — 4 phòng): 02 // SUBWAY DEPOT
			_paint_rect(wall_deco_layer, 1, 10, 24, 10, Vector2i(5, 1))
			_paint_rect(solid_tile_layer, 1, 9, 24, 1, Vector2i(4, 1))
			_paint_door_wall(25)
			_paint_rect(wall_deco_layer, 26, 12, 26, 8, Vector2i(5, 1))
			_paint_supported_platform(33, 16, 12, Vector2i(3, 0), true)
			_paint_rect(solid_tile_layer, 35, 20, 6, 1, Vector2i(2, 1))
			_paint_door_wall(52)
			_paint_rect(wall_deco_layer, 53, 11, 24, 9, Vector2i(5, 1))
			_paint_supported_platform(59, 16, 7, Vector2i(3, 0), true)
			_paint_supported_platform(66, 12, 9, Vector2i(3, 1), true)
			_paint_door_wall(77)
			_paint_rect(wall_deco_layer, 78, 12, 21, 8, Vector2i(5, 1))
			_paint_supported_platform(82, 16, 11, Vector2i(3, 1), true)
			_paint_rect(solid_tile_layer, 85, 20, 8, 1, Vector2i(2, 1))
		2:
			# STAGE 03 (1600px — 4 phòng): 03 // NEON HOTEL
			_paint_rect(wall_deco_layer, 1, 11, 24, 6, Vector2i(4, 0))
			_paint_rect(wall_deco_layer, 1, 17, 24, 3, Vector2i(5, 0))
			_paint_rect(wall_deco_layer, 5, 13, 4, 3, Vector2i(0, 1))
			_paint_rect(solid_tile_layer, 1, 10, 24, 1, Vector2i(4, 1))
			_paint_door_wall(25)
			_paint_rect(wall_deco_layer, 26, 12, 26, 8, Vector2i(4, 0))
			_paint_supported_platform(33, 16, 13, Vector2i(3, 0), false)
			_paint_rect(solid_tile_layer, 36, 20, 8, 1, Vector2i(2, 1))
			_paint_door_wall(52)
			_paint_rect(wall_deco_layer, 53, 11, 24, 9, Vector2i(4, 0))
			_paint_supported_platform(58, 16, 12, Vector2i(3, 0), false)
			_paint_door_wall(77)
			_paint_rect(wall_deco_layer, 78, 19, 21, 1, Vector2i(1, 1))
			_paint_supported_platform(83, 16, 11, Vector2i(3, 1), false)
			_paint_rect(solid_tile_layer, 84, 20, 8, 1, Vector2i(2, 1))
		3:
			# STAGE 04 (1920px — 4 khu công nghiệp + LaserTrap gắn trần + LaserSwitch + Barrel): 04 // FACTORY SKYLINE
			_paint_rect(wall_deco_layer, 1, 11, 26, 9, Vector2i(5, 1))
			_paint_rect(solid_tile_layer, 1, 10, 26, 1, Vector2i(4, 1))
			_paint_door_wall(27)
			_paint_rect(wall_deco_layer, 28, 8, 29, 12, Vector2i(5, 1))
			_paint_rect(solid_tile_layer, 28, 10, 14, 1, Vector2i(4, 1)) # Trần gắn Laser2 (x=28..41, nhường headroom cho tầng 2!)
			_paint_rect(solid_tile_layer, 42, 7, 15, 1, Vector2i(4, 1))  # Trần cao phía trên Tier 2!
			_paint_supported_platform(36, 16, 10, Vector2i(3, 0), true)
			_paint_supported_platform(46, 12, 9, Vector2i(3, 1), true)
			_paint_rect(solid_tile_layer, 38, 20, 8, 1, Vector2i(2, 1))
			_paint_door_wall(57)
			_paint_rect(wall_deco_layer, 58, 11, 31, 9, Vector2i(5, 1))
			_paint_rect(solid_tile_layer, 58, 10, 31, 1, Vector2i(4, 1))
			_paint_supported_platform(64, 16, 18, Vector2i(3, 0), true)
			_paint_door_wall(89)
			_paint_rect(wall_deco_layer, 90, 19, 29, 1, Vector2i(1, 1))
			_paint_rect(solid_tile_layer, 90, 10, 15, 1, Vector2i(4, 1))
			_paint_supported_platform(96, 16, 14, Vector2i(3, 1), true)
			_paint_rect(solid_tile_layer, 102, 20, 10, 1, Vector2i(2, 1))
		4:
			# STAGE 05 (1920px — Tầng thượng tháp trung tâm + Mini-Boss Elite): 05 // TOWER PENTHOUSE
			_paint_rect(wall_deco_layer, 1, 11, 26, 6, Vector2i(4, 0))
			_paint_rect(wall_deco_layer, 1, 17, 26, 3, Vector2i(5, 0))
			_paint_rect(solid_tile_layer, 1, 10, 26, 1, Vector2i(4, 1))
			_paint_door_wall(27)
			_paint_rect(wall_deco_layer, 28, 11, 29, 9, Vector2i(4, 0))
			_paint_rect(solid_tile_layer, 28, 10, 29, 1, Vector2i(4, 1))
			_paint_supported_platform(34, 16, 16, Vector2i(3, 0), false)
			_paint_door_wall(57)
			_paint_rect(wall_deco_layer, 58, 8, 31, 12, Vector2i(4, 0))
			_paint_rect(solid_tile_layer, 58, 7, 31, 1, Vector2i(4, 1)) # Trần cao nhường headroom cho Tier 2!
			_paint_supported_platform(64, 16, 12, Vector2i(3, 0), false)
			_paint_supported_platform(76, 12, 10, Vector2i(3, 1), false)
			_paint_door_wall(89)
			# Sân đáp trực thăng Penthouse (Helipad Duel Arena)
			_paint_rect(wall_deco_layer, 90, 19, 29, 1, Vector2i(1, 1))
			_paint_supported_platform(95, 16, 12, Vector2i(3, 1), true)
			_paint_rect(solid_tile_layer, 96, 20, 16, 1, Vector2i(2, 1))


func _paint_door_wall(wall_x: int) -> void:
	# Tường chắn LOS phía trên cửa gỗ: y = 1..15 (đáy ở 256px -> khe cửa cao 64px = 1.68x Player height!)
	_paint_rect(solid_tile_layer, wall_x, 1, 1, 15, Vector2i(2, 0))
	wall_deco_layer.set_cell(Vector2i(wall_x, 15), 0, Vector2i(4, 2))


func _paint_supported_platform(x0: int, y: int, width: int, atlas_coords: Vector2i, use_truss: bool) -> void:
	# Bệ 1 chiều luôn có trụ đỡ thép / cột chống nối xuống sàn (không bao giờ lơ lửng!)
	_paint_rect(solid_tile_layer, x0, y, width, 1, atlas_coords)
	var left_col: int = x0 + 1
	var right_col: int = x0 + width - 2
	for col_x in [left_col, right_col]:
		wall_deco_layer.set_cell(Vector2i(col_x, y + 1), 0, Vector2i(0, 2))
		for cy in range(y + 2, 20):
			wall_deco_layer.set_cell(Vector2i(col_x, cy), 0, Vector2i(2, 2) if use_truss else Vector2i(1, 2))


func _paint_rect(layer: TileMapLayer, x0: int, y0: int, w: int, h: int, atlas_coords: Vector2i) -> void:
	if layer == null:
		return
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			layer.set_cell(Vector2i(x, y), 0, atlas_coords)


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
	var base_x: float = 320.0
	if stage_width > 640.0 and is_instance_valid(player):
		base_x = clampf(player.global_position.x, 320.0, stage_width - 320.0)

	var mouse_rel: Vector2 = get_global_mouse_position() - camera.position
	var look_x_cap: float = 36.0 if stage_width > 640.0 else 14.0
	var look_offset := Vector2(
		clampf(mouse_rel.x * 0.12, -look_x_cap, look_x_cap),
		clampf(mouse_rel.y * 0.04, -8.0, 8.0)
	)
	var target_pos := Vector2(
		clampf(base_x + look_offset.x, 320.0, maxf(320.0, stage_width - 320.0)),
		180.0 + look_offset.y
	)
	camera.position = camera.position.lerp(target_pos, clampf(delta * 8.5, 0.0, 1.0))


func _setup_rain() -> void:
	# Mưa 2 lớp (xa mờ chậm + gần sắc nhanh) tạo chiều sâu Neo-Noir
	var far_rain := CPUParticles2D.new()
	far_rain.position = Vector2(stage_width * 0.5 + 30.0, -10.0)
	far_rain.z_index = -12
	far_rain.amount = maxi(35, int(rain_amount * 0.55))
	far_rain.lifetime = 1.25
	far_rain.preprocess = 1.0
	far_rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	far_rain.emission_rect_extents = Vector2(stage_width * 0.56, 4.0)
	far_rain.direction = Vector2(-0.26, 1.0)
	far_rain.spread = 2.0
	far_rain.gravity = Vector2.ZERO
	far_rain.initial_velocity_min = 240.0
	far_rain.initial_velocity_max = 290.0
	far_rain.scale_amount_min = 0.8
	far_rain.scale_amount_max = 1.1
	far_rain.color = Color(0.42, 0.72, 0.95, 0.18)
	add_child(far_rain)

	var near_rain := CPUParticles2D.new()
	near_rain.position = Vector2(stage_width * 0.5 + 40.0, -10.0)
	near_rain.z_index = 30
	near_rain.amount = rain_amount
	near_rain.lifetime = 0.82
	near_rain.preprocess = 1.0
	near_rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	near_rain.emission_rect_extents = Vector2(stage_width * 0.56, 4.0)
	near_rain.direction = Vector2(-0.34, 1.0)
	near_rain.spread = 3.0
	near_rain.gravity = Vector2.ZERO
	near_rain.initial_velocity_min = 400.0
	near_rain.initial_velocity_max = 480.0
	near_rain.scale_amount_min = 1.0
	near_rain.scale_amount_max = 1.6
	near_rain.color = Color(0.62, 0.94, 1.0, 0.40)
	add_child(near_rain)


func _setup_dust_motes() -> void:
	var dust := CPUParticles2D.new()
	dust.position = Vector2(stage_width * 0.5, 220.0)
	dust.z_index = 14
	dust.amount = 22
	dust.lifetime = 4.0
	dust.preprocess = 2.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(stage_width * 0.48, 90.0)
	dust.direction = Vector2(1.0, -0.25)
	dust.spread = 35.0
	dust.gravity = Vector2.ZERO
	dust.initial_velocity_min = 4.0
	dust.initial_velocity_max = 12.0
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 1.5
	dust.color = Color(0.75, 0.95, 1.0, 0.25)
	add_child(dust)


func _setup_police_spinner() -> void:
	# Xe bay cảnh sát Cyberpunk lướt chậm trên nền trời xa
	_spinner = Sprite2D.new()
	_spinner.texture = SPINNER_TEX
	_spinner.z_index = -18
	_spinner.scale = Vector2(0.55, 0.55)
	_spinner.modulate = Color(0.75, 0.85, 1.0, 0.65)
	_spinner.position = Vector2(-40.0, 86.0)
	add_child(_spinner)


func _update_police_spinner(delta: float) -> void:
	if _spinner == null:
		return
	_spinner.position.x += 46.0 * delta
	_spinner.position.y = 86.0 + sin(_time * 1.8) * 5.0
	if _spinner.position.x > stage_width + 60.0:
		_spinner.position.x = -60.0


func _setup_swaying_cables() -> void:
	var count: int = maxi(3, int(stage_width / 210.0))
	var step_w: float = (stage_width - 40.0) / float(count)
	for i in range(count):
		var x0: float = 20.0 + float(i) * step_w
		var x1: float = x0 + step_w - 14.0
		var line := Line2D.new()
		line.width = 1.2
		line.default_color = Color(0.08, 0.07, 0.14, 0.92)
		line.z_index = 5
		line.set_meta("p0", Vector2(x0, 18.0))
		line.set_meta("p1", Vector2(x1, 18.0))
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


func _update_rewind_buffer(delta: float) -> void:
	if not is_instance_valid(player):
		return
	if _playing_rewind:
		_rewind_step_timer += delta
		while _rewind_step_timer >= _rewind_step_interval and not _rewind_history.is_empty():
			_rewind_step_timer -= _rewind_step_interval
			var snap: Dictionary = _rewind_history.pop_back()
			player.global_position = snap["pos"]
			player.flip_root.scale.x = float(snap["facing"])
			player.sprite.visible = true
			player.sprite.modulate = Color(0.55, 0.95, 1.0, 0.9)
		return

	if not player.is_dead:
		_rewind_sample_timer += delta
		if _rewind_sample_timer >= REWIND_SAMPLE_INTERVAL:
			_rewind_sample_timer = 0.0
			_rewind_history.append({
				"pos": player.global_position,
				"facing": player.facing_dir,
			})
			if _rewind_history.size() > REWIND_MAX_SNAPSHOTS:
				_rewind_history.pop_front()


func _on_vhs_rewind_requested(duration: float) -> void:
	if _rewind_history.is_empty():
		return
	_playing_rewind = true
	_rewind_step_timer = 0.0
	_rewind_step_interval = maxf(0.008, (duration * 0.9) / float(maxi(1, _rewind_history.size())))
