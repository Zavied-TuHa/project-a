extends CanvasLayer

## Vòng quay nâng chỉ số khi lên cấp (Stat Upgrade Wheel):
## Tạm dừng game (PROCESS_MODE_ALWAYS), quay 4-5 vòng giảm tốc mượt bằng create_tween().

const UPGRADE_ENTRIES: Array[UpgradeEntry] = [
	preload("res://resources/upgrades/hp_small.tres"),
	preload("res://resources/upgrades/mp_small.tres"),
	preload("res://resources/upgrades/str_small.tres"),
	preload("res://resources/upgrades/dex_small.tres"),
	preload("res://resources/upgrades/hp_large.tres"),
	preload("res://resources/upgrades/mp_large.tres"),
	preload("res://resources/upgrades/str_large.tres"),
	preload("res://resources/upgrades/dex_large.tres"),
]

const STAT_ICONS: Dictionary = {
	&"HP": preload("res://assets/sprites/ui/icon_hp.png"),
	&"MP": preload("res://assets/sprites/ui/icon_mp.png"),
	&"STR": preload("res://assets/sprites/ui/icon_str.png"),
	&"DEX": preload("res://assets/sprites/ui/icon_dex.png"),
}

@onready var overlay: Control = $Overlay
@onready var title_label: Label = $Overlay/Panel/TitleLabel
@onready var wheel_pivot: Node2D = $Overlay/Panel/WheelHolder/WheelPivot
@onready var result_label: Label = $Overlay/Panel/ResultLabel
@onready var spin_button: Button = $Overlay/Panel/SpinButton
@onready var continue_button: Button = $Overlay/Panel/ContinueButton

var _is_open: bool = false
var _is_spinning: bool = false
var _pending_spins: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.visible = false
	spin_button.pressed.connect(_on_spin_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	EventBus.level_up_requested.connect(_on_level_up_requested)
	_build_wheel_slice_labels()


func _build_wheel_slice_labels() -> void:
	var count: int = UPGRADE_ENTRIES.size()
	var slice_deg: float = 360.0 / float(count)
	for i in range(count):
		var entry: UpgradeEntry = UPGRADE_ENTRIES[i]
		var center_deg: float = float(i) * slice_deg + (slice_deg * 0.5)
		var rad: float = deg_to_rad(center_deg - 90.0)
		var radius: float = 54.0

		var holder := Node2D.new()
		holder.position = Vector2(cos(rad), sin(rad)) * radius
		holder.rotation = deg_to_rad(center_deg)
		wheel_pivot.add_child(holder)

		if STAT_ICONS.has(entry.stat_type):
			var icon := Sprite2D.new()
			icon.texture = STAT_ICONS[entry.stat_type]
			icon.position = Vector2(0, -10)
			icon.scale = Vector2(0.75, 0.75)
			holder.add_child(icon)

		var lbl := Label.new()
		lbl.text = entry.label
		lbl.position = Vector2(-24, -2)
		lbl.size = Vector2(48, 14)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 7)
		lbl.add_theme_color_override("font_color", Color("#f4f4f4"))
		lbl.add_theme_color_override("font_outline_color", Color("#181425"))
		lbl.add_theme_constants_override("outline_size", 2)
		holder.add_child(lbl)


func _on_level_up_requested(new_level: int) -> void:
	if _is_open:
		_pending_spins += 1
		return
	_open_wheel(new_level)


func _open_wheel(display_level: int) -> void:
	_is_open = true
	_is_spinning = false
	overlay.visible = true
	GameManager.set_paused(true)

	title_label.text = "LEVEL UP! (LV %d)" % display_level
	result_label.text = "Press SPIN to roll a stat upgrade!"
	result_label.add_theme_color_override("font_color", Color("#f4f4f4"))
	spin_button.visible = true
	spin_button.disabled = false
	continue_button.visible = false
	spin_button.grab_focus()


func _on_spin_pressed() -> void:
	if _is_spinning:
		return
	_is_spinning = true
	spin_button.disabled = true
	result_label.text = "Spinning..."

	var chosen_idx: int = _pick_weighted_index()
	var slice_deg: float = 360.0 / float(UPGRADE_ENTRIES.size())
	var slice_center_deg: float = float(chosen_idx) * slice_deg + (slice_deg * 0.5)
	var target_mod: float = fposmod(360.0 - slice_center_deg + randf_range(-10.0, 10.0), 360.0)

	var current_rot: float = fposmod(wheel_pivot.rotation_degrees, 360.0)
	wheel_pivot.rotation_degrees = current_rot
	var delta_to_target: float = fposmod(target_mod - current_rot, 360.0)
	var total_target_deg: float = current_rot + (5.0 * 360.0) + delta_to_target

	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(wheel_pivot, "rotation_degrees", total_target_deg, 2.8)\
		.set_trans(Tween.TRANS_CUBIC)\
		.set_ease(Tween.EASE_OUT)
	tween.tween_callback(_on_spin_finished.bind(chosen_idx))


func _on_spin_finished(chosen_idx: int) -> void:
	_is_spinning = false
	var entry: UpgradeEntry = UPGRADE_ENTRIES[chosen_idx]
	var before_val: float = _read_stat_value(entry.stat_type)
	GameManager.apply_stat_upgrade(entry.stat_type, entry.value)
	var after_val: float = _read_stat_value(entry.stat_type)

	result_label.text = "%s: %.0f -> %.0f (%s)" % [
		String(entry.stat_type),
		before_val,
		after_val,
		entry.label,
	]
	result_label.add_theme_color_override("font_color", entry.color)
	spin_button.visible = false
	continue_button.visible = true
	continue_button.grab_focus()


func _on_continue_pressed() -> void:
	if _pending_spins > 0:
		_pending_spins -= 1
		_open_wheel(GameManager.level)
		return
	_is_open = false
	overlay.visible = false
	GameManager.set_paused(false)


func _pick_weighted_index() -> int:
	var total_weight: float = 0.0
	for entry in UPGRADE_ENTRIES:
		total_weight += maxf(0.01, entry.weight)

	var roll: float = randf() * total_weight
	var acc: float = 0.0
	for i in range(UPGRADE_ENTRIES.size()):
		acc += maxf(0.01, UPGRADE_ENTRIES[i].weight)
		if roll <= acc:
			return i
	return 0


func _read_stat_value(stat_type: StringName) -> float:
	var stats: PlayerStats = GameManager.player_stats
	if stats == null:
		return 0.0
	match stat_type:
		&"HP":
			return stats.max_hp
		&"MP":
			return stats.max_mp
		&"STR":
			return stats.str_stat
		&"DEX":
			return stats.dex_stat
	return 0.0
