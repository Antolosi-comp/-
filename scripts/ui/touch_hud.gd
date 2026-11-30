extends Control

const INK := Color("fff0d7")
const TEAL := Color("85dbce")
const PANEL := Color(.025, .08, .11, .91)
const BUTTONS := [&"jump", &"sprint", &"crouch", &"switch_camera", &"switch_hero", &"pause_game", &"interact"]
const LABELS := ["JUMP", "SPRINT", "DUCK", "CAM", "HERO", "II", "USE"]
var touch_mode := false
var move := Vector2.ZERO
var sprinting := false
var paused := false
var hero_label := "MARA"
var in_bodycam := false
var stance := "ON FOOT"
var driving := false
var prompt := ""
var notice := ""
var info := ""
var using_pad := false
var stick_id := -1
var look_id := -1
var sprint_id := -1
var start := Vector2.ZERO
var aim := Vector2.ZERO
var actions: Array[StringName] = []

func _ready() -> void:
	touch_mode = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	resized.connect(queue_redraw)
	get_window().focus_exited.connect(_clear)

func describe(hero: String, bodycam: bool, crouched: bool, swimming: bool) -> void:
	var next := "SWIMMING" if swimming else ("CROUCH" if crouched else "ON FOOT")
	if hero_label == hero and in_bodycam == bodycam and stance == next:
		return
	hero_label = hero
	in_bodycam = bodycam
	stance = next
	queue_redraw()

func set_paused(value: bool) -> void:
	paused = value
	_clear()

func describe_activity(in_car: bool, hint: String, feedback: String, inventory: Dictionary, speed: float, damage: float, sliding: bool) -> void:
	var line := "%02d km/h   ·   DAMAGE %d%%" % [roundi(speed * 3.6), roundi(damage)] if in_car else "$%d   ·   WATER %d   ·   SNACK %d" % [inventory.cash, inventory.get("water", 0), inventory.get("snack", 0)]
	if in_car and sliding:
		line += "   ·   DRIFT"
	if driving == in_car and prompt == hint and notice == feedback and info == line:
		return
	driving = in_car
	prompt = hint
	notice = feedback
	info = line
	queue_redraw()

func _clear() -> void:
	stick_id = -1
	look_id = -1
	sprint_id = -1
	move = Vector2.ZERO
	aim = Vector2.ZERO
	sprinting = false
	actions.clear()
	queue_redraw()

func pop_actions() -> Array[StringName]:
	var result := actions.duplicate()
	actions.clear()
	return result

func pop_look() -> Vector2:
	var result := aim
	aim = Vector2.ZERO
	return result

func _button(i: int) -> Vector2:
	var r := _radius()
	var points := [Vector2(size.x - 1.35*r, size.y - 2.25*r), Vector2(size.x - 3.0*r, size.y - 1.18*r), Vector2(size.x - 1.35*r, size.y - .92*r), Vector2(size.x - 3.08*r, .88*r), Vector2(size.x - 4.57*r, .88*r), Vector2(size.x - 1.56*r, .88*r), Vector2(size.x - 1.35*r, size.y - 3.64*r)]
	return points[i]

func _show_button(i: int) -> bool:
	if paused:
		return i == 5
	if i == 6:
		return not prompt.is_empty()
	return not driving or i in [1, 3, 5]

func _radius() -> float:
	return clampf(minf(size.x, size.y) * .081, 32.0, 54.0)

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and not using_pad:
		using_pad = true
		queue_redraw()
	elif event is InputEventKey and event.pressed and using_pad:
		using_pad = false
		queue_redraw()
	if not touch_mode:
		return
	if event is InputEventScreenTouch:
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if not event.pressed or event.canceled:
			if event.index == look_id:
				look_id = -1
			if event.index == stick_id:
				stick_id = -1
				move = Vector2.ZERO
			if event.index == sprint_id:
				sprint_id = -1
				sprinting = false
		else:
			var claimed := false
			for i in range(BUTTONS.size()):
				if _show_button(i) and at.distance_to(_button(i)) < _radius() * .61:
					claimed = true
					if i == 5:
						GameManager.set_paused(not paused)
					elif i == 1 and sprint_id < 0:
						sprint_id = event.index
						sprinting = true
					else:
						actions.append(BUTTONS[i])
					break
			if not paused and not claimed:
				if at.x < size.x * .48 and at.y > size.y * .36 and stick_id < 0:
					stick_id = event.index
					start = at
				elif at.x >= size.x * .48 and look_id < 0:
					look_id = event.index
			get_viewport().set_input_as_handled()
		queue_redraw()
	elif event is InputEventScreenDrag and not paused:
		if event.index == stick_id:
			var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
			var raw := (at - start) / (_radius() * 1.28)
			move = raw.normalized() * clampf((raw.length() - .08) / .92, 0, 1)
		elif event.index == look_id:
			aim += event.relative
		get_viewport().set_input_as_handled()
		queue_redraw()

func _draw() -> void:
	var r := _radius()
	var compact := size.x < 640.0
	var panel_width := 245.0 if touch_mode else 420.0
	if compact and touch_mode:
		panel_width = minf(195.0, size.x * .49)
	_box(Rect2(20, 17, panel_width, 97 if not touch_mode else 79), PANEL)
	_text(Vector2(33, 43), "COASTAL CITY  /  04", 16 if not compact else 12, INK)
	_text(Vector2(33, 65), "%s  /  %s  /  %s" % [hero_label, ("HOOD" if in_bodycam else "CHASE") if driving else ("BODYCAM" if in_bodycam else "THIRD PERSON"), "COUPE" if driving else stance], 11 if not compact else 8, TEAL)
	_text(Vector2(33, 84), info, 10, INK)
	if not touch_mode:
		var controls := "WASD DRIVE   ·   SPACE HANDBRAKE   ·   C CAMERA" if driving else "WASD MOVE   ·   C CAMERA   ·   TAB HERO   ·   ESC PAUSE"
		if using_pad:
			controls = "L STICK DRIVE   ·   A HANDBRAKE   ·   RB CAMERA" if driving else "L STICK MOVE   ·   RB CAMERA   ·   Y HERO   ·   START PAUSE"
		_text(Vector2(33, 101), controls, 10, INK)
	if not paused and (not prompt.is_empty() or not notice.is_empty()):
		var point := Vector2(size.x*.5, size.y*.77 if not touch_mode else size.y*.62)
		_box(Rect2(point - Vector2(118, 21), Vector2(236, 42)), PANEL)
		var key := "USE" if touch_mode else ("X" if using_pad else "E")
		_center(point, (key + "   /   " + prompt) if notice.is_empty() else notice, 14, INK)
	if in_bodycam and not driving and not paused:
		var mid := size * .5
		draw_circle(mid, 2, Color(1, 1, 1, .56), true, -1, true)
		var tag := Vector2(size.x - 108, 122 if touch_mode else 33)
		draw_circle(tag, 4, Color("f27259"), true, -1, true)
		_text(tag + Vector2(11, 4), "BODYCAM", 11, INK)
	if paused:
		draw_rect(Rect2(Vector2.ZERO, size), Color(.015, .035, .05, .58))
		_box(Rect2(size * .5 - Vector2(105, 39), Vector2(210, 78)), PANEL)
		_center(size * .5 - Vector2(0, 8), "PAUSED", 23, INK)
		_center(size * .5 + Vector2(0, 19), "Tap II to resume" if touch_mode else "Esc / Start to resume", 13, TEAL)
	if not touch_mode:
		return
	if not paused:
		var base := start if stick_id >= 0 else Vector2(20 + r * 1.18, size.y - 20 - r * 1.18)
		draw_circle(base, r * 1.02, Color(.03, .10, .13, .47), true, -1, true)
		draw_arc(base, r, 0, TAU, 48, Color(TEAL, .65), 1.8, true)
		draw_circle(base + move * r * .62, r * .31, Color(TEAL, .86), true, -1, true)
		if not driving and look_id < 0 and size.x >= 450:
			_center(Vector2(size.x * .76, size.y * .58), "SWIPE TO LOOK", 10, Color(INK, .76))
	for i in range(BUTTONS.size()):
		if not _show_button(i):
			continue
		var center := _button(i)
		draw_circle(center, r * .59, Color(TEAL, .83) if i == 1 and sprinting else Color(.04, .12, .16, .78), true, -1, true)
		draw_arc(center, r * .59, 0, TAU, 36, Color(TEAL, .7), 1.5, true)
		var label: String = LABELS[i]
		if driving and i == 1:
			label = "BRAKE"
		elif i == 0 and stance == "SWIMMING":
			label = "RISE"
		elif i == 2 and stance == "CROUCH":
			label = "STAND"
		_center(center, label, 11 if r > 40 else 9, INK)

func _box(rect: Rect2, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(8)
	draw_style_box(style, rect)

func _text(at: Vector2, value: String, px: int, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _center(at: Vector2, value: String, px: int, color: Color) -> void:
	var length := ThemeDB.fallback_font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_text(at + Vector2(-length * .5, px * .34), value, px, color)
