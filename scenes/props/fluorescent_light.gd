extends Node2D

## Đèn huỳnh quang treo trần: PointLight2D chắn bóng thực tế + hiệu ứng nhấp nháy ngẫu nhiên.

@export var base_energy: float = 1.25
@export var light_color: Color = Color("#00f0ff")

@onready var light: PointLight2D = $PointLight2D

var _t: float = 0.0
var _phase: float = 0.0


func _ready() -> void:
	_phase = randf() * TAU
	light.color = light_color
	light.energy = base_energy


func _process(delta: float) -> void:
	_t += delta
	var hum: float = sin(_t * 6.5 + _phase) * 0.07
	var flicker: float = -0.35 if (int(_t * 19.0 + _phase * 7.0) % 41 == 0) else 0.0
	light.energy = maxf(0.25, base_energy + hum + flicker)
