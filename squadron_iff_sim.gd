class_name SquadronIffSim
extends RefCounted

var max_contacts: int = 12
var hostile_count: int = 0
var friendly_count: int = 0
var unknown_count: int = 0
var evaluated_contacts: Array = []

func _init(max_entries: int = 12) -> void:
	max_contacts = maxi(max_entries, 1)

func step(contacts: Array, comms_garbled: bool, bus_state: Dictionary) -> Dictionary:
	var results: Array = []
	var hostiles: int = 0
	var friendlies: int = 0
	var unknowns: int = 0

	for entry in contacts:
		if results.size() >= max_contacts:
			break
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var callsign: String = String(entry.get("id", "UNK"))
		var iff_code: String = String(entry.get("iff", "unknown")).to_lower()
		var bearing_deg: float = fposmod(float(entry.get("bearing_deg", 0.0)), 360.0)
		var range_m: float = maxf(float(entry.get("distance_m", 0.0)), 0.0)

		var resolved_status: String = iff_code
		if comms_garbled and iff_code == "friendly":
			resolved_status = "unknown"

		if resolved_status == "hostile":
			hostiles += 1
		elif resolved_status == "friendly":
			friendlies += 1
		else:
			resolved_status = "unknown"
			unknowns += 1

		results.append({
			"id": callsign,
			"iff": resolved_status,
			"bearing_deg": bearing_deg,
			"distance_m": range_m,
		})

	hostile_count = hostiles
	friendly_count = friendlies
	unknown_count = unknowns
	evaluated_contacts = results

	bus_state["hostile_count"] = hostile_count
	bus_state["friendly_count"] = friendly_count
	bus_state["unknown_count"] = unknown_count
	bus_state["contacts"] = evaluated_contacts.duplicate(true)
	return bus_state
