extends Node3D

const Hero = preload("res://scripts/player/hero.gd")
const TouchHUD = preload("res://scripts/ui/touch_hud.gd")
const Coupe = preload("res://scripts/vehicle/coupe.gd")
const Market = preload("res://scripts/world/market.gd")
const NAMES := ["MARA", "NICO"]
var heroes: Array[Hero] = []
var index := 0
var bodycam := false
var commands: Dictionary = {}
var look := Vector2.ZERO
var car := Coupe.new()
var market := Market.new()
var driving := false
var notice := ""
var notice_timer := 0.0
@onready var rig: Node3D = $Rig
@onready var arm: SpringArm3D = $Rig/Shoulder
@onready var shoulder: Camera3D = $Rig/Shoulder/ThirdPerson
@onready var chest: Camera3D = $Rig/Bodycam
@onready var overlay: TouchHUD = $HUD/Overlay

func _ready() -> void:
	for i in range(2):
		var hero := Hero.new()
		hero.name = NAMES[i]
		hero.setup([Vector3(-7, .18, 6.6), Vector3(11, .18, 5.5)][i], [Color("d46749"), Color("398c82")][i])
		hero.inventory["cash"] = 20
		add_child(hero)
		heroes.append(hero)
		arm.add_excluded_object(hero.get_rid())
	car.name = "Coupe"
	add_child(car)
	market.name = "TidelineMarket"
	market.position = Vector3(2, 0, -10.44)
	add_child(market)
	_fixture(Vector3(-2.7, .21, 8.5), Vector3(2.8, .90, .63), Color("d69f6a"))
	_fixture(Vector3(2.0, -.58, 18.3), Vector3(5.3, .22, 6.0), Color("ab805e"), true, .24)
	_fixture(Vector3(4, -2.0, 25.5), Vector3(32, .26, 19), Color("beaf83"))
	_fixture(Vector3(4, -.62, 25.55), Vector3(32, .06, 19), Color(.10, .62, .67, .55), false)
	GameManager.pause_changed.connect(_pause_changed)
	_update_camera()
	_update_rig(1.0)
	_pause_changed(get_tree().paused)

func _fixture(where: Vector3, size: Vector3, color: Color, solid := true, tilt := 0.0) -> void:
	var fixture := StaticBody3D.new()
	fixture.position = where
	fixture.rotation.x = tilt
	var model := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if not solid:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.material = material
	model.mesh = mesh
	fixture.add_child(model)
	if solid:
		var hit := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		hit.shape = box
		fixture.add_child(hit)
	add_child(fixture)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look += event.screen_relative * .0022
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not overlay.touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for action: StringName in [&"jump", &"crouch", &"switch_camera", &"switch_hero", &"interact"]:
		if event.is_action_pressed(action) and not event.is_echo():
			commands[action] = true
			get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
	for action: StringName in overlay.pop_actions():
		commands[action] = true
	if commands.has(&"switch_hero") and not driving:
		index = 1 - index
		notice_timer = 0
		_update_camera()
		_update_rig(1.0)
	if commands.has(&"switch_camera"):
		bodycam = not bodycam
		_update_camera()
	var hero := heroes[index]
	if commands.has(&"interact"):
		_interact(hero)
	var aim := look + overlay.pop_look() * .004 + Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down") * 2.5 * delta
	look = Vector2.ZERO
	hero.yaw = wrapf(hero.yaw - aim.x, -PI, PI)
	hero.pitch = clampf(hero.pitch - aim.y, -1.08, 1.02)
	if commands.has(&"crouch") and not driving:
		hero.toggle_crouch()
	var touch: Vector2 = overlay.move
	var move: Vector2 = (InputManager.movement() + touch).limit_length()
	if Input.is_action_pressed(&"walk"):
		move *= .72
	var sprint: bool = Input.is_action_pressed(&"sprint") or overlay.sprinting
	var jump := commands.has(&"jump")
	var brake: bool = driving and (Input.is_action_pressed(&"jump") or overlay.sprinting or jump)
	car.step(delta, move if driving else Vector2.ZERO, brake, driving)
	for candidate in heroes:
		if candidate == hero and driving:
			candidate.position = car.position
			continue
		var point := candidate.position
		var water := absf(point.x - 4.0) < 15.8 and point.z > 16.04 and point.z < 34.85 and point.y < -.67
		candidate.step(delta, move if candidate == hero else Vector2.ZERO, sprint and candidate == hero, jump and candidate == hero, water)
	commands.clear()
	_update_rig(minf(1, delta * 18))
	overlay.describe(NAMES[index], bodycam, hero.crouched, hero.swimming)
	notice_timer = maxf(notice_timer - delta, 0)
	var hint := _hint(hero)
	overlay.describe_activity(driving, hint, notice if notice_timer > 0 else "", hero.inventory, car.speed, car.damage, car.drifting)

func _update_camera() -> void:
	for i in range(heroes.size()):
		heroes[i].art.visible = i != index or (not bodycam and not driving)
	if bodycam:
		chest.make_current()
	else:
		shoulder.make_current()
	overlay.describe(NAMES[index], bodycam, heroes[index].crouched, heroes[index].swimming)

func _update_rig(weight: float) -> void:
	var hero := heroes[index]
	arm.spring_length = 6.4 if driving else 4.3
	if driving:
		rig.position = rig.position.lerp(car.position + Vector3.UP * (1.29 if bodycam else 1.95), weight)
		rig.rotation = Vector3(-.025 if bodycam else -.23, car.rotation.y, 0)
		chest.position = Vector3(-.35, .09, -1.18)
		chest.rotation.z = car.shell.rotation.z * .4
		return
	chest.position = Vector3(0, -.14, -.18)
	var height := .98 if hero.crouched else 1.57
	var planar := Vector2(hero.velocity.x, hero.velocity.z).length()
	var motion := minf(planar / 6.8, 1.0)
	var bob := .036 * sin(hero.stride * 2.0) * motion if bodycam else 0.0
	rig.position = rig.position.lerp(hero.position + Vector3.UP * (height + bob), weight)
	rig.rotation = Vector3(hero.pitch if bodycam else hero.pitch - .14, hero.yaw, 0)
	chest.rotation.z = .033 * sin(hero.stride) * motion

func _hint(hero: Hero) -> String:
	if driving:
		return "Exit coupe" if car.speed < 1.9 else "Slow down to exit"
	match market.offer(hero.position):
		"water": return "Buy water · $3"
		"snack": return "Buy snack · $5"
	var local := car.to_local(hero.position)
	if absf(local.x) < 2.22 and absf(local.z) < 2.42 and absf(local.y) < .75 and car.speed < 1.5:
		return "Enter coupe"
	return ""

func _interact(hero: Hero) -> void:
	if driving:
		if car.speed >= 1.9:
			_flash("Stop the car before exiting")
			return
		for side: float in [-1.0, 1.0]:
			var edge := car.to_global(Vector3(side * 1.53, 0, .15))
			var space := get_world_3d().direct_space_state
			var ray := PhysicsRayQueryParameters3D.create(edge + Vector3.UP * .48, edge - Vector3.UP * .55, 1)
			var support := space.intersect_ray(ray)
			if support.is_empty() or support.normal.y < .72:
				continue
			var floor_point: Vector3 = support.position
			var probe := PhysicsShapeQueryParameters3D.new()
			probe.shape = hero.capsule
			probe.transform.origin = floor_point + Vector3.UP * (hero.capsule.height * .5 + .065)
			probe.collision_mask = 1 | 2 | 4
			probe.exclude = [hero.get_rid()]
			if not space.intersect_shape(probe, 1).is_empty():
				continue
			driving = false
			arm.remove_excluded_object(car.get_rid())
			hero.position = floor_point + Vector3.UP * .06
			hero.velocity = Vector3.ZERO
			hero.yaw = car.rotation.y
			hero.pitch = 0
			hero.collision_layer = Hero.HEROES
			hero.collision_mask = Hero.WORLD | Hero.HEROES | 4
			_update_camera()
			return
		_flash("No room to exit")
		return
	var item := market.offer(hero.position)
	if not item.is_empty():
		var price := Market.WATER_PRICE if item == "water" else Market.SNACK_PRICE
		if hero.inventory["cash"] < price:
			_flash("Not enough cash")
			return
		hero.inventory["cash"] -= price
		hero.inventory[item] = int(hero.inventory.get(item, 0)) + 1
		_flash("Purchased " + item)
		return
	if _hint(hero) == "Enter coupe":
		driving = true
		hero.velocity = Vector3.ZERO
		hero.collision_layer = 0
		hero.collision_mask = 0
		arm.add_excluded_object(car.get_rid())
		_update_camera()

func _flash(message: String) -> void:
	notice = message
	notice_timer = 2.0

func _pause_changed(paused: bool) -> void:
	commands.clear()
	look = Vector2.ZERO
	overlay.set_paused(paused)
	if not overlay.touch_mode and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
