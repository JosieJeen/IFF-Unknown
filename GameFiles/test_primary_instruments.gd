extends SceneTree

const CompassSimScript = preload("res://instruments/compass/compass_sim.gd")
const AltimeterSimScript = preload("res://instruments/altimeter/altimeter_sim.gd")
const VsiSimScript = preload("res://instruments/vsi/vsi_sim.gd")
const FlightTelemetrySimScript = preload("res://aircraft/flight_telemetry/flight_telemetry_sim.gd")
const StallMarginSimScript = preload("res://instruments/stall_margin/stall_margin_sim.gd")
const MissileGuidanceSimScript = preload("res://ai/missile_guidance/missile_guidance_sim.gd")
const SquadronIffSimScript = preload("res://ai/squadron_iff/squadron_iff_sim.gd")
const CampaignDirectorSimScript = preload("res://campaign/campaign_director/campaign_director_sim.gd")
const TelemetryBlackboxScript = preload("res://campaign/telemetry_blackbox/telemetry_blackbox.gd")

var _failures: int = 0

func _initialize() -> void:
	var bus_state: Dictionary = {
		"heading_deg": 0.0,
		"turn_rate_deg_s": 0.0,
		"bearing_delta_deg": 0.0,
		"altitude_m": 2400.0,
		"radar_altitude_m": 600.0,
		"low_clearance": false,
		"vertical_speed_mps": 0.0,
		"climb_state": "level",
	}

	_test_compass(bus_state)
	_test_altimeter(bus_state)
	_test_vsi(bus_state)
	_run_flight_and_stall_checks()
	_test_missile_guidance()
	_test_squadron_iff()
	_test_campaign_director()
	_test_telemetry_blackbox()

	if _failures > 0:
		printerr("FAILED: %d assertion(s) failed." % _failures)
		quit(1)
	else:
		print("PASSED: All primary instrument and simulation tests succeeded.")
		quit(0)

func _assert_approx(actual: float, expected: float, tolerance: float, label: String) -> void:
	if abs(actual - expected) > tolerance:
		_failures += 1
		printerr("FAIL [%s]: expected %.4f (+/- %.4f), got %.4f" % [label, expected, tolerance, actual])

func _assert_true(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL [%s]: expected true" % label)

func _test_compass(bus_state: Dictionary) -> void:
	var compass = CompassSimScript.new()
	compass.step(0.5, 355.0, 15.0, bus_state)
	_assert_approx(bus_state["heading_deg"], 355.0, 0.001, "compass wrap heading")
	_assert_approx(bus_state["turn_rate_deg_s"], -10.0, 0.001, "compass negative turn rate")
	_assert_approx(bus_state["bearing_delta_deg"], 20.0, 0.001, "compass shortest delta across north")

func _test_altimeter(bus_state: Dictionary) -> void:
	var altimeter = AltimeterSimScript.new()
	altimeter.low_clearance_threshold_m = 150.0
	altimeter.step(1200.0, 1080.0, bus_state)
	_assert_approx(bus_state["radar_altitude_m"], 120.0, 0.001, "altimeter AGL calculation")
	_assert_true(bus_state["low_clearance"], "altimeter low clearance warning")

	altimeter.step(900.0, 1100.0, bus_state)
	_assert_approx(bus_state["radar_altitude_m"], 0.0, 0.001, "altimeter AGL floor clamp")

func _test_vsi(bus_state: Dictionary) -> void:
	var vsi = VsiSimScript.new()
	vsi.smoothing_alpha = 0.4
	vsi.max_rate_mps = 120.0
	vsi.level_deadband_mps = 2.0
	for _i in range(15):
		vsi.step(0.05, 600.0, bus_state)
	_assert_true(bus_state["vertical_speed_mps"] <= 120.0, "vsi upper clamp")
	_assert_true(bus_state["climb_state"] == "climb", "vsi climb classification")

func _run_flight_and_stall_checks() -> void:
	var flight_bus: Dictionary = {
		"pitch_deg": 0.0,
		"roll_deg": 0.0,
		"heading_deg": 0.0,
		"airspeed_mps": 0.0,
		"aoa_deg": 0.0,
		"vertical_speed_mps": 0.0,
		"stall_active": false,
	}
	var stall_bus: Dictionary = {
		"margin_ratio": 1.0,
		"buffet_active": false,
	}

	var flight_sim = FlightTelemetrySimScript.new()
	var stall_sim = StallMarginSimScript.new()

	flight_sim.step(0.0, 45.0, 90.0, 270.0, 180.0, 20.0, 40.0, flight_bus)
	_assert_approx(flight_bus["airspeed_mps"], 0.0, 0.001, "flight zero-dt airspeed hold")
	_assert_true(flight_bus["stall_active"] == false, "flight zero-dt stall inactive")

	stall_sim.step(0.0, 14.0, true, stall_bus)
	_assert_approx(stall_bus["margin_ratio"], 1.0, 0.001, "stall zero-dt margin hold")
	_assert_true(stall_bus["buffet_active"] == false, "stall zero-dt buffet inactive")

	for _i in range(60):
		flight_sim.step(0.05, 18.0, -15.0, 355.0, 95.0, 17.5, -12.0, flight_bus)
		stall_sim.step(0.05, flight_bus["aoa_deg"], flight_bus["stall_active"], stall_bus)

	_assert_true(flight_bus["stall_active"] == true, "flight stall entry")
	_assert_true(stall_bus["buffet_active"] == true, "stall buffet latch")
	_assert_true(flight_bus["heading_deg"] >= 0.0 and flight_bus["heading_deg"] < 360.0, "flight heading range")

	for _i in range(40):
		flight_sim.step(0.05, 5.0, 0.0, 10.0, 120.0, 13.0, 0.0, flight_bus)
		stall_sim.step(0.05, flight_bus["aoa_deg"], flight_bus["stall_active"], stall_bus)

	_assert_true(flight_bus["stall_active"] == true, "flight stall hysteresis hold")

	for _i in range(180):
		flight_sim.step(0.05, 2.0, 0.0, 10.0, 140.0, 3.0, 5.0, flight_bus)
		stall_sim.step(0.05, flight_bus["aoa_deg"], flight_bus["stall_active"], stall_bus)

	_assert_true(flight_bus["stall_active"] == false, "flight stall recovery")
	_assert_true(stall_bus["buffet_active"] == false, "stall buffet recovery")
	_assert_true(stall_bus["margin_ratio"] > stall_sim.buffet_recovery_ratio, "stall margin above recovery")

func _test_missile_guidance() -> void:
	var guidance = MissileGuidanceSimScript.new()
	guidance.nav_gain = 3.0
	guidance.max_turn_rate_deg_s = 45.0
	guidance.engagement_range_m = 6500.0
	var bus: Dictionary = {}

	guidance.step(0.1, 350.0, 5.0, 2000.0, 200.0, false, bus)
	_assert_true(bus["lock_acquired"] == true, "missile guidance lock within range and cone")
	_assert_true(bus["fire_blocked"] == false, "missile guidance unlocked fire")
	_assert_approx(bus["time_to_impact_s"], 10.0, 0.001, "missile time to impact calculation")
	_assert_true(bus["intercept_heading_deg"] >= 0.0 and bus["intercept_heading_deg"] < 360.0, "missile heading wrap")

	guidance.step(0.1, 350.0, 5.0, 2000.0, 200.0, true, bus)
	_assert_true(bus["fire_blocked"] == true, "missile lidar lockout flag")
	_assert_true(bus["lock_acquired"] == false, "missile lidar blocks lock acquisition")

func _test_squadron_iff() -> void:
	var iff = SquadronIffSimScript.new()
	iff.max_contacts = 8
	var bus: Dictionary = {}
	var contacts: Array = [
		{"id": "WING-1", "iff": "friendly", "bearing_deg": 15.0, "distance_m": 1200.0},
		{"id": "BOGEY-2", "iff": "hostile", "bearing_deg": 90.0, "distance_m": 3100.0},
		{"id": "UNK-3", "iff": "unknown", "bearing_deg": 270.0, "distance_m": 4500.0},
	]

	iff.step(contacts, false, bus)
	_assert_true(bus["friendly_count"] == 1, "iff clear friendly count")
	_assert_true(bus["hostile_count"] == 1, "iff clear hostile count")
	_assert_true(bus["unknown_count"] == 1, "iff clear unknown count")

	iff.step(contacts, true, bus)
	_assert_true(bus["friendly_count"] == 0, "iff garbled degrades friendly count")
	_assert_true(bus["unknown_count"] == 2, "iff garbled promotes friendly to unknown")
	_assert_true(bus["hostile_count"] == 1, "iff garbled preserves hostile count")

func _test_campaign_director() -> void:
	var director = CampaignDirectorSimScript.new()
	director.stage_index = 0
	var bus: Dictionary = {}

	director.step(1.5, false, 0.0, bus)
	_assert_true(bus["stage_name"] == "mountain_valley", "campaign initial stage")
	_assert_approx(bus["distortion_scalar"], 0.0, 0.001, "campaign initial distortion")

	director.step(0.5, true, 0.4, bus)
	_assert_true(bus["stage_name"] == "canyon_transition", "campaign advance to canyon")
	_assert_approx(bus["elapsed_in_stage_s"], 0.0, 0.001, "campaign stage timer reset")

	director.step(0.5, true, 0.8, bus)
	_assert_true(bus["stage_name"] == "military_base_approach", "campaign advance to base approach")

	director.step(0.5, true, 1.0, bus)
	_assert_true(bus["campaign_complete"] == true, "campaign complete after final stage")
	_assert_approx(bus["distortion_scalar"], 1.0, 0.001, "campaign max distortion clamp")

func _test_telemetry_blackbox() -> void:
	var blackbox = TelemetryBlackboxScript.new()
	blackbox.max_entries = 2
	var bus: Dictionary = {}

	blackbox.step(1.0, {"altitude_m": 1000.0}, bus)
	blackbox.step(2.0, {"altitude_m": 900.0}, bus)
	blackbox.step(3.0, {"altitude_m": 800.0}, bus)

	_assert_true(blackbox.count() == 2, "blackbox ring buffer capacity")
	_assert_approx(blackbox.latest()["timestamp_s"], 3.0, 0.001, "blackbox latest timestamp")
	_assert_approx(float((blackbox.latest()["snapshot"] as Dictionary)["altitude_m"]), 800.0, 0.001, "blackbox latest snapshot")
	_assert_true(bus["blackbox_entries"] == 2, "blackbox bus entry count")
