extends Node

signal pause_changed(is_paused: bool)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause_game"):
		set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()

func set_paused(value: bool) -> void:
	if get_tree().paused == value:
		return
	get_tree().paused = value
	pause_changed.emit(value)
