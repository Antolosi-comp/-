extends SceneTree

func _initialize() -> void:
	call_deferred(&"_run")

func _run() -> void:
	var game: Node = root.get_node_or_null("GameManager")
	var settings: Node = root.get_node_or_null("SettingsManager")
	var input: Node = root.get_node_or_null("InputManager")
	if game == null or settings == null or input == null:
		_fail("Autoloads not loaded")
		return
	var movement_keys := InputMap.action_get_events(&"move_forward").filter(func(event: InputEvent) -> bool: return event is InputEventKey)
	if not InputMap.has_action(&"pause_game") or movement_keys.size() != 2:
		_fail("Default keyboard bindings not registered")
		return
	Input.action_press(&"move_forward")
	var direction: Vector2 = input.call(&"movement")
	Input.action_release(&"move_forward")
	if not direction.is_equal_approx(Vector2.UP):
		_fail("Unexpected movement vector")
		return
	var scene: PackedScene = load("res://scenes/bootstrap/main.tscn") as PackedScene
	if scene == null:
		_fail("Bootstrap scene failed to load")
		return
	var instance: Node = scene.instantiate()
	root.add_child(instance)
	var status: Label = instance.get_node("Center/Status") as Label
	game.call(&"set_paused", true)
	if not paused or not status.text.contains("Paused"):
		_fail("Pause state or UI did not update")
		return
	game.call(&"set_paused", false)
	if paused or not status.text.contains("Project ready"):
		_fail("Resume state or UI did not update")
		return
	var previous: float = float(settings.get(&"master_volume"))
	var set_result: Error = settings.call(&"set_master_volume", 0.43)
	var cfg: ConfigFile = ConfigFile.new()
	var load_result: Error = cfg.load("user://settings.cfg")
	var saved: float = float(cfg.get_value("audio", "master_volume", -1.0)) if load_result == OK else -1.0
	var restore_result: Error = settings.call(&"set_master_volume", previous)
	if set_result != OK or restore_result != OK or not is_equal_approx(saved, 0.43):
		_fail("Volume setting did not persist")
		return
	print("Stage 1 smoke test passed")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
