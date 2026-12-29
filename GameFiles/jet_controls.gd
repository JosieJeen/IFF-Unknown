class_name JetControls
extends RefCounted

var pitch_rate_deg_s: float = 55.0
var roll_rate_deg_s: float = 110.0
var yaw_rate_deg_s: float = 35.0
var accel_mps2: float = 28.0
var drag_coeff: float = 0.0002

var throttle: float = 0.5
var pitch_deg: float = 0.0
var roll_deg: float = 0.0
var heading_deg: float = 0.0
var airspeed_mps: float = 110.0
var aoa_deg: float = 0.0
var vertical_speed_mps: float = 0.0

func _init(
	pitch_rate: float = 55.0,
	roll_rate: float = 110.0,
	yaw_rate: float = 35.0,
	accel: float = 28.0
) -> void:
	pitch_rate_deg_s = maxf(pitch_rate, 1.0)
	roll_rate_deg_s = maxf(roll_rate, 1.0)
	yaw_rate_deg_s = maxf(yaw_rate, 1.0)
	accel_mps2 = maxf(accel, 1.0)

func step(
	dt: float,
	pitch_input: float,
	roll_input: float,
	yaw_input: float,
	throttle_delta: float,
	bus_state: Dictionary
) -> Dictionary:
	var safe_dt: float = maxf(dt, 0.0)
	var p_cmd: float = clampf(pitch_input, -1.0, 1.0)
	var r_cmd: float = clampf(roll_input, -1.0, 1.0)
	var y_cmd: float = clampf(yaw_input, -1.0, 1.0)

	throttle = clampf(throttle + throttle_delta * safe_dt, 0.0, 1.0)
	pitch_deg = clampf(pitch_deg + p_cmd * pitch_rate_deg_s * safe_dt, -85.0, 85.0)
	roll_deg = wrapf(roll_deg + r_cmd * roll_rate_deg_s * safe_dt, -180.0, 180.0)
	heading_deg = fposmod(heading_deg + y_cmd * yaw_rate_deg_s * safe_dt, 360.0)

	var thrust_accel: float = throttle * accel_mps2
	var drag_accel: float = airspeed_mps * airspeed_mps * drag_coeff
	airspeed_mps = maxf(airspeed_mps + (thrust_accel - drag_accel) * safe_dt, 0.0)

	aoa_deg = clampf(pitch_deg * 0.28 + absf(p_cmd) * 4.5, -20.0, 26.0)
	vertical_speed_mps = airspeed_mps * sin(deg_to_rad(pitch_deg))

	bus_state["throttle"] = throttle
	bus_state["pitch_deg"] = pitch_deg
	bus_state["roll_deg"] = roll_deg
	bus_state["heading_deg"] = heading_deg
	bus_state["airspeed_mps"] = airspeed_mps
	bus_state["aoa_deg"] = aoa_deg
	bus_state["vertical_speed_mps"] = vertical_speed_mps
	return bus_state
