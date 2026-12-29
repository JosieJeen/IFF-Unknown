class_name CommsAudioDspSim
extends RefCounted

const BUS_LAYOUT_PATH := "res://systems/comms_audio_dsp/comms_bus_layout.tres"

var layout_available: bool = false
var bus_layout: Resource = null
var radio_static_db: float = -36.0
var lowpass_cutoff_hz: float = 18000.0
var distortion_drive: float = 0.0
var comms_garbled: bool = false

func _init() -> void:
	refresh_layout_status()

func refresh_layout_status() -> bool:
	layout_available = ResourceLoader.exists(BUS_LAYOUT_PATH)
	if layout_available:
		bus_layout = ResourceLoader.load(BUS_LAYOUT_PATH)
	else:
		bus_layout = null
	return layout_available

func step(
	dt: float,
	goop_level: float,
	lidar_active: bool,
	rwr_lock_warning: bool,
	bus_state: Dictionary
) -> Dictionary:
	var safe_dt: float = maxf(dt, 0.0)
	var goop: float = clampf(goop_level, 0.0, 1.0)
	var stress: float = clampf(goop * 0.7 + (0.2 if lidar_active else 0.0) + (0.35 if rwr_lock_warning else 0.0), 0.0, 1.0)

	var target_static_db: float = lerpf(-36.0, -4.0, stress)
	var target_cutoff_hz: float = lerpf(18000.0, 650.0, stress)
	var blend: float = clampf(safe_dt * 6.0, 0.0, 1.0)

	radio_static_db = lerpf(radio_static_db, target_static_db, blend)
	lowpass_cutoff_hz = lerpf(lowpass_cutoff_hz, target_cutoff_hz, blend)
	distortion_drive = clampf(stress * 0.85, 0.0, 1.0)
	comms_garbled = stress >= 0.55

	bus_state["layout_available"] = layout_available
	bus_state["radio_static_db"] = radio_static_db
	bus_state["lowpass_cutoff_hz"] = lowpass_cutoff_hz
	bus_state["distortion_drive"] = distortion_drive
	bus_state["comms_garbled"] = comms_garbled
	return bus_state
