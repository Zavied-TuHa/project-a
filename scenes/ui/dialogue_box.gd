extends CanvasLayer

## Hộp thoại phong cách Katana ZERO (VHS Neo-Noir):
## Hiện chân dung/mã người nói, chữ gõ dần (typewriter), bấm Space/Chuột trái để qua dòng hoặc Tab để bỏ qua.

signal dialogue_finished

@onready var root_panel: Panel = $Root/Panel
@onready var portrait_bg: ColorRect = $Root/Panel/PortraitBg
@onready var portrait_glyph: Label = $Root/Panel/PortraitBg/Glyph
@onready var speaker_label: Label = $Root/Panel/SpeakerLabel
@onready var text_label: Label = $Root/Panel/TextLabel
@onready var hint_label: Label = $Root/Panel/HintLabel

var _lines: Array = []
var _line_idx: int = 0
var _full_text: String = ""
var _visible_chars: float = 0.0
var _active: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func is_active() -> bool:
	return _active


func start_dialogue(lines: Array) -> void:
	if lines.is_empty() or DisplayServer.get_name() == "headless":
		dialogue_finished.emit()
		return
	_lines = lines
	_line_idx = 0
	_active = true
	visible = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_show_current_line()


func _process(delta: float) -> void:
	if not _active:
		return
	if int(_visible_chars) < _full_text.length():
		_visible_chars = minf(float(_full_text.length()), _visible_chars + delta * 52.0)
		text_label.text = _full_text.substr(0, int(_visible_chars))


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = (event as InputEventKey).keycode
		if k == KEY_TAB or k == KEY_ESCAPE:
			_finish()
			get_viewport().set_input_as_handled()
			return
		if k == KEY_SPACE or k == KEY_ENTER or k == KEY_E:
			_advance()
			get_viewport().set_input_as_handled()
			return
	elif event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_advance()
		get_viewport().set_input_as_handled()


func _advance() -> void:
	if int(_visible_chars) < _full_text.length():
		_visible_chars = float(_full_text.length())
		text_label.text = _full_text
		return
	_line_idx += 1
	if _line_idx >= _lines.size():
		_finish()
	else:
		AudioManager.play_sfx(&"pickup", 0.06, -8.0)
		_show_current_line()


func _show_current_line() -> void:
	var entry: Dictionary = _lines[_line_idx]
	var speaker: String = str(entry.get("speaker", "HANDLER"))
	_full_text = str(entry.get("text", ""))
	_visible_chars = 0.0
	speaker_label.text = speaker
	text_label.text = ""

	match speaker:
		"ZERO":
			speaker_label.add_theme_color_override("font_color", Color("#00f0ff"))
			portrait_bg.color = Color(0.05, 0.24, 0.34, 1.0)
			portrait_glyph.text = "⚔"
		"HEADHUNTER":
			speaker_label.add_theme_color_override("font_color", Color("#ff1e42"))
			portrait_bg.color = Color(0.32, 0.06, 0.14, 1.0)
			portrait_glyph.text = "☠"
		_:
			speaker_label.add_theme_color_override("font_color", Color("#ffbe0b"))
			portrait_bg.color = Color(0.24, 0.18, 0.06, 1.0)
			portrait_glyph.text = "☎"


func _finish() -> void:
	_active = false
	visible = false
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	dialogue_finished.emit()
