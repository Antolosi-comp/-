extends SceneTree

func _initialize() -> void:
	call_deferred(&"_run")

func _run() -> void:
	var scene: PackedScene = load("res://scenes/world/test_block.tscn") as PackedScene
	var block: Node3D = scene.instantiate() as Node3D
	root.add_child(block)
	var instances: Array[Node] = block.get_node("Assets").get_children()
	if instances.size() != 22:
		_fail("Expected 22 placed instances, got %d" % instances.size())
		return
	for asset: Node in instances:
		for level: int in range(3):
			var lod: Node = asset.get_node("LOD%d" % level)
			var meshes: Array[Node] = lod.find_children("*", "MeshInstance3D", true, false)
			if lod is MeshInstance3D:
				meshes.append(lod)
			var bodies: Array[Node] = lod.find_children("*", "CollisionShape3D", true, false)
			if meshes.is_empty() or bodies.size() != (1 if level == 0 else 0):
				_fail("Missing meshes or unexpected collision: %s LOD%d" % [asset.name, level])
				return
			for visual: MeshInstance3D in meshes:
				if visual.visibility_range_begin != [0.0, 34.0, 57.0][level] or visual.visibility_range_end != [34.0, 57.0, 0.0][level]:
					_fail("Wrong LOD switching distance")
					return
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState3D = block.get_world_3d().direct_space_state
	for point: Vector3 in [Vector3(0, 0, 0), Vector3(0, .12, 5.5), Vector3(-8, 8, -10.7), Vector3(-3, 1.45, 2), Vector3(-1.7, 1.89, 4.55)]:
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(point + Vector3.UP * 2, point - Vector3.UP * .3)
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty() or not (hit["position"] as Vector3).is_equal_approx(point):
			_fail("Wrong collision height: %s, got %s" % [point, hit.get("position")])
			return
	var camera: Camera3D = block.get_node("Camera3D")
	var anchor: Vector3 = camera.position
	if DisplayServer.get_name() != "headless":
		await _capture("overview")
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_C
	key.pressed = true
	root.push_input(key)
	if camera.position == anchor:
		_fail("C did not switch camera")
		return
	if DisplayServer.get_name() != "headless":
		await _capture("street")
	var game: Node = root.get_node("GameManager")
	game.call(&"set_paused", true)
	var caption: Label = block.get_node("HUD/Layout/Panel/Stack/Caption")
	if not caption.text.begins_with("PAUSED"):
		_fail("HUD did not update on pause")
		return
	game.call(&"set_paused", false)
	if not caption.text.begins_with("STREET VIEW"):
		_fail("HUD did not update on resume")
		return
	print("Stage 2: model instances, LOD, ray collisions, cameras and pause passed")
	quit(0)

func _capture(view: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var output: String = OS.get_environment("COASTAL_PREVIEW_DIR")
	if not output.is_empty():
		var error: Error = root.get_texture().get_image().save_png(output.path_join(view + ".png"))
		if error != OK:
			_fail("Could not save preview")

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
