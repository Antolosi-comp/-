extends CharacterBody3D

const Prop = preload("res://scripts/world/prop.gd")
const HOME := Vector3(-3, .06, 2)
const HEADING := PI / 2
const TRACK: Array[Vector3] = [Vector3(-.92, .34, -1.26), Vector3(.92, .34, -1.26), Vector3(-.92, .34, 1.25), Vector3(.92, .34, 1.25)]
var shell := Node3D.new()
var wheels: Array[Node3D] = []
var panels: Array[MeshInstance3D] = []
var speed := 0.0
var damage := 0.0
var contacts := 0
var road_height := 0.0
var drifting := false

var audio: AudioStreamPlayer3D
var phase := 0.0

func _ready() -> void:
	position = HOME
	rotation.y = HEADING
	collision_layer = 4
	collision_mask = 1 | 2
	floor_snap_length = .21
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.82, .96, 3.91)
	var hit := CollisionShape3D.new()
	hit.shape = shape
	# The hull is a bump stop; the tires normally carry the chassis.
	hit.position.y = .67
	add_child(hit)
	add_child(shell)
	var paint := Color("ef8a5b")
	var trim := Color("2b474f")
	panels.append(Prop.box(shell, Vector3(0,.59,0), Vector3(1.96,.49,4.16), paint))
	panels.append(Prop.box(shell, Vector3(0,.84,-1.37), Vector3(1.84,.18,1.29), paint.lightened(.08)))
	Prop.box(shell, Vector3(0,1.04,.29), Vector3(1.66,.48,1.94), trim)
	Prop.box(shell, Vector3(0,1.31,.35), Vector3(1.72,.13,1.72), Color("f4dec0"))
	for end: float in [-1.0, 1.0]:
		Prop.box(shell, Vector3(0,.42,end*2.08), Vector3(1.92,.15,.15), trim)
		for side: float in [-1.0, 1.0]:
			Prop.box(shell, Vector3(side*.71,.65,end*2.09), Vector3(.36,.18,.13), Color("fff0bf") if end < 0 else Color("ff584e"), false, true)
		Prop.box(shell, Vector3(0,.56,end*2.17), Vector3(.40,.13,.02), Color("efe2c7"))
	for at in TRACK:
		var wheel := Node3D.new()
		wheel.position = at
		add_child(wheel)
		wheels.append(wheel)
		_cylinder(wheel, .34, .22, Color("203239"))
		_cylinder(wheel, .194, .235, Color("b9d7d4"))
		_cylinder(wheel, .078, .244, trim)
	if DisplayServer.get_name() != "headless":
		audio = AudioStreamPlayer3D.new()
		var stream := AudioStreamGenerator.new()
		stream.mix_rate = 22050
		stream.buffer_length = .12
		audio.stream = stream
		audio.volume_db = -20
		audio.max_distance = 24
		add_child(audio)
		audio.play()

func _cylinder(wheel: Node3D, radius: float, width: float, color: Color) -> void:
	var part := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = width
	mesh.radial_segments = 18
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	part.mesh = mesh
	part.rotation.z = PI/2
	wheel.add_child(part)

func step(delta: float, input: Vector2, handbrake: bool, occupied: bool) -> void:
	_suspension(delta, input.x)
	var throttle := -input.y if occupied else 0.0
	var forward := -basis.z
	var lateral := basis.x
	var planar := Vector3(velocity.x, 0, velocity.z)
	var longitudinal := planar.dot(forward)
	var slip := planar.dot(lateral)
	if contacts > 0 or is_on_floor():
		var limit := lerpf(20.0, 8.0, damage/100.0) if throttle >= 0 else 6.2
		if absf(throttle) > .04:
			longitudinal = move_toward(longitudinal, throttle * limit, delta * (22.0 if throttle*longitudinal < -.3 else 7.5))
		else:
			longitudinal = move_toward(longitudinal, 0, delta * (2.9 if occupied else 14.0))
		if handbrake:
			longitudinal = move_toward(longitudinal, 0, delta * 4.1)
		var steering := input.x * clampf(absf(longitudinal)/2.0, 0, 1) * (1.65 if handbrake else 1.1)
		if occupied and absf(steering) > .001:
			var turn := -steering * signf(longitudinal) * delta
			# Check the swept hull even when a turn would pivot it into a wall.
			var probe := global_transform.rotated_local(Vector3.UP, turn)
			if not test_move(probe, Vector3.UP * .015):
				rotation.y += turn
		planar = forward * longitudinal + lateral * slip
		forward = -basis.z
		lateral = basis.x
		slip = move_toward(planar.dot(lateral), 0, delta * (1.1 if handbrake else 21.0))
		planar = forward * planar.dot(forward) + lateral * slip
	drifting = handbrake and absf(slip) > .45 and planar.length() > 2.0
	var acceleration := -18.0
	if contacts > 0:
		var compression := road_height + .055 - global_position.y
		acceleration += clampf(18.0 + 145.0 * compression - velocity.y * 17.0, 0.0, 72.0) * minf(contacts * .5, 1.0)
	velocity = Vector3(planar.x, velocity.y + delta * acceleration, planar.z)
	move_and_slide()
	for i in range(get_slide_collision_count()):
		var crash := get_slide_collision(i)
		var impact := -planar.dot(crash.get_normal())
		if absf(crash.get_normal().y) < .45 and impact > 3.4:
			damage = minf(100, damage + (impact-3.4)*2.65)
			break
	speed = Vector2(velocity.x, velocity.z).length()
	shell.rotation.z = lerpf(shell.rotation.z, clampf(input.x*speed*.009, -.16, .16), delta*8)
	shell.rotation.x = lerpf(shell.rotation.x, throttle*.048, delta*6)
	panels[1].rotation.x = -damage*.0024
	(panels[0].mesh.material as StandardMaterial3D).albedo_color = Color("ef8a5b").darkened(damage*.004)
	if position.y < -3:
		position = HOME
		rotation.y = HEADING
		velocity = Vector3.ZERO
		speed = 0
	_sound(occupied, absf(throttle))

func _suspension(delta: float, steer: float) -> void:
	contacts = 0
	road_height = 0.0
	var travel := 0.0
	for i in range(wheels.size()):
		var at := TRACK[i]
		var start := to_global(Vector3(at.x, .67, at.z))
		var query := PhysicsRayQueryParameters3D.create(start, start - Vector3.UP * 1.08, 1, [get_rid()])
		var ground := get_world_3d().direct_space_state.intersect_ray(query)
		var target := .19
		if not ground.is_empty():
			contacts += 1
			var point: Vector3 = ground.position
			road_height += point.y
			target = clampf(point.y - global_position.y + .34, .17, .52)
		wheels[i].position.y = lerpf(wheels[i].position.y, target, minf(1, delta*16))
		wheels[i].rotation.y = lerpf(wheels[i].rotation.y, -steer*.32 if i < 2 else 0.0, delta*10)
		travel += target - .34
	if contacts > 0:
		road_height /= contacts
	shell.position.y = lerpf(shell.position.y, travel*.18, delta*11)

func _sound(occupied: bool, throttle: float) -> void:
	if audio == null:
		return
	var playback := audio.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	for i in range(playback.get_frames_available()):
		phase = fmod(phase + TAU * (32.0 + 4.3 * speed + throttle*15.0) / 22050.0, TAU)
		var sample := (.56*sin(phase)+.21*sin(phase*2)+.10*sin(phase*4)) * (.43 if occupied else .06)
		playback.push_frame(Vector2(sample,sample))
