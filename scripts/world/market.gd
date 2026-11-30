extends Node3D

const Prop = preload("res://scripts/world/prop.gd")
const CREAM := Color("f5e2b9")
const TEAL := Color("267f76")
const INK := Color("203b43")
const CORAL := Color("ea9069")
const GOLD := Color("ffe3a0")
const FLOOR := Color("b7b79e")
const WATER_PRICE := 3
const SNACK_PRICE := 5

func _ready() -> void:
	# The two front wall sections leave a physical, step-free doorway.
	Prop.box(self, Vector3(0, .045, 0), Vector3(8.9, .15, 6.9), FLOOR, true)
	Prop.box(self, Vector3(0, .05, 3.67), Vector3(1.8, .14, .65), TEAL, true)
	for side: float in [-1.0, 1.0]:
		Prop.box(self, Vector3(side * 4.4, 1.75, 0), Vector3(.2, 3.4, 6.95), CREAM, true)
		Prop.box(self, Vector3(side * 2.66, .53, 3.38), Vector3(3.5, .83, .22), TEAL, true)
		Prop.box(self, Vector3(side * 2.66, 2.21, 3.38), Vector3(3.5, .15, .24), TEAL, true)
		# Clear windows still block the player; only the central door is walkable.
		var pane := Prop.box(self, Vector3(side * 2.66, 1.57, 3.38), Vector3(3.5, 1.27, .06), Color(.55, .85, .82, .20), true)
		(pane.mesh.material as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for mullion: float in [-1.69, 0, 1.69]:
			Prop.box(self, Vector3(side * 2.66 + mullion, 1.59, 3.43), Vector3(.085, 1.31, .12), TEAL)
	Prop.box(self, Vector3(0, 1.75, -3.42), Vector3(8.9, 3.4, .22), CREAM, true)
	Prop.box(self, Vector3(0, 2.91, 3.37), Vector3(8.9, 1.28, .23), CREAM, true)
	Prop.box(self, Vector3(0, 3.49, 0), Vector3(9.15, .20, 7.08), TEAL, true)
	Prop.box(self, Vector3(0, 2.87, 3.53), Vector3(4.5, .66, .12), INK)
	Prop.sign(self, Vector3(0, 2.91, 3.60), "TIDELINE MARKET", 60, .0064, GOLD)
	for i in range(19):
		Prop.box(self, Vector3((i - 9) * .465, 2.42, 3.88), Vector3(.466, .12, 1.02), TEAL if i % 2 == 0 else CREAM)
	for x: float in [-2.5, 0.0, 2.5]:
		Prop.box(self, Vector3(x, 3.32, -.65), Vector3(1.62, .07, .3), GOLD, false, true)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, 3.08, -.65)
		lamp.omni_range = 5.2
		lamp.light_energy = .75
		lamp.light_color = Color("ffe7c2")
		add_child(lamp)
	for i in range(8):
		Prop.box(self, Vector3(-3.94 + 1.12 * i, .123, .4), Vector3(.53, .007, 5.42), Color("d6c4a4"))
	Prop.box(self, Vector3(1.62, .62, -1.28), Vector3(2.9, 1.0, .77), TEAL, true)
	Prop.box(self, Vector3(1.62, 1.15, -1.28), Vector3(3, .11, .91), CREAM)
	Prop.box(self, Vector3(2.45, 1.32, -1.31), Vector3(.43, .24, .32), INK)
	Prop.sign(self, Vector3(1.6, .73, -.88), "CHECKOUT  •  SNACK $5", 40, .00285)
	for level in range(3):
		var y := .43 + level * .55
		Prop.box(self, Vector3(-2.47, y, -2.74), Vector3(2.5, .12, .72), INK, true)
		for i in range(7):
			Prop.box(self, Vector3(-3.46 + .32*i, y + .19, -2.62), Vector3(.22, .27, .24), [CORAL, GOLD, TEAL][(i + level) % 3])
	Prop.sign(self, Vector3(-2.5, 2.22, -3.28), "COASTAL SUPPLIES", 45, .004)
	var vending := Vector3(-2.42, 0, 2.21)
	Prop.box(self, vending + Vector3(0, 1.12, 0), Vector3(.98, 1.98, .58), CORAL, true)
	Prop.box(self, vending + Vector3(0, 1.38, -.301), Vector3(.76, .93, .025), INK)
	for i in range(3):
		for j in range(2):
			Prop.box(self, vending + Vector3(-.23 + .23*i, 1.16 + .31*j, -.322), Vector3(.11, .21, .035), GOLD, false, true)
	Prop.box(self, vending + Vector3(0, .51, -.302), Vector3(.46, .15, .035), INK)
	var label_node := Node3D.new()
	label_node.position = vending + Vector3(0, 1.94, -.326)
	label_node.rotation.y = PI
	add_child(label_node)
	Prop.sign(label_node, Vector3.ZERO, "WATER $3", 38, .0033)

func offer(where: Vector3) -> String:
	var point := to_local(where)
	if point.z < -3.24 or point.z > 3.18 or absf(point.x) > 4.24 or absf(point.y) > .75:
		return ""
	if Vector2(point.x - 1.62, point.z + .44).length() < 1.22:
		return "snack"
	if Vector2(point.x + 2.42, point.z - 1.50).length() < .94:
		return "water"
	return ""
