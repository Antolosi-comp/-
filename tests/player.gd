extends SceneTree

var issues: Array[String] = []

func _initialize() -> void:
	call_deferred(&"_run")

func _run() -> void:
	var scene: PackedScene = load("res://scenes/player/playground.tscn")
	var world = scene.instantiate()
	root.add_child(world)
	var hud = world.overlay
	var mara = world.heroes[0]
	var nico = world.heroes[1]
	await _ticks(15)
	_check(mara.is_on_floor(), "spawn settles on sidewalk")
	_check(root.get_camera_3d() == world.shoulder, "third-person default")
	await _capture("third-person")

	var spawn: Vector3 = mara.position
	Input.action_press(&"move_forward")
	await _ticks(24)
	Input.action_release(&"move_forward")
	await _ticks(16)
	_check(mara.position.z < spawn.z - 1.0, "input moves Mara forward")
	_key(KEY_CTRL)
	await _ticks(3)
	_check(mara.crouched and mara.capsule.height < 1.2, "crouch changes collision height")
	mara.inventory["test"] = 7
	var saved: Vector3 = mara.position
	_key(KEY_TAB)
	await _ticks(5)
	_check(world.index == 1 and not nico.crouched, "switch preserves independent stance")
	var jump_from: float = nico.position.y
	_key(KEY_SPACE)
	await _ticks(12)
	_check(nico.position.y > jump_from + .45, "jump lifts Nico")
	_key(KEY_C)
	await _ticks(3)
	_check(root.get_camera_3d() == world.chest and not nico.art.visible and mara.art.visible, "Bodycam hides only active avatar")
	await _capture("bodycam")
	_key(KEY_TAB)
	await _ticks(4)
	_check(world.index == 0 and mara.inventory["test"] == 7 and mara.crouched and mara.position.distance_to(saved) < .08, "return restores position/inventory/stance")
	_key(KEY_CTRL)
	await _ticks(3)
	_check(not mara.crouched, "can stand with clearance")

	# Test a low obstacle facing -Z, then buoyancy and swimming in the lagoon.
	mara.position = Vector3(-2.7, -.24, 9.48)
	mara.velocity = Vector3.ZERO
	await _ticks(8)
	Input.action_press(&"move_forward")
	_key(KEY_SPACE)
	await _ticks(29)
	_check(mara.position.z < 8.15 and mara.position.y > .56, "vault clears the low obstacle")
	Input.action_release(&"move_forward")
	mara.position = Vector3(7, -1.45, 24)
	mara.velocity = Vector3.ZERO
	await _ticks(26)
	_check(mara.swimming and mara.position.y > -1.40, "lagoon engages buoyancy")
	var swim_z: float = mara.position.z
	Input.action_press(&"move_forward")
	await _ticks(28)
	Input.action_release(&"move_forward")
	_check(mara.position.z < swim_z - .7 and mara.swimming, "swimming uses directional movement")

	# Test a wall behind the hero (the north side of the hotel).
	_key(KEY_C)
	mara.position = Vector3(-8, .02, -15.6)
	mara.velocity = Vector3.ZERO
	mara.yaw = 0.0
	world.call(&"_update_rig", 1.0)
	await _ticks(12)
	_check(world.arm.get_hit_length() < 3.5, "camera arm retracts near a wall")

	hud.touch_mode = true
	mara.position = spawn
	mara.velocity = Vector3.ZERO
	await _ticks(10)
	hud.queue_redraw()
	await _capture("touch-controls")
	var at := Vector2(98, hud.size.y - 96)
	var swipe := Vector2(hud.size.x * .72, hud.size.y * .42)
	_touch(1, at, true)
	_drag(1, at + Vector2(0, -78), Vector2(0, -78))
	_touch(2, swipe, true)
	_drag(2, swipe + Vector2(55, 0), Vector2(55, 0))
	var yaw: float = mara.yaw
	var before: Vector3 = mara.position
	await _ticks(22)
	_check(mara.yaw < yaw - .10 and before.distance_to(mara.position) > 1.0, "multi-touch move + simultaneous swipe")
	_touch(1, at, false)
	_touch(2, swipe, false)
	_check(hud.move == Vector2.ZERO and hud.look_id == -1, "touch release clears axes")
	var sprint_at: Vector2 = hud.call(&"_button", 1)
	_touch(3, sprint_at, true)
	_check(hud.sprinting, "touch sprint button holds")
	var cam_at: Vector2 = hud.call(&"_button", 3)
	_touch(4, cam_at, true)
	_touch(4, cam_at, false)
	await _ticks(4)
	_check(root.get_camera_3d() == world.chest, "touch camera button")
	var pause_at: Vector2 = hud.call(&"_button", 5)
	_touch(5, pause_at, true)
	_check(paused and not hud.sprinting, "touch pause clears held inputs")
	_touch(5, pause_at, false)
	_touch(5, pause_at, true)
	_check(not paused, "touch pause button resumes")
	_key(KEY_ESCAPE)
	_check(paused, "desktop pause remains available")
	_key(KEY_ESCAPE)
	_check(not paused, "desktop pause resumes")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y
	pad.pressed = true
	root.push_input(pad, true)
	await _ticks(4)
	_check(world.index == 1, "gamepad hero switch")
	if issues.is_empty():
		print("Stage 3: player, hero state, cameras, water, vault, multitouch and pause passed")
	else:
		for problem in issues:
			push_error(problem)
	quit(0 if issues.is_empty() else 1)

func _capture(label: String) -> void:
	var output := OS.get_environment("COASTAL_PREVIEW_DIR")
	if not output.is_empty() and DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(output.path_join(label + ".png")) == OK, "save preview " + label)

func _ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event, true)
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	root.push_input(release, true)

func _touch(id: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = point
	event.pressed = down
	root.push_input(event, true)

func _drag(id: int, point: Vector2, distance: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = point
	event.relative = distance
	root.push_input(event, true)

func _check(ok: bool, message: String) -> void:
	if not ok:
		issues.append(message)
