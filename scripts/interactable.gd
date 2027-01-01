class_name Interactable
extends StaticBody3D
## Статический объект, с которым можно взаимодействовать (F): ящик, кристалл, меч, записка.

var kind: String = "chest"
var label: String = "Осмотреть"
var data: Dictionary = {}
var one_shot: bool = true
var used: bool = false
var _spin: Node3D = null
var _time: float = 0.0

func setup(props: Dictionary = {}) -> void:
	kind = str(props.get("kind", "chest"))
	label = str(props.get("label", _default_label()))
	data = props
	one_shot = bool(props.get("one_shot", true))
	add_to_group("interactables")
	add_to_group("minimap")

func _default_label() -> String:
	match kind:
		"chest": return "Открыть ящик"
		"pedestal": return "Активировать кристалл"
		"sword": return "Взять легендарный меч"
		"note": return "Прочитать записку"
		_: return "Осмотреть"

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_build()

func get_interact_label() -> String:
	return label

func interact() -> void:
	if used and one_shot:
		return
	used = true
	var mains := get_tree().get_nodes_in_group("main")
	if mains.size() > 0:
		mains[0].on_interactable(self)

func _process(delta: float) -> void:
	_time += delta
	if _spin != null:
		_spin.rotation.y += delta * 1.6
		_spin.position.y = _spin.get_meta("base_y", 1.4) + sin(_time * 2.0) * 0.12

func _mat(color: Color, emissive: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	if emissive:
		m.emission_enabled = true
		m.emission = color
	return m

func _box(size: Vector3, color: Color, pos: Vector3, emissive: bool = false, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color, emissive)
	mi.position = pos
	(parent if parent != null else self).add_child(mi)
	return mi

func _cyl(top: float, bottom: float, height: float, color: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top
	cm.bottom_radius = bottom
	cm.height = height
	mi.mesh = cm
	mi.material_override = _mat(color)
	mi.position = pos
	add_child(mi)
	return mi

func _sphere(radius: float, color: Color, pos: Vector3, emissive: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	mi.mesh = sm
	mi.material_override = _mat(color, emissive)
	mi.position = pos
	add_child(mi)
	return mi

func _build() -> void:
	match kind:
		"chest":
			_box(Vector3(0.95, 0.6, 0.65), Color(0.5, 0.33, 0.16), Vector3(0, 0.3, 0))
			_box(Vector3(1.0, 0.16, 0.7), Color(0.62, 0.42, 0.2), Vector3(0, 0.66, 0))
			_collision(BoxShape3D.new(), Vector3(1.0, 0.75, 0.7), Vector3(0, 0.38, 0))
		"pedestal":
			_cyl(0.55, 0.7, 0.9, Color(0.6, 0.6, 0.64), Vector3(0, 0.45, 0))
			var cname := str(data.get("crystal", "red"))
			var col := Color(0.9, 0.2, 0.2)
			match cname:
				"green": col = Color(0.25, 0.9, 0.4)
				"blue": col = Color(0.3, 0.55, 0.95)
			_sphere(0.34, col, Vector3(0, 1.25, 0), true)
			_collision(BoxShape3D.new(), Vector3(1.2, 1.2, 1.2), Vector3(0, 0.6, 0))
		"sword":
			_cyl(0.6, 0.75, 0.7, Color(0.55, 0.55, 0.6), Vector3(0, 0.35, 0))
			_spin = Node3D.new()
			_spin.set_meta("base_y", 1.45)
			_spin.position = Vector3(0, 1.45, 0)
			add_child(_spin)
			var blade := _box(Vector3(0.12, 1.1, 0.12), Color(0.9, 0.95, 1.0), Vector3(0, 0.0, 0), true, _spin)
			_collision(BoxShape3D.new(), Vector3(1.2, 1.0, 1.2), Vector3(0, 0.5, 0))
		"note":
			_cyl(0.06, 0.08, 1.1, Color(0.4, 0.3, 0.2), Vector3(0, 0.55, 0))
			_box(Vector3(0.5, 0.35, 0.04), Color(0.95, 0.92, 0.8), Vector3(0, 1.2, 0))
			_collision(BoxShape3D.new(), Vector3(0.6, 1.2, 0.4), Vector3(0, 0.6, 0))
		_:
			_box(Vector3(0.8, 0.8, 0.8), Color(0.6, 0.6, 0.6), Vector3(0, 0.4, 0))
			_collision(BoxShape3D.new(), Vector3(0.9, 0.9, 0.9), Vector3(0, 0.4, 0))

func _collision(shape: Shape3D, extents: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	if shape is BoxShape3D:
		(shape as BoxShape3D).size = extents
	cs.shape = shape
	cs.position = pos
	add_child(cs)
