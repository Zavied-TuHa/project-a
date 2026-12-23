extends SceneTree

## Tự động chụp bộ ảnh gameplay thật & ảnh quảng bá (1280x720) lưu vào docs/screenshots/
## Chạy không dùng --headless để render đầy đủ ánh sáng, shader CRT/VHS, mưa và PVFX!

const OUT_DIR: String = "res://docs/screenshots"


func _init() -> void:
	call_deferred("_capture_all")


func _capture_all() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))

	# 1. Main Menu
	await _snap_scene("res://scenes/ui/main_menu.tscn", "01_main_menu.png", func(_s: Node) -> void: pass)

	# 2. Stage 01 - Rain Alley (giữa hẻm mưa đêm có Ronin + nội thất + cửa gỗ)
	await _snap_scene("res://scenes/levels/stage_01.tscn", "02_stage01_rain_alley.png", func(s: Node) -> void:
		var p: Node2D = s.get_node_or_null("Player") as Node2D
		if p != null:
			p.global_position = Vector2(280, 320)
	)

	# 3. Stage 01 - Mid Katana Slash + PVFX Quickdraw + Parry Flash Action Shot!
	await _snap_scene("res://scenes/levels/stage_01.tscn", "08_katana_slash_action.png", func(s: Node) -> void:
		var p: Node2D = s.get_node_or_null("Player") as Node2D
		if p != null:
			p.global_position = Vector2(560, 320)
			if s.has_node("/root/Juice"):
				var j: Node = s.get_node("/root/Juice")
				j.call("spawn_arc_slash", Vector2(592, 296), Vector2.RIGHT, false)
				j.call("spawn_deflect_shockwave", Vector2(616, 294))
				j.call("spawn_kill_slash_line", Vector2(612, 294), Vector2(1.0, -0.35))
	)

	# 4. Stage 02 - Subway Depot (bệ thép có trụ đỡ + thùng nổ)
	await _snap_scene("res://scenes/levels/stage_02.tscn", "03_stage02_subway_depot.png", func(s: Node) -> void:
		var p: Node2D = s.get_node_or_null("Player") as Node2D
		if p != null:
			p.global_position = Vector2(590, 320)
	)

	# 5. Stage 03 - Neon Hotel (SynthCities parallax + nội thất + kính vỡ)
	await _snap_scene("res://scenes/levels/stage_03.tscn", "04_stage03_neon_hotel.png", func(s: Node) -> void:
		var p: Node2D = s.get_node_or_null("Player") as Node2D
		if p != null:
			p.global_position = Vector2(180, 320)
	)

	# 6. Stage 04 - Factory Skyline (bẫy tia laser + bệ 2 tầng)
	await _snap_scene("res://scenes/levels/stage_04.tscn", "05_stage04_factory_skyline.png", func(s: Node) -> void:
		var p: Node2D = s.get_node_or_null("Player") as Node2D
		if p != null:
			p.global_position = Vector2(570, 320)
	)

	# 7. Stage 05 - Tower Penthouse (Đấu kiếm Mini-Boss Elite Samurai!)
	await _snap_scene("res://scenes/levels/stage_05.tscn", "06_stage05_penthouse_boss.png", func(s: Node) -> void:
		var p: Node2D = s.get_node_or_null("Player") as Node2D
		if p != null:
			p.global_position = Vector2(1590, 320)
	)

	# 8. Pause Menu
	await _snap_scene("res://scenes/levels/stage_01.tscn", "07_pause_menu.png", func(s: Node) -> void:
		var pm: Node = s.get_node_or_null("PauseMenu")
		if pm != null and pm.has_method("_open"):
			pm.call("_open")
	)

	print("[CAPTURE DONE] Saved 8 gameplay & promo screenshots to docs/screenshots/")
	quit(0)


func _snap_scene(scene_path: String, file_name: String, setup_fn: Callable) -> void:
	paused = false
	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		printerr("[CAPTURE FAIL] Cannot load ", scene_path)
		return
	var inst: Node = packed.instantiate()
	root.add_child(inst)
	current_scene = inst
	for _i in range(4):
		await process_frame
	setup_fn.call(inst)
	for _i in range(6):
		await process_frame
	var img: Image = root.get_texture().get_image()
	var abs_path: String = ProjectSettings.globalize_path(OUT_DIR + "/" + file_name)
	img.save_png(abs_path)
	print("[CAPTURED] ", file_name, " (", img.get_width(), "x", img.get_height(), ")")
	paused = false
	inst.queue_free()
	await process_frame
