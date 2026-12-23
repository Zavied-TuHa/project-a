@tool
class_name StageBase
extends Node2D

## Nền chung cho 3 màn Neo-Noir lắp ráp mô-đun bằng TileMapLayer + Parallax2D + Modular Props.
## Không dùng ảnh nền phẳng tĩnh; toàn bộ va chạm & đổ bóng đi qua neon_noir_tileset.tres.

const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud.tscn")
const VHS_OVERLAY_SCENE: PackedScene = preload("res://scenes/ui/vhs_overlay.tscn")
const RUN_SUMMARY_SCENE: PackedScene = preload("res://scenes/ui/run_summary_ui.tscn")
const REWIND_MAX_SNAPSHOTS: int = 30
const REWIND_SAMPLE_INTERVAL: float = 0.06

@export var stage_index: int = 0
@export var stage_title: String = "01 // TOKYO RAIN BALCONY"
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


func _build_modular_tilemap() -> void:
	if solid_tile_layer == null or wall_deco_layer == null:
		return
	# Chỉ tự dựng mặc định khi TileMapLayer đang trống để không ghi đè chỉnh sửa thủ công trong Editor
	if not solid_tile_layer.get_used_cells().is_empty():
		return
	# Viền kín phòng đấu (40x23 tiles @ 16x16 = 640x368)
	_paint_rect(solid_tile_layer, 0, 20, 40, 1, Vector2i(0, 0)) # Sàn ướt Cyan
	_paint_rect(solid_tile_layer, 0, 21, 40, 2, Vector2i(1, 0)) # Nền bê tông sâu
	_paint_rect(solid_tile_layer, 0, 0, 1, 20, Vector2i(2, 0))  # Tường trái
	_paint_rect(solid_tile_layer, 39, 0, 1, 20, Vector2i(2, 0)) # Tường phải
	_paint_rect(solid_tile_layer, 0, 0, 40, 1, Vector2i(4, 1))  # Dầm trần

	match stage_index:
		0:
			# STAGE 01: Hành lang Tokyo trong nhà (trái) + Ban công mưa Neon (phải)
			_paint_rect(wall_deco_layer, 1, 12, 18, 5, Vector2i(4, 0))  # Tường vữa lạnh trên
			_paint_rect(wall_deco_layer, 1, 17, 18, 3, Vector2i(5, 0))  # Tường ốp xanh thẫm dưới
			_paint_rect(wall_deco_layer, 2, 13, 4, 3, Vector2i(0, 1))   # Cửa sổ rèm tím
			_paint_rect(solid_tile_layer, 1, 11, 18, 1, Vector2i(4, 1)) # Mái hành lang (chắn sáng!)
			_paint_rect(wall_deco_layer, 20, 19, 19, 1, Vector2i(1, 1)) # Lan can sắt ban công
			_paint_rect(solid_tile_layer, 20, 20, 5, 1, Vector2i(2, 1)) # Phản chiếu sàn Magenta dưới biển hiệu
			_paint_rect(solid_tile_layer, 23, 15, 11, 1, Vector2i(3, 0)) # Sàn thép 1 chiều dẫn lên mái
		1:
			# STAGE 02: Ga tàu ngầm / Kho công nghiệp nhiều tầng + Tường Wall-Jump
			_paint_rect(wall_deco_layer, 1, 10, 38, 10, Vector2i(5, 1)) # Tường sắt công nghiệp
			_paint_rect(solid_tile_layer, 1, 15, 10, 1, Vector2i(3, 0)) # Sàn 1 chiều trái
			_paint_rect(solid_tile_layer, 29, 15, 10, 1, Vector2i(3, 0)) # Sàn 1 chiều phải
			_paint_rect(solid_tile_layer, 13, 7, 1, 8, Vector2i(2, 0))  # Trụ tường bật Wall-Jump
			_paint_rect(solid_tile_layer, 14, 10, 13, 1, Vector2i(3, 1)) # Cầu thép vàng tầng trên
			_paint_rect(solid_tile_layer, 18, 20, 6, 1, Vector2i(2, 1))
		2:
			# STAGE 03: Tầng thượng tháp trung tâm (mưa lớn + Helipad cao)
			_paint_rect(wall_deco_layer, 1, 19, 38, 1, Vector2i(1, 1))  # Lan can sân thượng
			_paint_rect(solid_tile_layer, 4, 15, 10, 1, Vector2i(3, 0)) # Bệ thép trái
			_paint_rect(solid_tile_layer, 26, 15, 10, 1, Vector2i(3, 0)) # Bệ thép phải
			_paint_rect(solid_tile_layer, 14, 11, 12, 1, Vector2i(3, 1)) # Sân đáp trực thăng (vàng)
			_paint_rect(solid_tile_layer, 27, 8, 1, 7, Vector2i(2, 0))  # Trụ Wall-Jump phải
			_paint_rect(solid_tile_layer, 14, 20, 12, 1, Vector2i(2, 1))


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
	var mouse_rel: Vector2 = get_global_mouse_position() - Vector2(320.0, 180.0)
	var look_offset := Vector2(
		clampf(mouse_rel.x * 0.045, -14.0, 14.0),
		clampf(mouse_rel.y * 0.04, -8.0, 8.0)
	)
	camera.position = camera.position.lerp(Vector2(320.0, 180.0) + look_offset, clampf(delta * 8.0, 0.0, 1.0))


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
