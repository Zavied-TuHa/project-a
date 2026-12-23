extends CanvasLayer

## Menu tạm dừng chuẩn Katana ZERO (ESC / P):
## Dừng toàn bộ màn chơi (PROCESS_MODE_ALWAYS), hỗ trợ Resume / Restart / Controls / Main Menu / Quit.

@onready var overlay: Control = $Overlay
@onready var resume_btn: Button = $Overlay/Panel/VBox/ResumeButton
@onready var restart_btn: Button = $Overlay/Panel/VBox/RestartButton
@onready var controls_btn: Button = $Overlay/Panel/VBox/ControlsButton
@onready var menu_btn: Button = $Overlay/Panel/VBox/MainMenuButton
@onready var quit_btn: Button = $Overlay/Panel/VBox/QuitButton
@onready var controls_box: Label = $Overlay/Panel/ControlsBox

var _is_open: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.visible = false
	controls_box.visible = false

	resume_btn.pressed.connect(_resume)
	restart_btn.pressed.connect(_restart)
	controls_btn.pressed.connect(func() -> void: controls_box.visible = not controls_box.visible)
	menu_btn.pressed.connect(_go_main_menu)
	quit_btn.pressed.connect(func() -> void: get_tree().quit())


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.is_rewinding:
		return
	# Không mở Pause đè lên hộp thoại hoặc bảng tổng kết Tape Complete
	var stage: Node = get_parent()
	if stage != null:
		var dlg: Node = stage.get_node_or_null("DialogueBox")
		if dlg != null and dlg.has_method("is_active") and bool(dlg.call("is_active")):
			return
		var sum: Node = stage.get_node_or_null("RunSummaryUI")
		if sum != null and sum.has_node("Overlay") and (sum.get_node("Overlay") as Control).visible:
			return
	if event.is_action_pressed("pause_game") or event.is_action_pressed("ui_cancel"):
		if _is_open:
			_resume()
		else:
			_open()
		get_viewport().set_input_as_handled()


func _open() -> void:
	_is_open = true
	overlay.visible = true
	controls_box.visible = false
	GameManager.set_chronos_active(false)
	Engine.time_scale = 1.0
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	resume_btn.grab_focus()


func _resume() -> void:
	_is_open = false
	overlay.visible = false
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)


func _restart() -> void:
	_is_open = false
	overlay.visible = false
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	GameManager.trigger_vhs_rewind(0.32)


func _go_main_menu() -> void:
	_is_open = false
	overlay.visible = false
	get_tree().paused = false
	GameManager.return_to_main_menu()
