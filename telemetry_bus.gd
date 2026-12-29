extends Node

signal state_updated(snapshot: Dictionary)
signal lidar_lockout_changed(lidar_active: bool)
signal mission_stage_changed(stage: String)

var snapshot: Dictionary = {}

func _ready() -> void:
	reset_snapshot()

func reset_snapshot() -> void:
	snapshot = {
		"mission": {
			"stage": "mountain_valley",
			"map_radar_online": true,
			"extraction_unlocked": false,
		},
		"flight_telemetry": {
			"pitch_deg": 0.0,
			"roll_deg": 0.0,
			"heading_deg": 0.0,
			"airspeed_mps": 0.0,
			"aoa_deg": 0.0,
			"vertical_speed_mps": 0.0,
			"stall_active": false,
		},
		"instruments": {
			"heading_deg": 0.0,
			"turn_rate_deg_s": 0.0,
			"bearing_delta_deg": 0.0,
			"altitude_m": 2400.0,
			"radar_altitude_m": 600.0,
			"low_clearance": false,
			"vertical_speed_mps": 0.0,
			"climb_state": "level",
			"artificial_horizon": {
				"pitch_offset": 0.0,
				"roll_deg": 0.0,
				"slip_skid": 0.0,
			},
			"stall_margin": {
				"margin_ratio": 1.0,
				"buffet_active": false,
			},
			"canopy_annunciator": {
				"soot_saturated": false,
				"hull_cracked": false,
				"depressurized": false,
				"drips_active": false,
			},
			"fuel_munition_skew": {
				"fuel_remaining_ratio": 1.0,
				"fuel_leak_rate_per_s": 0.0,
				"missiles_remaining": 4,
				"tank_imbalance": 0.0,
			},
			"rwr_threat_ring": {
				"threat_bearing_deg": 0.0,
				"threat_mode": "none",
				"false_positive_level": 0.0,
				"pulse_interval_s": 0.0,
			},
		},
		"radar_sonar": {
			"sweep_angle_deg": 0.0,
			"range_m": 15000.0,
			"inner_ring_alert": false,
			"tracks": [],
			"insight_vectors_unlocked": false,
		},
		"lidar_scanner": {
			"lidar_active": false,
			"blocks_missile_fire": false,
			"swap_tracker_display": false,
			"scan_timer_s": 0.0,
			"terrain_returns": [],
		},
		"gaze_eyes_goop": {
			"soot_coverage": 0.0,
			"crack_severity": 0.0,
			"gaze_exposure_s": 0.0,
			"mutation_tier": 0,
			"drip_active": false,
			"insight_level": 0.0,
			"haze_intensity": 0.0,
		},
		"comms_audio_dsp": {
			"channel_state": "atc",
			"static_intensity": 0.0,
			"bit_crush": 0.0,
		},
	}
	state_updated.emit(get_snapshot())

func get_snapshot() -> Dictionary:
	return snapshot.duplicate(true)

func get_primary_instruments_dict() -> Dictionary:
	var inst: Dictionary = snapshot.get("instruments", {})
	return {
		"heading_deg": inst.get("heading_deg", 0.0),
		"turn_rate_deg_s": inst.get("turn_rate_deg_s", 0.0),
		"bearing_delta_deg": inst.get("bearing_delta_deg", 0.0),
		"altitude_m": inst.get("altitude_m", 0.0),
		"radar_altitude_m": inst.get("radar_altitude_m", 0.0),
		"low_clearance": inst.get("low_clearance", false),
		"vertical_speed_mps": inst.get("vertical_speed_mps", 0.0),
		"climb_state": inst.get("climb_state", "level"),
	}

func apply_primary_instruments_dict(values: Dictionary) -> void:
	var inst: Dictionary = snapshot.get("instruments", {})
	for key in [
		"heading_deg",
		"turn_rate_deg_s",
		"bearing_delta_deg",
		"altitude_m",
		"radar_altitude_m",
		"low_clearance",
		"vertical_speed_mps",
		"climb_state",
	]:
		if values.has(key):
			inst[key] = values[key]
	snapshot["instruments"] = inst

	var flight: Dictionary = snapshot.get("flight_telemetry", {})
	if values.has("heading_deg"):
		flight["heading_deg"] = values["heading_deg"]
	if values.has("vertical_speed_mps"):
		flight["vertical_speed_mps"] = values["vertical_speed_mps"]
	snapshot["flight_telemetry"] = flight
	state_updated.emit(get_snapshot())

func update_section(section_name: String, patch: Dictionary) -> void:
	if not snapshot.has(section_name):
		return
	var section: Dictionary = snapshot[section_name]
	for key in patch.keys():
		section[key] = patch[key]
	snapshot[section_name] = section

	if section_name == "lidar_scanner" and patch.has("lidar_active"):
		var active: bool = bool(patch["lidar_active"])
		section["blocks_missile_fire"] = active
		section["swap_tracker_display"] = active
		snapshot["lidar_scanner"] = section
		lidar_lockout_changed.emit(active)

	if section_name == "mission" and patch.has("stage"):
		mission_stage_changed.emit(str(patch["stage"]))

	state_updated.emit(get_snapshot())

func is_missile_fire_blocked() -> bool:
	var lidar: Dictionary = snapshot.get("lidar_scanner", {})
	return bool(lidar.get("lidar_active", false)) or bool(lidar.get("blocks_missile_fire", false))
