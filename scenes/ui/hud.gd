extends CanvasLayer

## HUD tối giản chuẩn Katana ZERO: Thanh Chronos, đồng hồ ải, số mục tiêu, vật đang cầm. Không có HP/MP/LV.

@onready var chronos_bar: ProgressBar = $Root/TopLeft/ChronosBar
@onready var timer_label: Label = $Root/TopCenter/TimerLabel
@onready var stage_label: Label = $Root/TopCenter/StageLabel
@onready var target_label: Label = $Root/TopRight/TargetLabel
@onready var item_slot: Panel = $Root/TopRight/ItemSlot
@onready var item_icon: TextureRect = $Root/TopRight/ItemSlot/ItemIcon
@onready var item_label: Label = $Root/TopRight/ItemLabel


func _ready() -> void:
	EventBus.chronos_changed.connect(_on_chronos_changed)
	EventBus.held_item_changed.connect(_on_held_item_changed)
	EventBus.stage_info_updated.connect(_on_stage_info_updated)
	_on_chronos_changed(GameManager.chronos, GameManager.CHRONOS_MAX, GameManager.is_chronos_active)
	_on_held_item_changed("", null)


func _process(_delta: float) -> void:
	var t: float = GameManager.stage_timer
	var mins: int = int(t / 60.0)
	var secs: float = fmod(t, 60.0)
	timer_label.text = "%02d:%05.2f" % [mins, secs]


func _on_chronos_changed(current: float, max_val: float, active: bool) -> void:
	chronos_bar.max_value = maxf(1.0, max_val)
	chronos_bar.value = current
	chronos_bar.modulate = Color(0.55, 1.0, 1.0, 1.0) if active else Color.WHITE


func _on_held_item_changed(item_name: String, icon: Texture2D) -> void:
	item_icon.texture = icon
	item_label.text = item_name.to_upper() if not item_name.is_empty() else "EMPTY"
	item_slot.modulate = Color.WHITE if icon != null else Color(0.6, 0.6, 0.7, 0.55)


func _on_stage_info_updated(_stage_index: int, stage_title: String, remaining_enemies: int) -> void:
	stage_label.text = stage_title
	if remaining_enemies > 0:
		target_label.text = "TARGETS: %d" % remaining_enemies
		target_label.add_theme_color_override("font_color", Color("#ff2a85"))
	else:
		target_label.text = "CLEAR // GO ->"
		target_label.add_theme_color_override("font_color", Color("#00f0ff"))
