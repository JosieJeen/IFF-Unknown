class_name GazeEyesGoopSim
extends RefCounted

var buildup_rate_per_s: float = 0.14
var decay_rate_per_s: float = 0.08
var goop_level: float = 0.0
var optic_distortion_active: bool = false
var blink_pulse: float = 0.0

func _init(buildup_rate: float = 0.14, decay_rate: float = 0.08) -> void:
	buildup_rate_per_s = maxf(buildup_rate, 0.0)
	decay_rate_per_s = maxf(decay_rate, 0.0)

func step(
	dt: float,
	gaze_locked_on_anomaly: bool,
	stall_or_buffet: bool,
	bus_state: Dictionary
) -> Dictionary:
	var safe_dt: float = maxf(dt, 0.0)
	var delta: float = 0.0

	if gaze_locked_on_anomaly:
		delta += buildup_rate_per_s * safe_dt
	if stall_or_buffet:
		delta += buildup_rate_per_s * 0.5 * safe_dt
	if not gaze_locked_on_anomaly and not stall_or_buffet:
		delta -= decay_rate_per_s * safe_dt

	goop_level = clampf(goop_level + delta, 0.0, 1.0)
	optic_distortion_active = goop_level >= 0.35
	blink_pulse = clampf(sin(goop_level * PI) * 0.5 if optic_distortion_active else 0.0, 0.0, 1.0)

	bus_state["goop_level"] = goop_level
	bus_state["optic_distortion_active"] = optic_distortion_active
	bus_state["blink_pulse"] = blink_pulse
	return bus_state
