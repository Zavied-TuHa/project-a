extends SceneTree

## Real Headless QA Script: kiểm chứng VisionRay/LaserRay qua cửa gỗ đóng trên cả 3 stage (gồm 1280px)
## và kiểm tra nạp toàn bộ SpriteFrames + EnemyConfig.

const STAGES: Array[String] = [
	"res://scenes/levels/stage_01.tscn",
	"res://scenes/levels/stage_02.tscn",
	"res://scenes/levels/stage_03.tscn",
]

const EXPECTED_BLOCKED: Dictionary = {
	"res://scenes/levels/stage_01.tscn": ["Gangster1", "Gunner1"],
	"res://scenes/levels/stage_02.tscn": ["GangsterBehindDoor1", "GunnerRoom2", "ShieldGuardRoom3"],
	"res://scenes/levels/stage_03.tscn": ["GangsterBehindDoor1", "ShieldGuardBridge", "GunnerHelipad"],
}

const SPRITE_FRAMES: Array[String] = [
	"res://resources/animations/player_frames.tres",
	"res://resources/animations/gangster_frames.tres",
	"res://resources/animations/gunner_frames.tres",
	"res://resources/animations/shield_guard_frames.tres",
]


func _init() -> void:
	call_deferred("_run_all_checks")


func _run_all_checks() -> void:
	var failures: int = 0

	# 1. Verify SpriteFrames resources load cleanly
	for sf_path in SPRITE_FRAMES:
		var res: Resource = load(sf_path)
		if not (res is SpriteFrames):
			printerr("[QA FAIL] Invalid SpriteFrames: ", sf_path)
			failures += 1
		else:
			print("[QA OK] SpriteFrames loaded: ", sf_path, " (", (res as SpriteFrames).get_animation_names().size(), " anims)")

	# 2. Verify all 3 stages: VisionRay/LaserRay blocked by closed doors & walls
	for stage_path in STAGES:
		var packed: PackedScene = load(stage_path) as PackedScene
		if packed == null:
			printerr("[QA FAIL] Cannot load stage: ", stage_path)
			failures += 1
			continue
		var inst: Node = packed.instantiate()
		root.add_child(inst)
		# Step 3 physics frames so TileMapLayer & DestructibleDoor register in PhysicsServer2D
		for _i in range(3):
			await physics_frame

		var player: Node2D = inst.get_node_or_null("Player") as Node2D
		var enemies_node: Node = inst.get_node_or_null("Enemies")
		if player == null or enemies_node == null:
			printerr("[QA FAIL] Missing Player or Enemies in ", stage_path)
			failures += 1
		else:
			var expected_list: Array = EXPECTED_BLOCKED.get(stage_path, [])
			for ename in expected_list:
				var enemy: Node = enemies_node.get_node_or_null(str(ename))
				if enemy == null:
					printerr("[QA FAIL] Expected enemy missing: ", stage_path, " -> ", ename)
					failures += 1
					continue
				var can_see: bool = bool(enemy.call("_has_line_of_sight", player))
				if can_see:
					printerr("[QA FAIL] LOS NOT blocked by door/wall for ", ename, " in ", stage_path)
					failures += 1
				else:
					print("[QA OK] LOS blocked cleanly by closed door/wall: ", stage_path.get_file(), " -> ", ename)

				if enemy.has_node("FlipRoot/LaserRay"):
					var lr: RayCast2D = enemy.get_node("FlipRoot/LaserRay") as RayCast2D
					if lr.collision_mask != 17:
						printerr("[QA FAIL] Gunner LaserRay mask != 17: ", ename)
						failures += 1

		inst.queue_free()
		await process_frame

	print("[QA SUMMARY] Failures: ", failures)
	quit(0 if failures == 0 else 1)
