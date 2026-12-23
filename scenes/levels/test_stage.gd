extends Node2D

## Màn chơi thử nghiệm Milestone 1: kiểm tra platforming, dash và kết nối GameManager/PlayerStats.

@onready var player: Player = $Player
@onready var debug_label: Label = $DebugOverlay/DebugLabel

var _refresh_timer: float = 0.0


func _ready() -> void:
	_update_debug_text()


func _process(delta: float) -> void:
	_refresh_timer += delta
	if _refresh_timer >= 0.08:
		_refresh_timer = 0.0
		_update_debug_text()


func _update_debug_text() -> void:
	var stats: PlayerStats = GameManager.player_stats
	var stats_line: String = "Stats: N/A"
	if stats != null:
		stats_line = "HP %.0f/%.0f | MP %.0f/%.0f | STR %.0f | DEX %.0f | SPD %.0f" % [
			stats.hp,
			stats.max_hp,
			stats.mp,
			stats.max_mp,
			stats.str_stat,
			stats.dex_stat,
			stats.get_effective_move_speed(),
		]

	debug_label.text = (
		"FPS: %d | State: %s | Dash CD: %.2fs\n" % [
			Engine.get_frames_per_second(),
			player.get_state_name(),
			player.get_dash_cooldown_remaining(),
		]
		+ stats_line + "\n"
		+ "[A/D] Move  [Space/W] Jump  [Shift/L] Dash"
	)
