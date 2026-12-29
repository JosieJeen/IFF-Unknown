class_name StallMarginSim
extends RefCounted

var smoothing_alpha: float = 0.25
var critical_aoa_deg: float = 15.0
var buffet_ratio_threshold: float = 0.25
var buffet_recovery_ratio: float = 0.35

var margin_ratio: float = 1.0
var buffet_active: bool = false

func _init(
	alpha: float = 0.25,
	critical_aoa: float = 15.0,
	buffet_threshold: float = 0.25,
	recovery_ratio: float = 0.35
) -> void:
	smoothing_alpha = clampf(alpha, 0.01, 1.0)
	critical_aoa_deg = maxf(critical_aoa, 0.1)
	buffet_ratio_threshold = clampf(buffet_threshold, 0.0, 1.0)
	buffet_recovery_ratio = clampf(recovery_ratio, buffet_ratio_threshold, 1.0)

func step(dt: float, aoa_deg: float, stall_active: bool, bus_state: Dictionary) -> Dictionary:
	var safe_dt: float = maxf(dt, 0.0)
	var blend: float = 1.0 - pow(1.0 - smoothing_alpha, safe_dt * 60.0) if safe_dt > 0.0 else 0.0
	var raw_ratio: float = 0.0 if stall_active else clampf(1.0 - (absf(aoa_deg) / critical_aoa_deg), 0.0, 1.0)

	margin_ratio = lerpf(margin_ratio, raw_ratio, blend)

	if safe_dt > 0.0:
		if buffet_active:
			if not stall_active and margin_ratio >= buffet_recovery_ratio:
				buffet_active = false
		else:
			if stall_active or margin_ratio <= buffet_ratio_threshold:
				buffet_active = true

	bus_state["margin_ratio"] = margin_ratio
	bus_state["buffet_active"] = buffet_active
	return bus_state
