extends Node2D

@onready var debug_label: Label = $UI/DebugLabel

var _elapsed_time: float = 0.0
var _space_press_count: int = 0
var _version_str: String = ""
var _renderer_name: String = ""


func _ready() -> void:
	var version_info: Dictionary = Engine.get_version_info()
	_version_str = "%d.%d.%d" % [
		version_info.get("major", 4),
		version_info.get("minor", 0),
		version_info.get("patch", 0),
	]
	_renderer_name = str(
		ProjectSettings.get_setting("rendering/renderer/rendering_method", "unknown")
	)
	print("[Project A] TestRoom ready | Godot %s | Renderer: %s" % [_version_str, _renderer_name])
	_update_debug_label()


func _process(delta: float) -> void:
	_elapsed_time += delta
	# Cập nhật hiển thị mỗi 0.25 giây để nhẹ CPU
	if _elapsed_time >= 0.25:
		_elapsed_time = 0.0
		_update_debug_label()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			_space_press_count += 1
			print("[Project A] Space pressed (%d) | FPS: %d" % [_space_press_count, Engine.get_frames_per_second()])
			_update_debug_label()


func _update_debug_label() -> void:
	var fps: int = Engine.get_frames_per_second()
	debug_label.text = (
		"Project A — Test Room\n"
		+ "Godot: %s | Renderer: %s\n" % [_version_str, _renderer_name]
		+ "FPS: %d\n" % fps
		+ "Press [SPACE] to test input log (Count: %d)" % _space_press_count
	)
