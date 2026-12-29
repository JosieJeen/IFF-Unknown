class_name CanopyAnnunciatorSim
extends RefCounted

var master_caution: bool = false
var stall_warning: bool = false
var low_clearance_warning: bool = false
var lidar_lockout_warning: bool = false
var rwr_lock_warning: bool = false
var active_codes: Array[String] = []

func step(
	stall_active: bool,
	buffet_active: bool,
	low_clearance: bool,
	lidar_lockout: bool,
	rwr_lock: bool,
	bus_state: Dictionary
) -> Dictionary:
	stall_warning = stall_active or buffet_active
	low_clearance_warning = low_clearance
	lidar_lockout_warning = lidar_lockout
	rwr_lock_warning = rwr_lock

	var codes: Array[String] = []
	if stall_warning:
		codes.append("STALL")
	if low_clearance_warning:
		codes.append("TERRAIN")
	if lidar_lockout_warning:
		codes.append("LIDAR_LOCK")
	if rwr_lock_warning:
		codes.append("RWR_LOCK")

	active_codes = codes
	master_caution = codes.size() > 0

	bus_state["master_caution"] = master_caution
	bus_state["stall_warning"] = stall_warning
	bus_state["low_clearance_warning"] = low_clearance_warning
	bus_state["lidar_lockout_warning"] = lidar_lockout_warning
	bus_state["rwr_lock_warning"] = rwr_lock_warning
	bus_state["active_codes"] = active_codes.duplicate()
	return bus_state
