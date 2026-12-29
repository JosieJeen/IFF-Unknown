class_name AltimeterSim
extends RefCounted

var low_clearance_threshold_m: float = 150.0
var altitude_m: float = 2400.0
var radar_altitude_m: float = 600.0
var low_clearance: bool = false

func _init(threshold_m: float = 150.0) -> void:
	low_clearance_threshold_m = max(threshold_m, 0.0)

func step(baro_altitude_m: float, terrain_elevation_m: float, bus_state: Dictionary) -> Dictionary:
	altitude_m = baro_altitude_m
	radar_altitude_m = max(0.0, baro_altitude_m - terrain_elevation_m)
	low_clearance = radar_altitude_m <= low_clearance_threshold_m

	bus_state["altitude_m"] = altitude_m
	bus_state["radar_altitude_m"] = radar_altitude_m
	bus_state["low_clearance"] = low_clearance
	return bus_state
