extends Control

## Màn hình chính chuẩn Katana ZERO (VHS Neo-Noir):
## Nền thành phố SynthCities trôi nhẹ + mưa đêm + Ronin Samurai + chọn màn (01-05) + bảng điều khiển.

@onready var bg_mid: TextureRect = $BgMid
@onready var bg_fore: TextureRect = $BgFore
@onready var ronin_sprite: Sprite2D = $RoninPreview
@onready var play_btn: Button = $MenuPanel/VBox/PlayButton
@onready var stage_btn: Button = $MenuPanel/VBox/StageSelectButton
@onready var controls_btn: Button = $MenuPanel/VBox/ControlsButton
@onready var quit_btn: Button = $MenuPanel/VBox/QuitButton
@onready var stage_panel: Panel = $StageSelectPanel
@onready var controls_panel: Panel = $ControlsPanel
@onready var stage_list: VBoxContainer = $StageSelectPanel/VBox

var _anim_t: float = 0.0
var _scroll_x: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	stage_panel.visible = false
	controls_panel.visible = false

	play_btn.pressed.connect(_on_play_pressed)
	stage_btn.pressed.connect(_on_stage_select_toggle)
	controls_btn.pressed.connect(_on_controls_toggle)
	quit_btn.pressed.connect(_on_quit_pressed)

	# Tạo nút chọn nhanh 5 băng VHS (Stage 01 - 05)
	for i in range(GameManager.STAGES.size()):
		var btn := Button.new()
		btn.text = GameManager.STAGE_TITLES[i]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 9)
		var idx: int = i
		btn.pressed.connect(func() -> void: GameManager.start_stage(idx))
		stage_list.add_child(btn)

	play_btn.grab_focus()


func _process(delta: float) -> void:
	_anim_t += delta
	_scroll_x = fmod(_scroll_x + delta * 14.0, 640.0)
	if bg_mid != null:
		bg_mid.position.x = -fmod(_scroll_x * 0.45, 640.0)
	if bg_fore != null:
		bg_fore.position.x = -fmod(_scroll_x * 0.9, 640.0)
	if ronin_sprite != null:
		ronin_sprite.frame = int(_anim_t * 7.5) % 8


func _on_play_pressed() -> void:
	AudioManager.play_sfx(&"slash", 0.04, -3.0)
	GameManager.start_stage(0)


func _on_stage_select_toggle() -> void:
	AudioManager.play_sfx(&"pickup", 0.05, -4.0)
	stage_panel.visible = not stage_panel.visible
	controls_panel.visible = false


func _on_controls_toggle() -> void:
	AudioManager.play_sfx(&"pickup", 0.05, -4.0)
	controls_panel.visible = not controls_panel.visible
	stage_panel.visible = false


func _on_quit_pressed() -> void:
	get_tree().quit()
