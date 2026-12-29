class_name VsiSim
extends RefCounted

var smoothing_alpha: float = 0.25
var max_rate_mps: float = 180.0
var level_deadband_mps: float = 1.5
var vertical_speed_mps: float = 0.0
var climb_state: String = "level"

func _init(alpha: float = 0.25, max_rate: float = 180.0, deadband: float = 1.5) -> void:
	smoothing_alpha = clamp(alpha, 0.01, 1.0)
	max_rate_mps = max(max_rate, 1.0)
	level_deadband_mps = max(deadband, 0.0)

func step(dt: float, raw_vertical_speed_mps: float, bus_state: Dictionary) -> Dictionary:
	var safe_dt: float = max(dt, 0.0001)
	var clamped_raw: float = clamp(raw_vertical_speed_mps, -max_rate_mps, max_rate_mps)
	var effective_alpha: float = clamp(smoothing_alpha * clamp(safe_dt * 60.0, 0.1, 3.0), 0.0, 1.0)

	vertical_speed_mps = lerpf(vertical_speed_mps, clamped_raw, effective_alpha)
	vertical_speed_mps = clamp(vertical_speed_mps, -max_rate_mps, max_rate_mps)

	if vertical_speed_mps > level_deadband_mps:
		climb_state = "climb"
	elif vertical_speed_mps < -level_deadband_mps:
		climb_state = "descent"
	else:
		climb_state = "level"

	bus_state["vertical_speed_mps"] = vertical_speed_mps
	bus_state["climb_state"] = climb_state
	return bus_state
