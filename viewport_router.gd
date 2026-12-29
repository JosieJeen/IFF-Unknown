class_name ViewportRouter
extends Node3D

const FlightTelemetrySimScript = preload("res://aircraft/flight_telemetry/flight_telemetry_sim.gd")
const StallMarginSimScript = preload("res://instruments/stall_margin/stall_margin_sim.gd")

@export var viewports_root_path: NodePath = NodePath("GaugeViewports")
@export var gauges_root_path: NodePath = NodePath("Gauges")
@export var auto_bind_on_ready: bool = true

@export var viewport_map: Dictionary = {
	"compass": NodePath("CompassViewport"),
	"altimeter": NodePath("AltimeterViewport"),
	"vsi": NodePath("VsiViewport"),
	"stall_margin": NodePath("StallMarginViewport"),
}

@export var gauge_target_map: Dictionary = {
	"compass": NodePath("CompassQuad"),
	"altimeter": NodePath("AltimeterQuad"),
	"vsi": NodePath("VsiQuad"),
	"stall_margin": NodePath("StallMarginQuad"),
}

var _bound_textures: Dictionary = {}
var _flight_sim := FlightTelemetrySimScript.new()
var _stall_sim := StallMarginSimScript.new()

func _ready() -> void:
	if auto_bind_on_ready:
		bind_all()
	var bus := _get_telemetry_bus()
	if bus != null and bus.has_signal("telemetry_updated"):
		var cb := Callable(self, "_on_telemetry_updated")
		if not bus.is_connected("telemetry_updated", cb):
			bus.connect("telemetry_updated", cb)

func bind_all() -> void:
	_bound_textures.clear()
	for gauge_key in viewport_map.keys():
		var vp := _resolve_viewport(String(gauge_key))
		var target := _resolve_gauge_target(String(gauge_key))
		if vp == null or target == null:
			continue
		var tex: ViewportTexture = vp.get_texture()
		if tex == null:
			continue
		if _apply_texture(target, tex):
			_bound_textures[gauge_key] = tex
			_push_gauge_view_binding(vp, String(gauge_key))

func get_bound_texture(gauge_key: String) -> ViewportTexture:
	return _bound_textures.get(gauge_key, null)

func step_sims_and_publish(
	dt: float,
	raw_pitch_deg: float,
	raw_roll_deg: float,
	raw_heading_deg: float,
	raw_airspeed_mps: float,
	raw_aoa_deg: float,
	raw_vertical_speed_mps: float
) -> void:
	var bus := _get_telemetry_bus()
	if bus == null:
		return

	var snapshot: Dictionary = bus.get_snapshot() if bus.has_method("get_snapshot") else {}
	var flight_section: Dictionary = snapshot.get("flight_telemetry", {}).duplicate(true)
	var instruments_section: Dictionary = snapshot.get("instruments", {}).duplicate(true)
	var stall_section: Dictionary = instruments_section.get("stall_margin", {}).duplicate(true)

	_flight_sim.step(
		dt,
		raw_pitch_deg,
		raw_roll_deg,
		raw_heading_deg,
		raw_airspeed_mps,
		raw_aoa_deg,
		raw_vertical_speed_mps,
		flight_section
	)
	_stall_sim.step(
		dt,
		float(flight_section.get("aoa_deg", 0.0)),
		bool(flight_section.get("stall_active", false)),
		stall_section
	)

	instruments_section["stall_margin"] = stall_section

	if bus.has_method("update_section"):
		bus.update_section("flight_telemetry", flight_section)
		bus.update_section("instruments", instruments_section)

func _on_telemetry_updated(section_name: String, section_data: Dictionary) -> void:
	for gauge_key in _bound_textures.keys():
		var vp := _resolve_viewport(String(gauge_key))
		if vp == null:
			continue
		for child in vp.get_children():
			if child.has_method("apply_telemetry"):
				child.call("apply_telemetry", section_name, section_data)

func _resolve_viewport(gauge_key: String) -> SubViewport:
	var root := get_node_or_null(viewports_root_path)
	var rel_path: NodePath = viewport_map.get(gauge_key, NodePath())
	if rel_path.is_empty():
		return null
	if root != null:
		var from_root := root.get_node_or_null(rel_path)
		if from_root is SubViewport:
			return from_root as SubViewport
	var direct := get_node_or_null(rel_path)
	return direct as SubViewport if direct is SubViewport else null

func _resolve_gauge_target(gauge_key: String) -> Node:
	var root := get_node_or_null(gauges_root_path)
	var rel_path: NodePath = gauge_target_map.get(gauge_key, NodePath())
	if rel_path.is_empty():
		return null
	if root != null:
		var from_root := root.get_node_or_null(rel_path)
		if from_root != null:
			return from_root
	return get_node_or_null(rel_path)

func _apply_texture(target: Node, tex: ViewportTexture) -> bool:
	if target is TextureRect:
		(target as TextureRect).texture = tex
		return true
	if target is Sprite3D:
		(target as Sprite3D).texture = tex
		return true
	if target is MeshInstance3D:
		var mesh_inst := target as MeshInstance3D
		var mat := mesh_inst.get_active_material(0)
		if mat == null and mesh_inst.mesh != null:
			mat = mesh_inst.mesh.surface_get_material(0)
		if mat is StandardMaterial3D:
			var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			dup.albedo_texture = tex
			mesh_inst.set_surface_override_material(0, dup)
			return true
		if mat is ShaderMaterial:
			var dup_shader := (mat as ShaderMaterial).duplicate() as ShaderMaterial
			dup_shader.set_shader_parameter("albedo_tex", tex)
			mesh_inst.set_surface_override_material(0, dup_shader)
			return true
	if target.has_method("set_viewport_texture"):
		target.call("set_viewport_texture", tex)
		return true
	return false

func _push_gauge_view_binding(vp: SubViewport, gauge_key: String) -> void:
	for child in vp.get_children():
		if child.has_method("bind_gauge_key"):
			child.call("bind_gauge_key", gauge_key)

func _get_telemetry_bus() -> Node:
	if Engine.is_editor_hint():
		return null
	var tree := get_tree()
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null(^"/root/TelemetryBus")
