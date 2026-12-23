extends CanvasLayer

## HUD chuẩn Katana ZERO (kz_ref_04):
## 1 thanh khung kim loại mỏng sát mép trên cùng: Pin Chronos chia 10 vạch cyan, đồng hồ cát giữa,
## 2 ô viền neon hồng (Katana + Vật ném) góc phải, không dòng chữ hướng dẫn che đáy màn hình.

const BATTERY_SEGMENTS: int = 10

@onready var battery_cells: HBoxContainer = $Root/TopBar/BatteryFrame/BatteryCells
@onready var timer_label: Label = $Root/TopBar/TimerLabel
@onready var stage_label: Label = $Root/TopBar/StageLabel
@onready var target_label: Label = $Root/TopBar/TargetLabel
@onready var item_slot: Panel = $Root/TopBar/ItemSlot
@onready var item_icon: TextureRect = $Root/TopBar/ItemSlot/ItemIcon
@onready var objective_banner: Label = $Root/ObjectiveBanner
@onready var go_edge_indicator: Label = $Root/GoEdgeIndicator
@onready var crosshair: Sprite2D = $Crosshair

var _cells: Array[ColorRect] = []
var _stage_cleared: bool = false
var _go_blink_time: float = 0.0


func _ready() -> void:
	for i in range(BATTERY_SEGMENTS):
		var c := ColorRect.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.color = Color("#00f0ff")
		battery_cells.add_child(c)
		_cells.append(c)

	EventBus.chronos_changed.connect(_on_chronos_changed)
	EventBus.held_item_changed.connect(_on_held_item_changed)
	EventBus.stage_info_updated.connect(_on_stage_info_updated)
	_on_chronos_changed(GameManager.chronos, GameManager.CHRONOS_MAX, GameManager.is_chronos_active)
	_on_held_item_changed("", null)
	if not Engine.is_editor_hint():
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	if go_edge_indicator != null:
		go_edge_indicator.visible = false


func _exit_tree() -> void:
	if not Engine.is_editor_hint():
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _process(delta: float) -> void:
	var t: float = GameManager.stage_timer
	var mins: int = int(t / 60.0)
	var secs: float = fmod(t, 60.0)
	timer_label.text = "⏳ %02d:%05.2f" % [mins, secs]

	if crosshair != null:
		crosshair.position = get_viewport().get_mouse_position()
		crosshair.rotation += delta * (4.5 if GameManager.is_chronos_active else 1.2)
		crosshair.modulate = Color("#ffbe0b") if _is_bullet_near_player() else Color.WHITE

	if go_edge_indicator != null and _stage_cleared:
		_go_blink_time += delta * 7.0
		var show_arrow: bool = _is_exit_offscreen_right()
		go_edge_indicator.visible = show_arrow
		if show_arrow:
			go_edge_indicator.modulate.a = 0.55 + 0.45 * sin(_go_blink_time)
			go_edge_indicator.position.x = 574.0 + sin(_go_blink_time * 1.3) * 4.0


func _is_exit_offscreen_right() -> bool:
	var cam: Camera2D = get_viewport().get_camera_2d()
	var root: Node = get_tree().current_scene
	if cam == null or root == null or not root.has_node("ExitZone"):
		return false
	var ez: Node2D = root.get_node("ExitZone") as Node2D
	return ez.global_position.x > cam.position.x + 275.0


func _is_bullet_near_player() -> bool:
	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	if player == null:
		return false
	for b in get_tree().get_nodes_in_group(&"bullets"):
		if b is Node2D and not bool(b.get("is_deflected")):
			if (b as Node2D).global_position.distance_to(player.global_position + Vector2(0, -20)) < 70.0:
				return true
	return false


func _on_chronos_changed(current: float, max_val: float, active: bool) -> void:
	var ratio: float = clampf(current / maxf(1.0, max_val), 0.0, 1.0)
	var lit_count: int = int(ceilf(ratio * float(BATTERY_SEGMENTS)))
	for i in range(_cells.size()):
		if i < lit_count:
			_cells[i].color = Color("#7ef9ff") if active else Color("#00f0ff")
		else:
			_cells[i].color = Color(0.10, 0.14, 0.22, 0.6)


func _on_held_item_changed(_item_name: String, icon: Texture2D) -> void:
	item_icon.texture = icon
	item_slot.modulate = Color.WHITE if icon != null else Color(0.55, 0.48, 0.62, 0.55)


func show_objective_banner(text: String) -> void:
	if objective_banner == null:
		return
	objective_banner.text = text
	objective_banner.visible = true
	objective_banner.modulate.a = 0.0
	var tw: Tween = objective_banner.create_tween()
	tw.tween_property(objective_banner, "modulate:a", 1.0, 0.25)
	tw.tween_interval(1.9)
	tw.tween_property(objective_banner, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func() -> void: objective_banner.visible = false)


func _on_stage_info_updated(_stage_index: int, stage_title: String, remaining_enemies: int) -> void:
	stage_label.text = stage_title
	_stage_cleared = (remaining_enemies <= 0)
	if remaining_enemies > 0:
		target_label.text = "TARGETS: %d" % remaining_enemies
		target_label.add_theme_color_override("font_color", Color("#ff2a85"))
		if go_edge_indicator != null:
			go_edge_indicator.visible = false
	else:
		target_label.text = "CLEAR // GO ->"
		target_label.add_theme_color_override("font_color", Color("#00f0ff"))
