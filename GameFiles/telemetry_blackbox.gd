class_name TelemetryBlackbox
extends RefCounted

var max_entries: int = 512
var entries: Array = []

func _init(capacity: int = 512) -> void:
	max_entries = maxi(capacity, 1)

func record_frame(timestamp_s: float, snapshot: Dictionary) -> void:
	var record: Dictionary = {
		"timestamp_s": maxf(timestamp_s, 0.0),
		"snapshot": snapshot.duplicate(true),
	}
	entries.append(record)
	if entries.size() > max_entries:
		entries.pop_front()

func clear() -> void:
	entries.clear()

func count() -> int:
	return entries.size()

func latest() -> Dictionary:
	if entries.is_empty():
		return {}
	return (entries[entries.size() - 1] as Dictionary).duplicate(true)

func step(timestamp_s: float, snapshot: Dictionary, bus_state: Dictionary) -> Dictionary:
	record_frame(timestamp_s, snapshot)
	bus_state["blackbox_entries"] = entries.size()
	bus_state["blackbox_capacity"] = max_entries
	bus_state["last_timestamp_s"] = timestamp_s
	return bus_state
