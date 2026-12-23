@tool
class_name StageBase
extends Node2D

## Nền chung cho 3 màn Neo-Noir lắp ráp mô-đun bằng TileMapLayer + Parallax2D + Modular Props.
## Hỗ trợ cả phòng 640x360 (Stage 01) và hành lang cuộn ngang 1280x360 (Stage 02 & Stage 03).

const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud.tscn")
const VHS_OVERLAY_SCENE: PackedScene = preload("res://scenes/ui/vhs_overlay.tscn")
const RUN_SUMMARY_SCENE: PackedScene = preload("res://scenes/ui/run_summary_ui.tscn")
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


func _ready() -> void:
	_build_modular_tilemap()
	if Engine.is_editor_hint():
		return

	GameManager.current_stage_index = stage_index
	add_child(HUD_SCENE.instantiate())
	add_child(VHS_OVERLAY_SCENE.instantiate())
	add_child(RUN_SUMMARY_SCENE.instantiate())
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.vhs_rewind_requested.connect(_on_vhs_rewind_requested)

	_remaining_enemies = enemies_container.get_child_count()
	EventBus.stage_info_updated.emit(stage_index, stage_title, _remaining_enemies)
	if _remaining_enemies == 0:
		_unlock_exit()

	_setup_rain()
	_setup_swaying_cables()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	_update_camera_lookahead(delta)
	_update_swaying_cables()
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
			# STAGE 01 (640px): Hành lang Tokyo trong nhà (trái) + Ban công mưa Neon (phải)
			_paint_rect(wall_deco_layer, 1, 12, 18, 5, Vector2i(4, 0))
			_paint_rect(wall_deco_layer, 1, 17, 18, 3, Vector2i(5, 0))
			_paint_rect(wall_deco_layer, 2, 13, 4, 3, Vector2i(0, 1))
			_paint_rect(solid_tile_layer, 1, 11, 18, 1, Vector2i(4, 1))
			_paint_rect(wall_deco_layer, 20, 19, 19, 1, Vector2i(1, 1))
			_paint_rect(solid_tile_layer, 20, 20, 5, 1, Vector2i(2, 1))
			_paint_rect(solid_tile_layer, 23, 15, 11, 1, Vector2i(3, 0))
		1:
			# STAGE 02 (1280px — 3 phòng nối tiếp bằng 2 cửa gỗ phá được): Ga tàu ngầm / Kho công nghiệp
			# Phòng 1 (x = 1..24): Sảnh vào ga ngầm
			_paint_rect(wall_deco_layer, 1, 10, 24, 10, Vector2i(5, 1))
			_paint_rect(solid_tile_layer, 1, 9, 24, 1, Vector2i(4, 1))
			# Vách ngăn Phòng 1 -> Phòng 2 (tường kín phía trên cửa gỗ tại x = 25, y = 1..16 -> chắn LOS!)
			_paint_rect(solid_tile_layer, 25, 1, 1, 16, Vector2i(2, 0))

			# Phòng 2 (x = 26..51): Hành lang đấu súng + sàn 1 chiều + trụ Wall-Jump
			_paint_rect(wall_deco_layer, 26, 12, 26, 8, Vector2i(5, 1))
			_paint_rect(solid_tile_layer, 30, 14, 14, 1, Vector2i(3, 0)) # Bệ thép 1 chiều giữa phòng
			_paint_rect(solid_tile_layer, 46, 7, 1, 8, Vector2i(2, 0))  # Trụ tường bật Wall-Jump
			_paint_rect(solid_tile_layer, 35, 20, 6, 1, Vector2i(2, 1)) # Sàn phản chiếu Magenta
			# Vách ngăn Phòng 2 -> Phòng 3 (tường kín phía trên cửa gỗ tại x = 52, y = 1..16)
			_paint_rect(solid_tile_layer, 52, 1, 1, 16, Vector2i(2, 0))

			# Phòng 3 (x = 53..78): Kho cuối có cầu thép vàng + Shield Guard + ExitZone
			_paint_rect(wall_deco_layer, 53, 11, 26, 9, Vector2i(5, 1))
			_paint_rect(solid_tile_layer, 58, 12, 15, 1, Vector2i(3, 1)) # Cầu thép vàng 1 chiều
			_paint_rect(solid_tile_layer, 64, 20, 8, 1, Vector2i(2, 1))
		2:
			# STAGE 03 (1280px — 3 khu vực trên Tầng thượng tháp trung tâm)
			# Khu 1 (x = 1..23): Trạm gác mái có cửa sổ tím & mái che
			_paint_rect(wall_deco_layer, 1, 11, 23, 6, Vector2i(4, 0))
			_paint_rect(wall_deco_layer, 1, 17, 23, 3, Vector2i(5, 0))
			_paint_rect(wall_deco_layer, 4, 13, 4, 3, Vector2i(0, 1))
			_paint_rect(solid_tile_layer, 1, 10, 23, 1, Vector2i(4, 1))
			# Vách ngăn Khu 1 -> Khu 2 (tại x = 24, y = 1..16)
			_paint_rect(solid_tile_layer, 24, 1, 1, 16, Vector2i(2, 0))

			# Khu 2 (x = 25..52): Cầu vượt bão mưa + bệ 2 tầng + trụ Wall-Jump
			_paint_rect(wall_deco_layer, 25, 19, 28, 1, Vector2i(1, 1)) # Lan can sân thượng
			_paint_rect(solid_tile_layer, 28, 15, 11, 1, Vector2i(3, 0))
			_paint_rect(solid_tile_layer, 41, 8, 1, 7, Vector2i(2, 0))  # Trụ Wall-Jump
			_paint_rect(solid_tile_layer, 42, 12, 10, 1, Vector2i(3, 0))
			_paint_rect(solid_tile_layer, 33, 20, 8, 1, Vector2i(2, 1))
			# Vách ngăn Khu 2 -> Khu 3 (tại x = 53, y = 1..16)
			_paint_rect(solid_tile_layer, 53, 1, 1, 16, Vector2i(2, 0))

			# Khu 3 (x = 54..78): Sân đáp trực thăng (Helipad) + giao tranh tổng lực
			_paint_rect(wall_deco_layer, 54, 19, 25, 1, Vector2i(1, 1))
			_paint_rect(solid_tile_layer, 59, 12, 15, 1, Vector2i(3, 1)) # Helipad vàng
			_paint_rect(solid_tile_layer, 60, 20, 12, 1, Vector2i(2, 1))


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
	var rain := CPUParticles2D.new()
	rain.position = Vector2(stage_width * 0.5 + 40.0, -10.0)
	rain.z_index = 30
	rain.amount = rain_amount
	rain.lifetime = 0.85
	rain.preprocess = 1.0
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(stage_width * 0.56, 4.0)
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
