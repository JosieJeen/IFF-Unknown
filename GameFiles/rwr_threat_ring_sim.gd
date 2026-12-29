class_name RwrThreatRingSim
extends RefCounted

var max_threats: int = 8
var lock_threshold: float = 0.75
var highest_threat_level: float = 0.0
var highest_threat_bearing_deg: float = 0.0
var lock_warning: bool = false
var active_threats: Array = []

func _init(max_entries: int = 8, threshold: float = 0.75) -> void:
	max_threats = maxi(max_entries, 1)
	lock_threshold = clampf(threshold, 0.0, 1.0)

func step(threats: Array, bus_state: Dictionary) -> Dictionary:
	var normalized: Array = []
	var peak_level: float = 0.0
	var peak_bearing: float = 0.0

	for entry in threats:
		if normalized.size() >= max_threats:
			break
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var level: float = clampf(float(entry.get("threat_level", 0.0)), 0.0, 1.0)
		var bearing: float = fposmod(float(entry.get("bearing_deg", 0.0)), 360.0)
		var locked: bool = bool(entry.get("locked", false)) or level >= lock_threshold
		normalized.append({
			"id": String(entry.get("id", "")),
			"bearing_deg": bearing,
			"threat_level": level,
			"locked": locked,
		})
		if level >= peak_level:
			peak_level = level
			peak_bearing = bearing

	highest_threat_level = peak_level
	highest_threat_bearing_deg = peak_bearing
	lock_warning = highest_threat_level >= lock_threshold
	active_threats = normalized

	bus_state["highest_threat_level"] = highest_threat_level
	bus_state["highest_threat_bearing_deg"] = highest_threat_bearing_deg
	bus_state["lock_warning"] = lock_warning
	bus_state["threats"] = active_threats
	return bus_state
