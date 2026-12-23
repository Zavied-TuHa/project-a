extends Node

## Autoload tín hiệu dùng chung chuẩn Katana ZERO (không chứa RPG/EXP).

signal chronos_changed(current: float, max_value: float, active: bool)
signal held_item_changed(item_name: String, icon: Texture2D)
signal enemy_killed(enemy: Node2D, world_position: Vector2)
signal stage_cleared(stage_index: int)
signal player_died(cause_position: Vector2)
signal vhs_rewind_requested(duration: float)
signal stage_info_updated(stage_index: int, stage_title: String, remaining_enemies: int)
signal run_completed(total_time: float, rewind_count: int)
signal noise_emitted(origin: Vector2, radius: float)
