class_name WorldBuilder
extends Node
## Строит мир: земля, дороги, замок, деревню, лагерь, лес, руины и крепость.

var _mats := {}
var _protected: Array = []

func build(main: Node3D) -> void:
	_environment(main)
	_ground(main)
	_zones(main)
	_boundary(main)

func _mat(c: Color, rough: float = 0.9, emis: bool = false) -> StandardMaterial3D:
	var key := "%s|%.2f|%s" % [c, rough, emis]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if emis:
		m.emission_enabled = true
		m.emission = c
	_mats[key] = m
	return m

func _mesh(main: Node3D, mesh: Mesh, color: Color, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, rough: float = 0.9, emis: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(color, rough, emis)
	mi.position = pos
	mi.rotation = rot
	main.add_child(mi)
	return mi

func _box(main: Node3D, size: Vector3, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO, rough: float = 0.9) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(main, b, color, pos, rot, rough)

func _solid(main: Node3D, size: Vector3, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = pos
	body.rotation = rot
	main.add_child(body)
	return body

func _cyl(main: Node3D, top: float, bottom: float, height: float, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	return _mesh(main, m, color, pos, rot)

func _sphere(main: Node3D, radius: float, color: Color, pos: Vector3, emis: bool = false) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	return _mesh(main, m, color, pos, Vector3.ZERO, 0.85, emis)

func _wall_x(main: Node3D, x0: float, x1: float, z: float, height: float, thick: float, color: Color) -> void:
	var len := absf(x1 - x0)
	if len < 0.1:
		return
	var center := Vector3((x0 + x1) * 0.5, height * 0.5, z)
	_box(main, Vector3(len, height, thick), color, center)
	_solid(main, Vector3(len, height, thick), center)

func _wall_z(main: Node3D, z0: float, z1: float, x: float, height: float, thick: float, color: Color) -> void:
	var len := absf(z1 - z0)
	if len < 0.1:
		return
	var center := Vector3(x, height * 0.5, (z0 + z1) * 0.5)
	_box(main, Vector3(thick, height, len), color, center)
	_solid(main, Vector3(thick, height, len), center)

# ---------------------------------------------------------------- окружение

func _environment(main: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.5, 0.68, 0.9)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.95, 0.85)
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.8, 0.9)
	env.fog_density = 0.005
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	main.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.shadow_bias = 0.06
	main.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.name = "Fill"
	fill.rotation_degrees = Vector3(-28, 145, 0)
	fill.light_energy = 0.35
	fill.shadow_enabled = false
	main.add_child(fill)

func _ground(main: Node3D) -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 520)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.53, 0.32)
	mat.roughness = 1.0
	mi.material_override = mat
	mi.position = Vector3(130, 0, 0)
	main.add_child(mi)

	var i := 0
	for zone in GameData.ZONES:
		var c: Vector3 = zone["center"]
		var r: float = zone["radius"]
		var patch := PlaneMesh.new()
		patch.size = Vector2(r * 2.0, r * 2.0)
		var pmi := MeshInstance3D.new()
		pmi.mesh = patch
		var pm2 := StandardMaterial3D.new()
		pm2.albedo_color = zone["ground"]
		pm2.roughness = 1.0
		pmi.material_override = pm2
		pmi.position = Vector3(c.x, 0.02 + i * 0.002, c.z)
		main.add_child(pmi)
		i += 1

	var road := PlaneMesh.new()
	road.size = Vector2(1320, 9)
	var rmi := MeshInstance3D.new()
	rmi.mesh = road
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.52, 0.44, 0.32)
	rm.roughness = 1.0
	rmi.material_override = rm
	rmi.position = Vector3(130, 0.035, 0)
	main.add_child(rmi)

	for path in [Vector3(-165, 0, 0), Vector3(-430, 0, 0), Vector3(660, 0, 0)]:
		var pp := PlaneMesh.new()
		pp.size = Vector2(60, 7)
		var pmi2 := MeshInstance3D.new()
		pmi2.mesh = pp
		var pm3 := StandardMaterial3D.new()
		pm3.albedo_color = Color(0.5, 0.43, 0.31)
		pmi2.material_override = pm3
		pmi2.position = Vector3(path.x, 0.032, path.z)
		main.add_child(pmi2)

func _boundary(main: Node3D) -> void:
	var h := 8.0
	_wall_x(main, -540, 800, -236, h, 6, Color(0.3, 0.3, 0.34))
	_wall_x(main, -540, 800, 236, h, 6, Color(0.3, 0.3, 0.34))
	_wall_z(main, -236, 236, -532, h, 6, Color(0.3, 0.3, 0.34))
	_wall_z(main, -236, 236, 792, h, 6, Color(0.3, 0.3, 0.34))
	for x in range(-520, 800, 40):
		_sphere(main, 9.0, Color(0.28, 0.3, 0.35), Vector3(x, 1.0, -240))
		_sphere(main, 9.0, Color(0.28, 0.3, 0.35), Vector3(x, 1.0, 240))

# ---------------------------------------------------------------- зоны

func _zones(main: Node3D) -> void:
	for zone in GameData.ZONES:
		var id := str(zone["id"])
		if not GameData.ENABLED_ZONES.has(id):
			continue
		match id:
			"castle": _castle(main)
			"village": _village(main)
			"forest": _forest(main)
			"ruins": _ruins(main)
			"fortress": _fortress(main)
			"camp": _camp(main)
			_: pass

func _protect(pos: Vector3, radius: float) -> void:
	_protected.append({"pos": pos, "radius": radius})

func _is_clear(pos: Vector3) -> bool:
	if absf(pos.z) < 9.0:
		return false
	for p in _protected:
		if pos.distance_to(p["pos"]) < float(p["radius"]):
			return false
	return true

func _tree(main: Node3D, pos: Vector3, s: float) -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.16 * s
	trunk.bottom_radius = 0.3 * s
	trunk.height = 1.7 * s
	_mesh(main, trunk, Color(0.4, 0.28, 0.16), pos + Vector3(0, 0.85 * s, 0))
	var fol := SphereMesh.new()
	fol.radius = 1.15 * s
	fol.height = 2.1 * s
	_mesh(main, fol, Color(0.18, 0.42, 0.18), pos + Vector3(0, 2.3 * s, 0))
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.4 * s
	cyl.height = 2.2 * s
	cs.shape = cyl
	cs.position = pos + Vector3(0, 1.1 * s, 0)
	body.add_child(cs)
	main.add_child(body)

func _rock(main: Node3D, pos: Vector3, s: float) -> void:
	var m := SphereMesh.new()
	m.radius = 0.9 * s
	m.height = 1.2 * s
	_mesh(main, m, Color(0.5, 0.5, 0.52), pos + Vector3(0, 0.4 * s, 0))
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.8 * s
	cs.shape = sph
	cs.position = pos + Vector3(0, 0.4 * s, 0)
	body.add_child(cs)
	main.add_child(body)

func _bush(main: Node3D, pos: Vector3, s: float) -> void:
	var m := SphereMesh.new()
	m.radius = 0.7 * s
	m.height = 1.0 * s
	_mesh(main, m, Color(0.25, 0.5, 0.25), pos + Vector3(0, 0.4 * s, 0))

func _house(main: Node3D, pos: Vector3, rot_y: float, w: float, d: float, h: float, wall_c: Color, roof_c: Color) -> void:
	_box(main, Vector3(w, h, d), wall_c, pos + Vector3(0, h * 0.5, 0), Vector3(0, rot_y, 0))
	_solid(main, Vector3(w, h, d), pos + Vector3(0, h * 0.5, 0), Vector3(0, rot_y, 0))
	var roof_h := h * 0.6
	var half := w * 0.5
	var slope := sqrt(half * half + roof_h * roof_h) * 1.12
	var ang := atan2(roof_h, half)
	var left := _box(main, Vector3(slope, 0.16, d * 1.18), roof_c, pos + Vector3(-half * 0.5, h + roof_h * 0.5, 0), Vector3(0, rot_y, ang))
	left.rotation = Vector3(0, rot_y, ang)
	var right := _box(main, Vector3(slope, 0.16, d * 1.18), roof_c, pos + Vector3(half * 0.5, h + roof_h * 0.5, 0), Vector3(0, rot_y, -ang))
	right.rotation = Vector3(0, rot_y, -ang)
	var dir := Vector3(0, 0, 1).rotated(Vector3.UP, rot_y)
	var door := _box(main, Vector3(1.1, 2.0, 0.18), Color(0.32, 0.22, 0.12), pos + dir * (d * 0.5 + 0.06) + Vector3(0, 1.0, 0))
	door.rotation.y = rot_y

func _tower(main: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> void:
	_cyl(main, radius, radius * 1.08, height, color, pos + Vector3(0, height * 0.5, 0))
	_cyl(main, 0.05, radius * 1.15, radius * 1.6, color.darkened(0.15), pos + Vector3(0, height + radius * 0.8, 0))
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	cs.shape = cyl
	cs.position = pos + Vector3(0, height * 0.5, 0)
	body.add_child(cs)
	main.add_child(body)

func _banner(main: Node3D, pos: Vector3, color: Color) -> void:
	_box(main, Vector3(0.9, 1.6, 0.1), color, pos)

# ---------------------------------------------------------------- замок

func _castle(main: Node3D) -> void:
	var c := Color(0.62, 0.6, 0.56)
	var dark := Color(0.45, 0.43, 0.4)
	_wall_x(main, -498, -364, -64, 8, 3.5, c)
	_wall_x(main, -498, -364, 64, 8, 3.5, c)
	_wall_z(main, -64, 64, -498, 8, 3.5, c)
	_wall_z(main, -64, -7, -364, 8, 3.5, c)
	_wall_z(main, 7, 64, -364, 8, 3.5, c)
	_box(main, Vector3(3.5, 10, 16), dark, Vector3(-364, 9, 0))
	_solid(main, Vector3(3.5, 10, 16), Vector3(-364, 9, 0))
	_tower(main, Vector3(-498, 0, -64), 5, 14, c)
	_tower(main, Vector3(-498, 0, 64), 5, 14, c)
	_tower(main, Vector3(-364, 0, -64), 5, 14, c)
	_tower(main, Vector3(-364, 0, 64), 5, 14, c)
	_box(main, Vector3(20, 17, 15), c, Vector3(-472, 8.5, -28))
	_solid(main, Vector3(20, 17, 15), Vector3(-472, 8.5, -28))
	_box(main, Vector3(22, 2.2, 17), dark, Vector3(-472, 18, -28))
	_box(main, Vector3(3, 2.2, 3), dark, Vector3(-446, 1.1, 34))
	_box(main, Vector3(1.2, 3.2, 0.3), Color(0.55, 0.12, 0.15), Vector3(-446, 1.6, 35.4))
	_banner(main, Vector3(-497, 5.5, 0), Color(0.7, 0.15, 0.2))
	_banner(main, Vector3(-470, 8, -20.4), Color(0.2, 0.3, 0.7))
	for z in [-20, -10, 10, 20]:
		_banner(main, Vector3(-365.8, 5.5, z), Color(0.75, 0.6, 0.2))
	_protect(Vector3(-430, 0, 0), 70)
	_protect(Vector3(-472, 0, -28), 22)

# ---------------------------------------------------------------- деревня

func _village(main: Node3D) -> void:
	_house(main, Vector3(-188, 0, 28), 0.2, 7, 5.5, 3.2, Color(0.72, 0.6, 0.42), Color(0.5, 0.24, 0.18))
	_house(main, Vector3(-150, 0, -34), -0.15, 6, 5, 3.0, Color(0.68, 0.56, 0.4), Color(0.42, 0.3, 0.2))
	_house(main, Vector3(-116, 0, 26), 0.1, 6.5, 5, 3.1, Color(0.75, 0.64, 0.46), Color(0.55, 0.28, 0.2))
	_house(main, Vector3(-98, 0, -18), 0.0, 6, 5, 3.0, Color(0.66, 0.54, 0.38), Color(0.45, 0.26, 0.18))
	_house(main, Vector3(-176, 0, 6), 1.57, 6, 5, 3.0, Color(0.7, 0.58, 0.42), Color(0.5, 0.25, 0.18))
	_cyl(main, 1.2, 1.3, 1.1, Color(0.5, 0.5, 0.52), Vector3(-145, 0.55, 6))
	_solid(main, Vector3(2.4, 1.1, 2.4), Vector3(-145, 0.55, 6))
	_box(main, Vector3(4.2, 0.25, 3.0), Color(0.55, 0.4, 0.22), Vector3(-120, 1.5, 4))
	_solid(main, Vector3(4.2, 1.5, 3.0), Vector3(-120, 0.75, 4))
	_box(main, Vector3(4.6, 0.18, 3.4), Color(0.8, 0.25, 0.25), Vector3(-120, 2.5, 4))
	for x in [-196, -188, -180]:
		_box(main, Vector3(0.25, 1.0, 3.0), Color(0.45, 0.32, 0.18), Vector3(x, 0.5, 40))
	for i in 6:
		_tree(main, Vector3(-205 + i * 9.0, 0, -52), 0.9 + randf() * 0.5)
	_protect(Vector3(-165, 0, 0), 80)
	_protect(Vector3(-120, 0, 4), 10)

# ---------------------------------------------------------------- лагерь

func _camp(main: Node3D) -> void:
	for i in 8:
		var a := TAU * i / 8.0
		_sphere(main, 0.28, Color(0.5, 0.5, 0.52), Vector3(-24 + cos(a) * 1.1, 0.2, 0 + sin(a) * 1.1))
	_sphere(main, 0.55, Color(1.0, 0.55, 0.15), Vector3(-24, 0.5, 0), true)
	_box(main, Vector3(2.2, 0.18, 0.3), Color(0.4, 0.28, 0.16), Vector3(-24, 0.15, 0))
	_box(main, Vector3(0.3, 0.18, 2.2), Color(0.4, 0.28, 0.16), Vector3(-24, 0.15, 0))
	_box(main, Vector3(2.6, 2.2, 0.25), Color(0.45, 0.32, 0.2), Vector3(-30, 1.1, -6), Vector3(0, 0.4, 0))
	_box(main, Vector3(2.6, 2.2, 0.25), Color(0.45, 0.32, 0.2), Vector3(-16, 1.1, 6), Vector3(0, -0.3, 0))
	_box(main, Vector3(1.4, 0.8, 1.4), Color(0.5, 0.35, 0.18), Vector3(-30, 0.4, 3))
	_protect(Vector3(-24, 0, 0), 16)

# ---------------------------------------------------------------- лес

func _forest(main: Node3D) -> void:
	_protect(Vector3(120, 0, 0), 190)
	var clearings := [Vector3(40, 0, -62), Vector3(120, 0, -72), Vector3(202, 0, -52), Vector3(72, 0, 42), Vector3(292, 0, 0)]
	for c in clearings:
		_protect(c, 9)
	var count := 0
	var attempts := 0
	while count < 130 and attempts < 900:
		attempts += 1
		var x := randf_range(10.0, 285.0)
		var z := randf_range(-195.0, 195.0)
		var p := Vector3(x, 0, z)
		if not _is_clear(p):
			continue
		var ok := true
		for c in clearings:
			if p.distance_to(c) < 8.0:
				ok = false
				break
		if not ok:
			continue
		_tree(main, p, 0.85 + randf() * 0.8)
		count += 1
	for i in 22:
		var x := randf_range(5.0, 290.0)
		var z := randf_range(-190.0, 190.0)
		var p := Vector3(x, 0, z)
		if _is_clear(p):
			_bush(main, p, 0.7 + randf() * 0.9)
	for i in 10:
		var x := randf_range(5.0, 290.0)
		var z := randf_range(-190.0, 190.0)
		var p := Vector3(x, 0, z)
		if _is_clear(p):
			_rock(main, p, 0.6 + randf() * 0.8)
	_gate(main, Vector3(292, 0, 0), "gate_forest", 16, 6)

func _gate(main: Node3D, pos: Vector3, gate_id: String, width: float, height: float) -> void:
	var root := StaticBody3D.new()
	root.collision_layer = 1
	root.collision_mask = 0
	root.position = pos
	root.add_to_group("gates")
	root.set_meta("gate_id", gate_id)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.7, height, width)
	mi.mesh = bm
	mi.material_override = _mat(Color(0.42, 0.29, 0.15))
	mi.position = Vector3(0, height * 0.5, 0)
	root.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.7, height, width)
	cs.shape = sh
	cs.position = Vector3(0, height * 0.5, 0)
	root.add_child(cs)
	main.add_child(root)

# ---------------------------------------------------------------- руины

func _ruins(main: Node3D) -> void:
	var stone := Color(0.66, 0.64, 0.58)
	for i in 9:
		var a := TAU * i / 9.0
		var p := Vector3(420 + cos(a) * 42.0, 0, sin(a) * 42.0)
		var h := 5.0 + randf() * 3.0
		_cyl(main, 0.7, 0.85, h, stone, p + Vector3(0, h * 0.5, 0))
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.8
		cyl.height = h
		cs.shape = cyl
		cs.position = p + Vector3(0, h * 0.5, 0)
		body.add_child(cs)
		main.add_child(body)
	_wall_x(main, 356, 392, -58, 3.2, 2.0, stone)
	_wall_x(main, 356, 392, 58, 3.2, 2.0, stone)
	_wall_z(main, -58, -20, 352, 3.2, 2.0, stone)
	_wall_z(main, 20, 58, 352, 3.2, 2.0, stone)
	for i in 14:
		var p := Vector3(randf_range(350, 490), 0, randf_range(-60, 60))
		_rock(main, p, 0.5 + randf() * 0.9)
	_protect(Vector3(430, 0, 6), 10)
	_protect(Vector3(420, 0, 0), 50)

# ---------------------------------------------------------------- крепость

func _fortress(main: Node3D) -> void:
	var c := Color(0.34, 0.33, 0.38)
	var dark := Color(0.24, 0.23, 0.28)
	_wall_z(main, -228, -8, 560, 11, 4, c)
	_wall_z(main, 8, 228, 560, 11, 4, c)
	_wall_x(main, 560, 792, -228, 11, 4, c)
	_wall_x(main, 560, 792, 228, 11, 4, c)
	_wall_z(main, -228, 228, 792, 11, 4, c)
	_tower(main, Vector3(560, 0, -70), 6, 17, c)
	_tower(main, Vector3(560, 0, 70), 6, 17, c)
	_tower(main, Vector3(560, 0, -228), 7, 19, c)
	_tower(main, Vector3(560, 0, 228), 7, 19, c)
	_box(main, Vector3(26, 20, 20), c, Vector3(740, 10, -40))
	_solid(main, Vector3(26, 20, 20), Vector3(740, 10, -40))
	_box(main, Vector3(28, 2.4, 22), dark, Vector3(740, 21, -40))
	_banner(main, Vector3(558, 8, -30), Color(0.1, 0.1, 0.12))
	_banner(main, Vector3(558, 8, 30), Color(0.1, 0.1, 0.12))
	for z in [-20, 20]:
		_sphere(main, 0.5, Color(1.0, 0.5, 0.1), Vector3(600, 4.0, z), true)
	_cage(main, Vector3(686, 0, -20))
	_protect(Vector3(660, 0, 0), 120)
	_protect(Vector3(686, 0, -20), 8)
	_gate(main, Vector3(560, 0, 0), "gate_fortress", 16, 9)

func _cage(main: Node3D, pos: Vector3) -> void:
	var root := StaticBody3D.new()
	root.collision_layer = 1
	root.collision_mask = 0
	root.position = pos
	root.add_to_group("cage")
	var radius := 3.0
	var height := 3.4
	for i in 14:
		var a := TAU * i / 14.0
		var bar := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.07
		cyl.bottom_radius = 0.07
		cyl.height = height
		bar.mesh = cyl
		bar.material_override = _mat(Color(0.2, 0.2, 0.24))
		bar.position = Vector3(cos(a) * radius, height * 0.5, sin(a) * radius)
		root.add_child(bar)
	var top := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = radius + 0.25
	tc.bottom_radius = radius + 0.25
	tc.height = 0.18
	top.mesh = tc
	top.material_override = _mat(Color(0.2, 0.2, 0.24))
	top.position = Vector3(0, height, 0)
	root.add_child(top)
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	var cyl2 := CylinderShape3D.new()
	cyl2.radius = radius
	cyl2.height = height
	cs.shape = cyl2
	cs.position = Vector3(0, height * 0.5, 0)
	root.add_child(cs)
	main.add_child(root)
