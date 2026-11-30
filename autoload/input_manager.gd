extends Node

const BINDINGS: Dictionary = {
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
	&"move_forward": [KEY_W, KEY_UP],
	&"move_back": [KEY_S, KEY_DOWN],
	&"pause_game": [KEY_ESCAPE],
	&"jump": [KEY_SPACE],
	&"sprint": [KEY_SHIFT],
	&"walk": [KEY_ALT],
	&"crouch": [KEY_CTRL],
	&"switch_camera": [KEY_C],
	&"switch_hero": [KEY_TAB],
	&"interact": [KEY_E],
}

const PAD := {
	&"move_left": [JOY_AXIS_LEFT_X, -1.0], &"move_right": [JOY_AXIS_LEFT_X, 1.0],
	&"move_forward": [JOY_AXIS_LEFT_Y, -1.0], &"move_back": [JOY_AXIS_LEFT_Y, 1.0],
	&"look_left": [JOY_AXIS_RIGHT_X, -1.0], &"look_right": [JOY_AXIS_RIGHT_X, 1.0],
	&"look_up": [JOY_AXIS_RIGHT_Y, -1.0], &"look_down": [JOY_AXIS_RIGHT_Y, 1.0],
}
const PAD_BUTTONS := {
	&"jump": JOY_BUTTON_A, &"crouch": JOY_BUTTON_B, &"switch_hero": JOY_BUTTON_Y,
	&"switch_camera": JOY_BUTTON_RIGHT_SHOULDER, &"sprint": JOY_BUTTON_LEFT_STICK,
	&"pause_game": JOY_BUTTON_START,
	&"interact": JOY_BUTTON_X,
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
	for action: StringName in PAD:
		if not InputMap.has_action(action):
			InputMap.add_action(action, .18)
		var axis := InputEventJoypadMotion.new()
		axis.axis = PAD[action][0]
		axis.axis_value = PAD[action][1]
		InputMap.action_add_event(action, axis)
	for action: StringName in PAD_BUTTONS:
		var button := InputEventJoypadButton.new()
		button.button_index = PAD_BUTTONS[action]
		InputMap.action_add_event(action, button)

func movement() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
