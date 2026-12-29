class_name ArtificialHorizonSim
extends RefCounted

var smoothing_alpha: float = 0.25
var max_pitch_deg: float = 90.0
var pitch_deg: float = 0.0
var roll_deg: float = 0.0

func _init(alpha: float = 0.25, max_pitch: float = 90.0) -> void:
	smoothing_alpha = clampf(alpha, 0.01, 1.0)
	max_pitch_deg = clampf(max_pitch, 1.0, 90.0)

func step(dt: float, raw_pitch_deg: float, raw_roll_deg: float, bus_state: Dictionary) -> Dictionary:
	var blend: float = _blend_weight(dt)
	var target_pitch: float = clampf(raw_pitch_deg, -max_pitch_deg, max_pitch_deg)
	var target_roll: float = wrapf(raw_roll_deg, -180.0, 180.0)

	pitch_deg = lerpf(pitch_deg, target_pitch, blend)
	roll_deg = _lerp_angle_deg(roll_deg, target_roll, blend)

	bus_state["pitch_deg"] = pitch_deg
	bus_state["roll_deg"] = roll_deg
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
