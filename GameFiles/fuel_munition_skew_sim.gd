class_name FuelMunitionSkewSim
extends RefCounted

var fuel_capacity_kg: float = 3200.0
var munition_capacity: int = 6
var fuel_ratio: float = 1.0
var munition_ratio: float = 1.0
var fuel_skew_ratio: float = 1.0
var low_fuel_warning: bool = false

func _init(fuel_capacity: float = 3200.0, munition_cap: int = 6) -> void:
	fuel_capacity_kg = maxf(fuel_capacity, 1.0)
	munition_capacity = maxi(munition_cap, 1)

func step(
	fuel_kg: float,
	munitions_remaining: int,
	distortion_amount: float,
	bus_state: Dictionary
) -> Dictionary:
	var clamped_fuel: float = clampf(fuel_kg, 0.0, fuel_capacity_kg)
	var clamped_ammo: int = clampi(munitions_remaining, 0, munition_capacity)
	var skew: float = clampf(distortion_amount, 0.0, 1.0)

	fuel_ratio = clamped_fuel / fuel_capacity_kg
	munition_ratio = float(clamped_ammo) / float(munition_capacity)
	fuel_skew_ratio = clampf(fuel_ratio * (1.0 - 0.35 * skew) + (0.20 * skew * (1.0 - fuel_ratio)), 0.0, 1.0)
	low_fuel_warning = fuel_ratio <= 0.15

	bus_state["fuel_ratio"] = fuel_ratio
	bus_state["munition_ratio"] = munition_ratio
	bus_state["fuel_skew_ratio"] = fuel_skew_ratio
	bus_state["low_fuel_warning"] = low_fuel_warning
	return bus_state
