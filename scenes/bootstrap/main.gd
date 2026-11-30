extends Control

@onready var status: Label = $Center/Status

func _ready() -> void:
	GameManager.pause_changed.connect(_show_status)
	_show_status(get_tree().paused)

func _show_status(is_paused: bool) -> void:
	var detail: String = "Paused" if is_paused else "Stage 1 · Project ready"
	status.text = "Coastal City\n%s\nEsc · Pause / Resume" % detail
