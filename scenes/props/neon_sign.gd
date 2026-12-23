extends Node2D

## Biển hiệu Neon Tokyo (Magenta hoặc Cyan) tỏa sáng xuống sàn ướt.

const TEX_MAGENTA: Texture2D = preload("res://assets/sprites/props/neon_sign_tokyo.png")
const TEX_CYAN: Texture2D = preload("res://assets/sprites/props/neon_sign_cyan.png")

@export var is_magenta: bool = true
@export var base_energy: float = 1.35

@onready var sprite: Sprite2D = $Sprite2D
@onready var light: PointLight2D = $PointLight2D

var _t: float = 0.0


func _ready() -> void:
	sprite.texture = TEX_MAGENTA if is_magenta else TEX_CYAN
	light.color = Color("#ff2a85") if is_magenta else Color("#00f0ff")
	light.energy = base_energy


func _process(delta: float) -> void:
	_t += delta
	light.energy = base_energy + sin(_t * 3.8) * 0.12
