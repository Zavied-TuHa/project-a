extends Node

## Autoload quản lý trạng thái run hiện tại: ải, cấp độ, EXP, chỉ số và pause/reset.

const DEFAULT_STATS_PATH: String = "res://resources/stats/default_player_stats.tres"

var current_stage: int = 1
var level: int = 1
var current_exp: int = 0
var exp_to_next_level: int = 30
var is_run_active: bool = false
var player_stats: PlayerStats = null


func _ready() -> void:
	# Luôn chạy kể cả khi cây scene bị pause (ví dụ lúc quay StatWheelUI)
	process_mode = Node.PROCESS_MODE_ALWAYS
	start_new_run()


func start_new_run() -> void:
	var base_stats: Resource = load(DEFAULT_STATS_PATH)
	if base_stats is PlayerStats:
		player_stats = (base_stats as PlayerStats).duplicate(true) as PlayerStats
	else:
		player_stats = PlayerStats.new()

	player_stats.reset_vitals()
	current_stage = 1
	level = 1
	current_exp = 0
	exp_to_next_level = 30
	is_run_active = true
	set_paused(false)
	_emit_all_stats()


func add_exp(amount: int) -> void:
	if not is_run_active or amount <= 0:
		return

	current_exp += amount
	while current_exp >= exp_to_next_level:
		current_exp -= exp_to_next_level
		level += 1
		exp_to_next_level = int(roundf(float(exp_to_next_level) * 1.35))
		EventBus.level_up_requested.emit(level)

	EventBus.exp_changed.emit(current_exp, exp_to_next_level, level)


func apply_damage_to_player(amount: float) -> void:
	if not is_run_active or player_stats == null or amount <= 0.0:
		return

	player_stats.hp = maxf(0.0, player_stats.hp - amount)
	EventBus.hp_changed.emit(player_stats.hp, player_stats.max_hp)
	if player_stats.hp <= 0.0:
		is_run_active = false
		EventBus.player_died.emit()


func heal_player(amount: float) -> void:
	if player_stats == null or amount <= 0.0:
		return

	player_stats.hp = minf(player_stats.max_hp, player_stats.hp + amount)
	EventBus.hp_changed.emit(player_stats.hp, player_stats.max_hp)


func spend_mp(amount: float) -> bool:
	if player_stats == null or player_stats.mp < amount:
		return false

	player_stats.mp = maxf(0.0, player_stats.mp - amount)
	EventBus.mp_changed.emit(player_stats.mp, player_stats.max_mp)
	return true


func restore_mp(amount: float) -> void:
	if player_stats == null or amount <= 0.0:
		return

	player_stats.mp = minf(player_stats.max_mp, player_stats.mp + amount)
	EventBus.mp_changed.emit(player_stats.mp, player_stats.max_mp)


func apply_stat_upgrade(stat_type: StringName, value: float) -> void:
	if player_stats == null:
		return

	player_stats.apply_upgrade(stat_type, value)
	_emit_all_stats()


func set_paused(paused: bool) -> void:
	get_tree().paused = paused


func advance_stage(next_scene_path: String = "") -> void:
	current_stage += 1
	if not next_scene_path.is_empty():
		get_tree().change_scene_to_file(next_scene_path)


func reset_run_and_reload(first_stage_path: String = "res://scenes/levels/test_stage.tscn") -> void:
	start_new_run()
	get_tree().change_scene_to_file(first_stage_path)


func _emit_all_stats() -> void:
	if player_stats == null:
		return
	EventBus.hp_changed.emit(player_stats.hp, player_stats.max_hp)
	EventBus.mp_changed.emit(player_stats.mp, player_stats.max_mp)
	EventBus.exp_changed.emit(current_exp, exp_to_next_level, level)
	EventBus.stats_updated.emit(player_stats)
