extends Node
## Визуальные эффекты: трассы выстрелов, вспышки, ударные волны.

var world: Node3D = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _get_world() -> Node3D:
	if world != null and is_instance_valid(world):
		return world
	var cs := get_tree().current_scene
	return cs

func tracer(from: Vector3, to: Vector3, color: Color) -> void:
	var w := _get_world()
	if w == null:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.07, 0.07, maxf(0.1, from.distance_to(to)))
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	mi.position = (from + to) * 0.5
	w.add_child(mi)
	mi.look_at(to, Vector3.UP)
	var tw := create_tween()
	tw.tween_interval(0.22)
	tw.tween_callback(mi.queue_free)

func spark(pos: Vector3, color: Color) -> void:
	var w := _get_world()
	if w == null:
		return
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	mi.position = pos
	w.add_child(mi)
	var tw := create_tween()
	tw.tween_property(mi, "scale", Vector3(2.4, 2.4, 2.4), 0.35)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.tween_callback(mi.queue_free)

func ring(pos: Vector3, color: Color, radius: float = 3.0) -> void:
	var w := _get_world()
	if w == null:
		return
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.5
	cm.bottom_radius = 0.5
	cm.height = 0.06
	mi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	mi.position = pos + Vector3(0, 0.06, 0)
	w.add_child(mi)
	var tw := create_tween()
	tw.tween_property(mi, "scale", Vector3(radius * 2.0, 1.0, radius * 2.0), 0.4)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.4)
	tw.tween_callback(mi.queue_free)
