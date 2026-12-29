class_name MissileGuidanceSim
extends RefCounted

var nav_gain: float = 3.0
var max_turn_rate_deg_s: float = 45.0
var engagement_range_m: float = 6500.0
var fire_blocked: bool = false
var time_to_impact_s: float = 0.0
var intercept_heading_deg: float = 0.0
var lock_acquired: bool = false

func _init(gain: float = 3.0, max_turn_rate: float = 45.0, max_range_m: float = 6500.0) -> void:
	nav_gain = maxf(gain, 0.1)
	max_turn_rate_deg_s = maxf(max_turn_rate, 1.0)
	engagement_range_m = maxf(max_range_m, 100.0)

func step(
	dt: float,
	current_heading_deg: float,
	target_bearing_deg: float,
	range_m: float,
	closing_speed_mps: float,
	lidar_blocks_fire: bool,
	bus_state: Dictionary
) -> Dictionary:
	var safe_dt: float = maxf(dt, 0.0)
	fire_blocked = lidar_blocks_fire

	var heading: float = fposmod(current_heading_deg, 360.0)
	var bearing: float = fposmod(target_bearing_deg, 360.0)
	var error_deg: float = _wrap_delta_deg(bearing - heading)
	var cmd_turn_deg_s: float = clampf(error_deg * nav_gain, -max_turn_rate_deg_s, max_turn_rate_deg_s)

	intercept_heading_deg = fposmod(heading + cmd_turn_deg_s * safe_dt, 360.0)
	var clamped_range: float = maxf(range_m, 0.0)
	var safe_closing: float = maxf(closing_speed_mps, 1.0)
	time_to_impact_s = clamped_range / safe_closing
	lock_acquired = (not fire_blocked) and (clamped_range <= engagement_range_m) and (absf(error_deg) <= 18.0)

	bus_state["fire_blocked"] = fire_blocked
	bus_state["lock_acquired"] = lock_acquired
	bus_state["intercept_heading_deg"] = intercept_heading_deg
	bus_state["time_to_impact_s"] = time_to_impact_s
	return bus_state

func _wrap_delta_deg(delta_deg: float) -> float:
	var rad: float = deg_to_rad(delta_deg)
	return rad_to_deg(atan2(sin(rad), cos(rad)))
