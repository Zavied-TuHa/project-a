extends CanvasLayer

## HUD tối giản kiểu Soul Knight / Hollow Knight: HP, MP, LV/EXP, Stage & Quái còn lại.

@onready var hp_bar: ProgressBar = $Root/TopLeft/HpRow/HpBar
@onready var hp_value: Label = $Root/TopLeft/HpRow/HpValue
@onready var mp_bar: ProgressBar = $Root/TopLeft/MpRow/MpBar
@onready var mp_value: Label = $Root/TopLeft/MpRow/MpValue
@onready var exp_bar: ProgressBar = $Root/TopLeft/ExpRow/ExpBar
@onready var lv_label: Label = $Root/TopLeft/ExpRow/LvLabel
@onready var stats_label: Label = $Root/TopLeft/StatsLabel
@onready var stage_label: Label = $Root/TopRight/StageLabel
@onready var enemy_label: Label = $Root/TopRight/EnemyLabel


func _ready() -> void:
	EventBus.hp_changed.connect(_on_hp_changed)
	EventBus.mp_changed.connect(_on_mp_changed)
	EventBus.exp_changed.connect(_on_exp_changed)
	EventBus.stats_updated.connect(_on_stats_updated)
	_sync_initial_values()


func update_stage_info(stage_num: int, remaining_enemies: int) -> void:
	stage_label.text = "STAGE %d" % stage_num
	if remaining_enemies > 0:
		enemy_label.text = "ENEMIES: %d" % remaining_enemies
		enemy_label.add_theme_color_override("font_color", Color("#f4f4f4"))
	else:
		enemy_label.text = "PORTAL OPEN!"
		enemy_label.add_theme_color_override("font_color", Color("#c07bff"))


func _sync_initial_values() -> void:
	var stats: PlayerStats = GameManager.player_stats
	if stats != null:
		_on_hp_changed(stats.hp, stats.max_hp)
		_on_mp_changed(stats.mp, stats.max_mp)
		_on_stats_updated(stats)
	_on_exp_changed(GameManager.current_exp, GameManager.exp_to_next_level, GameManager.level)


func _on_hp_changed(current_hp: float, max_hp: float) -> void:
	hp_bar.max_value = maxf(1.0, max_hp)
	hp_bar.value = current_hp
	hp_value.text = "%d/%d" % [int(ceilf(current_hp)), int(roundf(max_hp))]


func _on_mp_changed(current_mp: float, max_mp: float) -> void:
	mp_bar.max_value = maxf(1.0, max_mp)
	mp_bar.value = current_mp
	mp_value.text = "%d/%d" % [int(floorf(current_mp)), int(roundf(max_mp))]


func _on_exp_changed(current_exp: int, exp_to_next: int, level: int) -> void:
	exp_bar.max_value = float(maxi(1, exp_to_next))
	exp_bar.value = float(current_exp)
	lv_label.text = "LV %d" % level


func _on_stats_updated(stats: PlayerStats) -> void:
	stats_label.text = "STR %.0f  |  DEX %.0f  |  CRIT %d%%" % [
		stats.str_stat,
		stats.dex_stat,
		int(roundf(stats.get_effective_crit_chance() * 100.0)),
	]
