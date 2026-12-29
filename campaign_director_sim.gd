class_name CampaignDirectorSim
extends RefCounted

const STAGES: Array[String] = [
	"mountain_valley",
	"canyon_transition",
	"military_base_approach",
]

var stage_index: int = 0
var elapsed_in_stage_s: float = 0.0
var stage_complete: bool = false
var campaign_complete: bool = false
var distortion_scalar: float = 0.0

func _init(start_index: int = 0) -> void:
	stage_index = clampi(start_index, 0, STAGES.size() - 1)
	_update_distortion()

func get_current_stage() -> String:
	return STAGES[stage_index]

func advance_stage() -> bool:
	if stage_index + 1 < STAGES.size():
		stage_index += 1
		elapsed_in_stage_s = 0.0
		stage_complete = false
		_update_distortion()
		return true
	campaign_complete = true
	stage_complete = true
	return false

func step(
	dt: float,
	trigger_stage_advance: bool,
	goop_level: float,
	bus_state: Dictionary
) -> Dictionary:
	var safe_dt: float = maxf(dt, 0.0)
	if not campaign_complete:
		elapsed_in_stage_s += safe_dt
		if trigger_stage_advance:
			stage_complete = true
			advance_stage()

	var stage_base_distortion: float = float(stage_index) * 0.25
	distortion_scalar = clampf(stage_base_distortion + clampf(goop_level, 0.0, 1.0) * 0.5, 0.0, 1.0)

	bus_state["stage_index"] = stage_index
	bus_state["stage_name"] = get_current_stage()
	bus_state["elapsed_in_stage_s"] = elapsed_in_stage_s
	bus_state["stage_complete"] = stage_complete
	bus_state["campaign_complete"] = campaign_complete
	bus_state["distortion_scalar"] = distortion_scalar
	return bus_state

func _update_distortion() -> void:
	distortion_scalar = clampf(float(stage_index) * 0.25, 0.0, 1.0)
