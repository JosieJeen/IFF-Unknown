class_name TerrainCollider
extends RefCounted

var low_clearance_threshold_m: float = 150.0
var impact_threshold_m: float = 2.0
var altitude_m: float = 2400.0
var terrain_elevation_m: float = 0.0
var radar_altitude_m: float = 2400.0
var low_clearance: bool = false
var terrain_impact: bool = false

func _init(low_threshold_m: float = 150.0, impact_m: float = 2.0) -> void:
	low_clearance_threshold_m = maxf(low_threshold_m, 0.0)
	impact_threshold_m = maxf(impact_m, 0.0)

func step(
	raw_altitude_m: float,
	raw_terrain_elevation_m: float,
	bus_state: Dictionary
) -> Dictionary:
	altitude_m = maxf(raw_altitude_m, -500.0)
	terrain_elevation_m = raw_terrain_elevation_m
	radar_altitude_m = maxf(altitude_m - terrain_elevation_m, 0.0)
	low_clearance = radar_altitude_m <= low_clearance_threshold_m
	terrain_impact = radar_altitude_m <= impact_threshold_m

	bus_state["altitude_m"] = altitude_m
	bus_state["radar_altitude_m"] = radar_altitude_m
	bus_state["low_clearance"] = low_clearance
	bus_state["terrain_impact"] = terrain_impact
	return bus_state
