extends Node

const BINDINGS: Dictionary = {
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
	&"move_forward": [KEY_W, KEY_UP],
	&"move_back": [KEY_S, KEY_DOWN],
	&"pause_game": [KEY_ESCAPE],
}

func _ready() -> void:
	for key: Variant in BINDINGS:
		var action: StringName = StringName(key)
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var keys: Array = BINDINGS[action]
		for code: Variant in keys:
			var event: InputEventKey = InputEventKey.new()
			event.physical_keycode = code
			if not InputMap.action_has_event(action, event):
				InputMap.action_add_event(action, event)

func movement() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
