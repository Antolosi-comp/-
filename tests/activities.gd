extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred(&"run")

func run() -> void:
	var world = load("res://scenes/player/playground.tscn").instantiate()
	root.add_child(world)
	var hero = world.heroes[0]
	var car = world.car
	await ticks(14)
	check(car.contacts == 4 and absf(car.position.y - .055) < .055, "parked car has four contacts")
	hero.position = Vector3(2, .16, -6.18)
	hero.yaw = 0
	world.call(&"_update_rig", 1.0)
	await ticks(9)
	await capture("market-front")
	Input.action_press(&"move_forward")
	await ticks(43)
	Input.action_release(&"move_forward")
	await ticks(9)
	check(hero.position.z < -8.1 and hero.is_on_floor(), "walk through market entrance and stay on floor")
	hero.position = Vector3(3.62, .14, -10.77)
	world.call(&"_update_rig", 1.0)
	await ticks(8)
	await capture("market-checkout")
	key(KEY_E)
	await ticks(3)
	check(hero.inventory.get("snack") == 1 and hero.inventory.cash == 15, "checkout buys snack")
	hero.position = Vector3(-.42, .14, -9.08)
	hero.yaw = PI
	world.overlay.touch_mode = true
	await ticks(10)
	check(world.overlay.prompt.begins_with("Buy water"), "context-sensitive vending prompt")
	await capture("market-vending")
	var button: Vector2 = world.overlay.call(&"_button", 6)
	for pressed: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = button
		touch.pressed = pressed
		root.push_input(touch, true)
	await ticks(3)
	check(hero.inventory.get("water") == 1 and hero.inventory.cash == 12 and world.heroes[1].inventory.cash == 20, "touch purchase uses independent wallet")
	hero.inventory.cash = 2
	key(KEY_E)
	await ticks(3)
	check(hero.inventory.get("water") == 1 and hero.inventory.cash == 2 and world.notice == "Not enough cash", "insufficient funds don't deduct or add an item")
	world.overlay.touch_mode = false
	hero.position = Vector3(-3, .06, 3.54)
	await ticks(5)
	key(KEY_E)
	await ticks(5)
	check(world.driving and hero.collision_layer == 0 and not hero.art.visible, "enter coupe and hide avatar")
	await capture("market-drive")
	key(KEY_C)
	await ticks(7)
	check(root.get_camera_3d() == world.chest, "hood camera")
	key(KEY_C)
	Input.action_press(&"move_forward")
	await ticks(57)
	check(car.position.x < -5.9 and car.speed > 4.1, "coupe accelerates down the road")
	key(KEY_E)
	await ticks(3)
	check(world.driving, "can't exit at speed")
	Input.action_press(&"move_left")
	Input.action_press(&"jump")
	await ticks(19)
	check(car.drifting and absf(car.rotation.y - PI*.5) > .14, "handbrake creates lateral slip and steering")
	Input.action_release(&"move_left")
	Input.action_release(&"move_forward")
	await ticks(62)
	Input.action_release(&"jump")
	key(KEY_E)
	await ticks(4)
	check(not world.driving and hero.collision_layer == 2 and hero.position.distance_to(car.position) > 1.25, "exit onto clear ground")
	car.position = Vector3(-8, .025, .0)
	car.rotation.y = 0
	car.velocity = Vector3(0, 0, -14)
	hero.position = Vector3(-6.27, .06, .3)
	key(KEY_E)
	Input.action_press(&"move_forward")
	await ticks(95)
	Input.action_release(&"move_forward")
	check(car.damage > 5 and car.position.z > -7.16, "collision dents car and prevents passing through building")
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("Stage 4: market doorway, purchases, driving, drift, exits, cameras and damage passed")
	quit(0 if failures.is_empty() else 1)

func capture(label: String) -> void:
	var output := OS.get_environment("COASTAL_PREVIEW_DIR")
	if not output.is_empty() and DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(output.path_join(label + ".png")) == OK, "save preview " + label)

func ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event, true)

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
