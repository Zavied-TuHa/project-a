extends Node

## Autoload phát tín hiệu dùng chung giữa Player, Enemy, Stage và UI.

signal hp_changed(current_hp: float, max_hp: float)
signal mp_changed(current_mp: float, max_mp: float)
signal exp_changed(current_exp: int, exp_to_next: int, level: int)
signal stats_updated(stats: PlayerStats)
signal level_up_requested(new_level: int)
signal enemy_died(enemy: Node2D, exp_reward: int, world_position: Vector2)
signal stage_cleared(stage_index: int)
signal player_died
