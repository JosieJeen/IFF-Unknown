class_name CompassSim
extends RefCounted

var heading_deg: float = 0.0
var turn_rate_deg_s: float = 0.0
var bearing_delta_deg: float = 0.0

func step(dt: float, raw_heading_deg: float, target_heading_deg: float, bus_state: Dictionary) -> Dictionary:
	var safe_dt: float = max(dt, 0.0001)
	var wrapped_heading: float = fposmod(raw_heading_deg, 360.0)
	var wrapped_target: float = fposmod(target_heading_deg, 360.0)

	var delta_from_prev: float = wrapf(wrapped_heading - heading_deg, -180.0, 180.0)
	turn_rate_deg_s = delta_from_prev / safe_dt
	heading_deg = wrapped_heading
	bearing_delta_deg = wrapf(wrapped_target - heading_deg, -180.0, 180.0)

	bus_state["heading_deg"] = heading_deg
	bus_state["turn_rate_deg_s"] = turn_rate_deg_s
	bus_state["bearing_delta_deg"] = bearing_delta_deg
	return bus_state
