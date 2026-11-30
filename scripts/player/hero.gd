extends CharacterBody3D

const STAND := 1.76
const CROUCH := 1.12
const RADIUS := 0.29
const WORLD := 1
const HEROES := 2
var inventory: Dictionary = {}
var yaw := 0.0
var pitch := 0.0
var crouched := false
var swimming := false
var stride := 0.0
var vault_time := 0.0
var vault_direction := Vector3.ZERO
var spawn: Vector3
var capsule := CapsuleShape3D.new()
var collider := CollisionShape3D.new()
var art := Node3D.new()
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []

func setup(where: Vector3, color: Color) -> void:
	spawn = where
	position = where
	collision_layer = HEROES
	collision_mask = WORLD | HEROES | 4
	floor_snap_length = 0.28
	capsule.radius = RADIUS
	collider.shape = capsule
	add_child(collider)
	_set_height(STAND)
	add_child(art)
	var skin := Color("ca8b63")
	_box(art, Vector3(0, 1.24, 0), Vector3(.46, .43, .25), color)
	_box(art, Vector3(0, 1.60, 0), Vector3(.24, .27, .23), skin)
	_box(art, Vector3(0, 1.74, .025), Vector3(.26, .09, .26), Color("312c35"))
	for side: float in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(side * .12, .94, 0)
		art.add_child(leg)
		_box(leg, Vector3(0, -.41, 0), Vector3(.19, .82, .21), Color("354e64"))
		_box(leg, Vector3(0, -.87, -.045), Vector3(.19, .13, .31), Color("eee3cd"))
		legs.append(leg)
		var arm := Node3D.new()
		arm.position = Vector3(side * .31, 1.46, 0)
		art.add_child(arm)
		_box(arm, Vector3(0, -.13, 0), Vector3(.14, .26, .18), color)
		_box(arm, Vector3(0, -.35, 0), Vector3(.12, .24, .14), skin)
		arms.append(arm)

func _box(parent: Node3D, where: Vector3, size: Vector3, color: Color) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.size = size
	mesh.material = material
	part.mesh = mesh
	part.position = where
	parent.add_child(part)

func _set_height(height: float) -> void:
	capsule.height = height
	collider.position.y = height * .5

func toggle_crouch() -> void:
	if swimming or (crouched and not _room_to_stand()):
		return
	crouched = not crouched
	_set_height(CROUCH if crouched else STAND)

func _room_to_stand() -> bool:
	var probe := CapsuleShape3D.new()
	probe.radius = RADIUS - .035
	probe.height = STAND - .10
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.exclude = [get_rid()]
	query.collision_mask = WORLD | HEROES
	query.transform.origin = global_position + Vector3.UP * (STAND * .5 + .08)
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func step(delta: float, move: Vector2, sprint: bool, jump: bool, in_water: bool) -> void:
	swimming = in_water
	if swimming and crouched and _room_to_stand():
		crouched = false
		_set_height(STAND)
	var direction := Vector3(move.x, 0, move.y).rotated(Vector3.UP, yaw)
	var speed := 2.4
	if sprint:
		speed = 6.8
	elif move.length() > .76:
		speed = 4.1
	if swimming:
		speed = 2.8
	elif crouched:
		speed = 1.45
	var accel := (19.0 if is_on_floor() or swimming else 8.0) * delta
	velocity.x = move_toward(velocity.x, direction.x * speed, accel)
	velocity.z = move_toward(velocity.z, direction.z * speed, accel)
	if swimming:
		vault_time = 0.0
		var float_y := -1.22
		var target := clampf((float_y - position.y) * 4.0, -2.4, 3.0)
		velocity.y = move_toward(velocity.y, 3.5 if jump else target, 11.0 * delta)
	elif jump and is_on_floor() and not crouched:
		velocity.y = 5.2
		if direction.length_squared() > .2 and _can_vault(direction.normalized()):
			velocity.y = 6.8
			vault_time = .46
			vault_direction = direction.normalized()
	else:
		velocity.y -= 16.0 * delta
	if vault_time > 0.0:
		var boost := 2.4 if vault_time > .29 else 5.7
		velocity.x = vault_direction.x * boost
		velocity.z = vault_direction.z * boost
		vault_time = maxf(0, vault_time - delta)
	move_and_slide()
	if position.y < -7.0:
		position = spawn
		velocity = Vector3.ZERO
		vault_time = 0.0
	var planar := Vector2(velocity.x, velocity.z).length()
	if direction.length_squared() > .02:
		art.rotation.y = lerp_angle(art.rotation.y, atan2(-direction.x, -direction.z), minf(delta * 13, 1))
	art.scale.y = lerpf(art.scale.y, CROUCH / STAND if crouched else 1.0, minf(delta * 12, 1))
	stride += delta * planar * 3.0
	var swing := sin(stride) * minf(planar / 5.0, .85)
	for i in range(2):
		legs[i].rotation.x = swing * (1.0 if i == 0 else -1.0)
		arms[i].rotation.x = -legs[i].rotation.x if not swimming else -1.0 + legs[i].rotation.x

func _can_vault(direction: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var start := global_position + Vector3.UP * .28
	var low := PhysicsRayQueryParameters3D.create(start, start + direction * .82, WORLD, [get_rid()])
	var high := PhysicsRayQueryParameters3D.create(start + Vector3.UP * .74, start + Vector3.UP * .74 + direction * 1.15, WORLD, [get_rid()])
	return not space.intersect_ray(low).is_empty() and space.intersect_ray(high).is_empty()
