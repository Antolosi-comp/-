extends Node

signal volume_changed(value: float)

const PATH: String = "user://settings.cfg"
var master_volume: float = 0.8

func _ready() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(PATH) == OK:
		var loaded: Variant = cfg.get_value("audio", "master_volume", master_volume)
		if (loaded is float or loaded is int) and is_finite(float(loaded)):
			master_volume = clampf(float(loaded), 0.0, 1.0)
	_apply_volume()

func set_master_volume(value: float) -> Error:
	if not is_finite(value):
		return ERR_INVALID_PARAMETER
	var normalized: float = clampf(value, 0.0, 1.0)
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "master_volume", normalized)
	var result: Error = cfg.save(PATH)
	if result != OK:
		return result
	master_volume = normalized
	_apply_volume()
	volume_changed.emit(master_volume)
	return OK

func _apply_volume() -> void:
	var bus: int = AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus, is_zero_approx(master_volume))
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.0001)))
