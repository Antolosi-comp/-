extends Node3D

const KIT: Dictionary = {
	"road": [preload("res://assets/models/streets/road_lod0.glb"), preload("res://assets/models/streets/road_lod1.glb"), preload("res://assets/models/streets/road_lod2.glb")],
	"sidewalk": [preload("res://assets/models/streets/sidewalk_lod0.glb"), preload("res://assets/models/streets/sidewalk_lod1.glb"), preload("res://assets/models/streets/sidewalk_lod2.glb")],
	"deco_hotel": [preload("res://assets/models/buildings/deco_hotel_lod0.glb"), preload("res://assets/models/buildings/deco_hotel_lod1.glb"), preload("res://assets/models/buildings/deco_hotel_lod2.glb")],
	"corner_market": [preload("res://assets/models/buildings/corner_market_lod0.glb"), preload("res://assets/models/buildings/corner_market_lod1.glb"), preload("res://assets/models/buildings/corner_market_lod2.glb")],
	"coastal_tower": [preload("res://assets/models/buildings/coastal_tower_lod0.glb"), preload("res://assets/models/buildings/coastal_tower_lod1.glb"), preload("res://assets/models/buildings/coastal_tower_lod2.glb")],
	"palm": [preload("res://assets/models/nature/palm_lod0.glb"), preload("res://assets/models/nature/palm_lod1.glb"), preload("res://assets/models/nature/palm_lod2.glb")],
	"coupe": [preload("res://assets/models/vehicles/coupe_lod0.glb"), preload("res://assets/models/vehicles/coupe_lod1.glb"), preload("res://assets/models/vehicles/coupe_lod2.glb")],
	"pedestrian": [preload("res://assets/models/characters/pedestrian_lod0.glb"), preload("res://assets/models/characters/pedestrian_lod1.glb"), preload("res://assets/models/characters/pedestrian_lod2.glb")],
}
const LOD_NEAR: float = 34.0
const LOD_MID: float = 57.0

@onready var camera: Camera3D = $Camera3D
@onready var caption: Label = $HUD/Layout/Panel/Stack/Caption

var overview: bool = true
@export var demo_mode: bool = true

func _ready() -> void:
	for x: float in [-12.0, 0.0, 12.0, 24.0]:
		_place("road", Vector3(x, 0, 0), 90)
		_place("sidewalk", Vector3(x, 0, -5.5), 90)
		_place("sidewalk", Vector3(x, 0, 5.5), -90)
	_place("deco_hotel", Vector3(-8, 0, -10.7))
	if demo_mode:
		_place("corner_market", Vector3(2, 0, -10.7))
	_place("coastal_tower", Vector3(12, 0, -11.1))
	for x: float in [-13.0, -1.0, 9.0, 19.0]:
		_place("palm", Vector3(x, 0.12, 5.8), x * 17.0)
	_place("palm", Vector3(19, 0.12, -6.3), 119)
	if demo_mode:
		_place("coupe", Vector3(-3, 0, 2), 90)
	_place("pedestrian", Vector3(-1.7, 0.12, 4.55), -35)
	if demo_mode:
		GameManager.pause_changed.connect(_update_caption)
		_update_camera()
	else:
		$HUD.hide()
		set_process_unhandled_key_input(false)

func _place(key: String, where: Vector3, yaw: float = 0.0) -> void:
	var asset: Node3D = Node3D.new()
	asset.name = key
	asset.position = where
	asset.rotation_degrees.y = yaw
	$Assets.add_child(asset, true)
	var variants: Array = KIT[key]
	for level: int in range(variants.size()):
		var variant: Node = (variants[level] as PackedScene).instantiate()
		variant.name = "LOD%d" % level
		asset.add_child(variant)
		var meshes: Array[Node] = variant.find_children("*", "MeshInstance3D", true, false)
		if variant is MeshInstance3D:
			meshes.push_back(variant)
		for child: Node in meshes:
			var mesh: MeshInstance3D = child as MeshInstance3D
			mesh.visibility_range_begin = [0.0, LOD_NEAR, LOD_MID][level]
			mesh.visibility_range_end = [LOD_NEAR, LOD_MID, 0.0][level]
			# Use the same bounds center for all materials of an asset.
			var bounds: AABB = mesh.get_aabb()
			var center: Vector3 = mesh.to_local(asset.global_position)
			var radius: Vector3 = (bounds.position - center).abs().max((bounds.end - center).abs())
			mesh.custom_aabb = AABB(center - radius, radius * 2)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_C:
		overview = not overview
		_update_camera()
		get_viewport().set_input_as_handled()

func _update_camera() -> void:
	if overview:
		camera.position = Vector3(20, 24, 45)
		camera.look_at(Vector3(5, 1.0, -2.5))
		camera.fov = 47.0
	else:
		camera.position = Vector3(-9, 2.4, 7.8)
		camera.look_at(Vector3(2.0, 2.6, -7.5))
		camera.fov = 62.0
	_update_caption(get_tree().paused)

func _update_caption(paused: bool) -> void:
	var view: String = "OVERVIEW" if overview else "STREET VIEW"
	caption.text = ("PAUSED" if paused else view) + "    /    C  CAMERA    /    ESC  PAUSE"
