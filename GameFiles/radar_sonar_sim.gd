class_name RadarSonarSim
extends RefCounted

var max_range_m: float = 5000.0
var ping_interval_s: float = 1.5
var smoothing_alpha: float = 0.3
var ping_timer_s: float = 0.0
var nearest_contact_m: float = 5000.0
var contact_bearing_deg: float = 0.0
var contact_active: bool = false
var ping_triggered: bool = false

func _init(max_range: float = 5000.0, interval_s: float = 1.5, alpha: float = 0.3) -> void:
	max_range_m = maxf(max_range, 10.0)
	ping_interval_s = maxf(interval_s, 0.05)
	smoothing_alpha = clampf(alpha, 0.01, 1.0)

func step(dt: float, raw_range_m: float, raw_bearing_deg: float, has_contact: bool, bus_state: Dictionary) -> Dictionary:
	var safe_dt: float = maxf(dt, 0.0)
	ping_triggered = false
	ping_timer_s += safe_dt
	if ping_timer_s >= ping_interval_s:
		ping_timer_s = fmod(ping_timer_s, ping_interval_s)
		ping_triggered = true

	var blend: float = 1.0 - pow(1.0 - smoothing_alpha, safe_dt * 60.0) if safe_dt > 0.0 else 0.0
	var clamped_range: float = clampf(raw_range_m, 0.0, max_range_m)
	var wrapped_bearing: float = fposmod(raw_bearing_deg, 360.0)

	contact_active = has_contact and clamped_range <= max_range_m
	nearest_contact_m = lerpf(nearest_contact_m, clamped_range if contact_active else max_range_m, blend)
	contact_bearing_deg = fposmod(lerpf(contact_bearing_deg, wrapped_bearing, blend), 360.0)

	bus_state["radar_active"] = true
	bus_state["nearest_contact_m"] = nearest_contact_m
	bus_state["contact_bearing_deg"] = contact_bearing_deg
	bus_state["contact_active"] = contact_active
	bus_state["ping_triggered"] = ping_triggered
	return bus_state
