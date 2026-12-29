class_name LidarScannerSim
extends RefCounted

var max_range_m: float = 2500.0
var lidar_active: bool = false
var blocks_missile_fire: bool = false
var swap_tracker_display: bool = false
var min_clearance_m: float = 2500.0
var return_count: int = 0

func _init(max_range: float = 2500.0) -> void:
	max_range_m = maxf(max_range, 10.0)
	min_clearance_m = max_range_m

func step(active: bool, returns_m: Array, bus_state: Dictionary) -> Dictionary:
	lidar_active = active
	blocks_missile_fire = lidar_active
	swap_tracker_display = lidar_active

	var closest: float = max_range_m
	var valid_count: int = 0
	for value in returns_m:
		var dist_m: float = float(value)
		if dist_m >= 0.0 and dist_m <= max_range_m:
			closest = minf(closest, dist_m)
			valid_count += 1

	return_count = valid_count
	min_clearance_m = closest if valid_count > 0 else max_range_m

	bus_state["lidar_active"] = lidar_active
	bus_state["blocks_missile_fire"] = blocks_missile_fire
	bus_state["swap_tracker_display"] = swap_tracker_display
	bus_state["min_clearance_m"] = min_clearance_m
	bus_state["return_count"] = return_count
	return bus_state
