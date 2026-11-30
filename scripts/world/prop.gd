extends RefCounted

static func box(parent: Node3D, at: Vector3, size: Vector3, color: Color, solid := false, glow := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if glow:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = .32
	mesh.material = material
	part.mesh = mesh
	part.position = at
	parent.add_child(part)
	if solid:
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collider.shape = shape
		body.add_child(collider)
		part.add_child(body)
	return part

static func sign(parent: Node3D, at: Vector3, text: String, pixels: int, scale_m: float, color := Color("fff0cc")) -> void:
	var label := Label3D.new()
	label.position = at
	label.text = text
	label.font_size = pixels
	label.outline_size = 0
	label.pixel_size = scale_m
	label.modulate = color
	parent.add_child(label)
