extends Node

## Autoload quản lý vòng lặp ải, Chronos Slow-Motion, 1-Hit-Kill và VHS Rewind.

const STAGES: Array[String] = [
	"res://scenes/levels/stage_01.tscn",
	"res://scenes/levels/stage_02.tscn",
	"res://scenes/levels/stage_03.tscn",
	"res://scenes/levels/stage_04.tscn",
	"res://scenes/levels/stage_05.tscn",
]

const STAGE_TITLES: Array[String] = [
	"01 // RAIN ALLEY",
	"02 // SUBWAY DEPOT",
	"03 // NEON HOTEL",
	"04 // FACTORY SKYLINE",
	"05 // TOWER PENTHOUSE",
]

const CHRONOS_MAX: float = 100.0
const CHRONOS_DRAIN_PER_SEC: float = 34.0
const CHRONOS_RECOVER_PER_SEC: float = 24.0
const CHRONOS_TIME_SCALE: float = 0.28

var current_stage_index: int = 0
var stage_timer: float = 0.0
var total_run_time: float = 0.0
var rewind_count: int = 0
var chronos: float = CHRONOS_MAX
var is_chronos_active: bool = false
var is_rewinding: bool = false
var is_player_dead: bool = false
var _hitstop_active: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if is_rewinding:
		return

	# Dùng real_delta để đồng hồ và thanh Chronos không bị sai lệch theo time_scale
	var real_delta: float = delta / maxf(0.05, Engine.time_scale)
	if not is_player_dead:
		stage_timer += real_delta

	if is_chronos_active and not is_player_dead:
		chronos = maxf(0.0, chronos - CHRONOS_DRAIN_PER_SEC * real_delta)
		if chronos <= 0.0:
			set_chronos_active(false)
		EventBus.chronos_changed.emit(chronos, CHRONOS_MAX, is_chronos_active)
	elif chronos < CHRONOS_MAX:
		chronos = minf(CHRONOS_MAX, chronos + CHRONOS_RECOVER_PER_SEC * real_delta)
		EventBus.chronos_changed.emit(chronos, CHRONOS_MAX, false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart_stage") and not is_rewinding and not get_tree().paused:
		var cur: Node = get_tree().current_scene
		if cur != null and cur.name != "MainMenu":
			trigger_vhs_rewind(0.35)


func set_chronos_active(active: bool) -> void:
	if is_rewinding or is_player_dead:
		active = false
	if active and chronos <= 4.0:
		active = false
	if is_chronos_active == active:
		return

	is_chronos_active = active
	if not _hitstop_active:
		Engine.time_scale = CHRONOS_TIME_SCALE if is_chronos_active else 1.0
	EventBus.chronos_changed.emit(chronos, CHRONOS_MAX, is_chronos_active)
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").call("set_chronos_mode", is_chronos_active)


func notify_hitstop(active: bool) -> void:
	_hitstop_active = active
	if not active and not is_rewinding:
		Engine.time_scale = CHRONOS_TIME_SCALE if is_chronos_active else 1.0


func on_player_killed(pos: Vector2) -> void:
	if is_player_dead or is_rewinding:
		return
	is_player_dead = true
	set_chronos_active(false)
	EventBus.player_died.emit(pos)
	# Tự động kích hoạt VHS Rewind ngay sau khoảnh khắc chết ngắn
	await get_tree().create_timer(0.28, true, false, true).timeout
	trigger_vhs_rewind(0.40)


func trigger_vhs_rewind(duration: float = 0.40) -> void:
	if is_rewinding:
		return
	is_rewinding = true
	rewind_count += 1
	set_chronos_active(false)
	Engine.time_scale = 1.0
	EventBus.vhs_rewind_requested.emit(duration)
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").call("play_sfx", &"vhs_rewind")

	await get_tree().create_timer(duration, true, false, true).timeout
	_reset_stage_state()
	get_tree().change_scene_to_file(STAGES[current_stage_index])
	is_rewinding = false


func advance_to_next_stage() -> void:
	if is_rewinding:
		return
	total_run_time += stage_timer
	if current_stage_index >= STAGES.size() - 1:
		set_chronos_active(false)
		Engine.time_scale = 1.0
		EventBus.run_completed.emit(total_run_time, rewind_count)
		return
	current_stage_index += 1
	_reset_stage_state()
	get_tree().change_scene_to_file(STAGES[current_stage_index])


func start_stage(index: int) -> void:
	current_stage_index = clampi(index, 0, STAGES.size() - 1)
	if current_stage_index == 0:
		total_run_time = 0.0
		rewind_count = 0
	get_tree().paused = false
	_reset_stage_state()
	get_tree().change_scene_to_file(STAGES[current_stage_index])


func return_to_main_menu() -> void:
	get_tree().paused = false
	set_chronos_active(false)
	Engine.time_scale = 1.0
	is_rewinding = false
	is_player_dead = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func restart_full_run() -> void:
	start_stage(0)


func get_current_stage_title() -> String:
	if current_stage_index >= 0 and current_stage_index < STAGE_TITLES.size():
		return STAGE_TITLES[current_stage_index]
	return "STAGE %02d" % (current_stage_index + 1)


func _reset_stage_state() -> void:
	is_player_dead = false
	is_chronos_active = false
	_hitstop_active = false
	Engine.time_scale = 1.0
	chronos = CHRONOS_MAX
	stage_timer = 0.0
	EventBus.chronos_changed.emit(chronos, CHRONOS_MAX, false)
	EventBus.held_item_changed.emit("", null)
