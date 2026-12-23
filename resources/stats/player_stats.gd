class_name PlayerStats
extends Resource

## Tài nguyên lưu trữ toàn bộ chỉ số gốc và chỉ số hiện tại của người chơi.

@export_group("Vitals")
@export var max_hp: float = 100.0
@export var hp: float = 100.0
@export var max_mp: float = 50.0
@export var mp: float = 50.0

@export_group("Core RPG Stats")
@export var str_stat: float = 12.0
@export var dex_stat: float = 10.0

@export_group("Combat & Mobility")
@export_range(0.0, 1.0, 0.01) var crit_chance: float = 0.10
@export var move_speed: float = 175.0
@export var attack_speed: float = 1.0


func reset_vitals() -> void:
	hp = max_hp
	mp = max_mp


func get_effective_move_speed() -> float:
	# Mỗi điểm DEX trên 10 tăng nhẹ tốc độ chạy
	var dex_bonus: float = maxf(0.0, dex_stat - 10.0) * 3.0
	return clampf(move_speed + dex_bonus, 100.0, 320.0)


func get_effective_crit_chance() -> float:
	var dex_bonus: float = maxf(0.0, dex_stat - 10.0) * 0.015
	return clampf(crit_chance + dex_bonus, 0.0, 0.85)


func get_effective_attack_speed() -> float:
	var dex_bonus: float = maxf(0.0, dex_stat - 10.0) * 0.04
	return clampf(attack_speed + dex_bonus, 0.5, 3.0)


func apply_upgrade(stat_type: StringName, value: float) -> void:
	match stat_type:
		&"HP":
			max_hp += value
			hp = minf(hp + value, max_hp)
		&"MP":
			max_mp += value
			mp = minf(mp + value, max_mp)
		&"STR":
			str_stat += value
		&"DEX":
			dex_stat += value
