class_name FlightTelemetrySim
extends RefCounted

var smoothing_alpha: float = 0.25
var max_airspeed_mps: float = 350.0
var max_vertical_speed_mps: float = 180.0
var stall_aoa_deg: float = 15.0
var stall_recovery_aoa_deg: float = 11.5

var pitch_deg: float = 0.0
var roll_deg: float = 0.0
var heading_deg: float = 0.0
var airspeed_mps: float = 0.0
var aoa_deg: float = 0.0
var vertical_speed_mps: float = 0.0
var stall_active: bool = false

func _init(
	alpha: float = 0.25,
	max_airspeed: float = 350.0,
	max_vertical_speed: float = 180.0,
	stall_aoa: float = 15.0,
	stall_recovery_aoa: float = 11.5
) -> void:
	smoothing_alpha = clampf(alpha, 0.01, 1.0)
	max_airspeed_mps = maxf(max_airspeed, 1.0)
	max_vertical_speed_mps = maxf(max_vertical_speed, 1.0)
	stall_aoa_deg = maxf(stall_aoa, 1.0)
	stall_recovery_aoa_deg = clampf(stall_recovery_aoa, 0.0, stall_aoa_deg)

func step(
	dt: float,
	raw_pitch_deg: float,
	raw_roll_deg: float,
	raw_heading_deg: float,
	raw_airspeed_mps: float,
	raw_aoa_deg: float,
	raw_vertical_speed_mps: float,
	bus_state: Dictionary
) -> Dictionary:
	var blend: float = _blend_weight(dt)

	var target_pitch: float = clampf(raw_pitch_deg, -90.0, 90.0)
	var target_roll: float = wrapf(raw_roll_deg, -180.0, 180.0)
	var target_heading: float = fposmod(raw_heading_deg, 360.0)
	var target_airspeed: float = clampf(raw_airspeed_mps, 0.0, max_airspeed_mps)
	var target_aoa: float = clampf(raw_aoa_deg, -45.0, 45.0)
	var target_vs: float = clampf(raw_vertical_speed_mps, -max_vertical_speed_mps, max_vertical_speed_mps)

	pitch_deg = lerpf(pitch_deg, target_pitch, blend)
	roll_deg = _lerp_angle_deg(roll_deg, target_roll, blend)
	heading_deg = fposmod(_lerp_angle_deg(heading_deg, target_heading, blend), 360.0)
	airspeed_mps = lerpf(airspeed_mps, target_airspeed, blend)
	aoa_deg = lerpf(aoa_deg, target_aoa, blend)
	vertical_speed_mps = lerpf(vertical_speed_mps, target_vs, blend)

	if stall_active:
		if absf(aoa_deg) <= stall_recovery_aoa_deg:
			stall_active = false
	else:
		if absf(aoa_deg) >= stall_aoa_deg:
			stall_active = true

	bus_state["pitch_deg"] = pitch_deg
	bus_state["roll_deg"] = roll_deg
	bus_state["heading_deg"] = heading_deg
	bus_state["airspeed_mps"] = airspeed_mps
	bus_state["aoa_deg"] = aoa_deg
	bus_state["vertical_speed_mps"] = vertical_speed_mps
	bus_state["stall_active"] = stall_active
	return bus_state

func _blend_weight(dt: float) -> float:
	var safe_dt: float = maxf(dt, 0.0)
	if safe_dt <= 0.0:
		return 0.0
	return 1.0 - pow(1.0 - smoothing_alpha, safe_dt * 60.0)

func _lerp_angle_deg(current_deg: float, target_deg: float, weight: float) -> float:
	var delta_rad: float = deg_to_rad(target_deg - current_deg)
	var wrapped_delta_deg: float = rad_to_deg(atan2(sin(delta_rad), cos(delta_rad)))
	return current_deg + wrapped_delta_deg * weight
