class_name MapRadarSim
extends RefCounted

var scan_radius_m: float = 12000.0
var sweep_rate_deg_s: float = 120.0
var sweep_angle_deg: float = 0.0
var player_heading_deg: float = 0.0
var contact_count: int = 0

func _init(radius_m: float = 12000.0, sweep_rate: float = 120.0) -> void:
	scan_radius_m = maxf(radius_m, 100.0)
	sweep_rate_deg_s = maxf(sweep_rate, 0.0)

func step(dt: float, heading_deg: float, contacts: Array, bus_state: Dictionary) -> Dictionary:
	var safe_dt: float = maxf(dt, 0.0)
	player_heading_deg = fposmod(heading_deg, 360.0)
	sweep_angle_deg = fposmod(sweep_angle_deg + sweep_rate_deg_s * safe_dt, 360.0)

	var filtered: Array = []
	for item in contacts:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var dist_m: float = float(item.get("distance_m", scan_radius_m + 1.0))
		if dist_m <= scan_radius_m:
			filtered.append({
				"id": String(item.get("id", "")),
				"bearing_deg": fposmod(float(item.get("bearing_deg", 0.0)), 360.0),
				"distance_m": maxf(dist_m, 0.0),
				"hostile": bool(item.get("hostile", false)),
			})

	contact_count = filtered.size()
	bus_state["scan_radius_m"] = scan_radius_m
	bus_state["sweep_angle_deg"] = sweep_angle_deg
	bus_state["player_heading_deg"] = player_heading_deg
	bus_state["contact_count"] = contact_count
	bus_state["contacts"] = filtered
	return bus_state
