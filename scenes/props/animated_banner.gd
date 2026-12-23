extends Node2D

## Biển hiệu Neon hoạt họa 4 frame (Warped City CC0) nhấp nháy nhịp Cyberpunk.

@onready var sprite: Sprite2D = $Sprite2D
var _t: float = 0.0


func _process(delta: float) -> void:
	_t += delta * 5.0
	sprite.frame = int(_t) % 4
