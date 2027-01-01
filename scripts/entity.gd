class_name Entity
extends CharacterBody3D
## Базовый класс всех живых существ: здоровье, полоска здоровья, движение, модель.

signal died(entity)

@export var display_name: String = ""
@export var team: String = "enemy"
@export var max_hp: float = 100.0
@export var hp: float = 100.0
@export var move_speed: float = 5.0
@export var entity_radius: float = 0.6
@export var entity_height: float = 2.0
@export var blocking_front: bool = false

var dead: bool = false
var parts: Dictionary = {}
var _bar: Sprite3D = null
var _flash: float = 0.0
var _swing: float = 0.0
var _death_timer: float = 0.0
var _fading: bool = false
var _bob: float = 0.0
var _body_mat: StandardMaterial3D = null
var _body_base: Color = Color(1, 1, 1)

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 3
const LAYER_FRIEND := 4

func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	up_direction = Vector3.UP
	var layer := LAYER_FRIEND
	match team:
		"player": layer = LAYER_PLAYER
		"enemy": layer = LAYER_ENEMY
		"friend": layer = LAYER_FRIEND
	collision_layer = layer
	collision_mask = LAYER_WORLD
	add_to_group("entities")
	add_to_group("minimap")
	_setup_visual()
	_make_hp_bar()
	if not display_name.is_empty():
		add_to_group("interactables")

func _process(delta: float) -> void:
	_tick(delta)
	if _fading:
		_death_timer -= delta
		if parts.has("root") and is_instance_valid(parts["root"]):
			parts["root"].position.y -= delta * 1.2
			var s: float = max(0.05, parts["root"].scale.x - delta * 0.9)
			parts["root"].scale = Vector3(s, s, s)
		if _death_timer <= 0.0:
			queue_free()

func _physics_process(delta: float) -> void:
	_tick_physics(delta)

func _tick_physics(_delta: float) -> void:
	pass

func _tick(delta: float) -> void:
	if _flash > 0.0:
		_flash = max(0.0, _flash - delta)
		if _body_mat != null:
			_body_mat.albedo_color = Color(1, 0.35, 0.35) if _flash > 0.0 else _body_base
	if _swing > 0.0 and parts.has("swing"):
		_swing = max(0.0, _swing - delta)
		var p := 1.0 - (_swing / 0.32)
		parts["swing"].rotation.x = lerp(-0.25, -1.9, clampf(p, 0.0, 1.0))
	if parts.has("body"):
		if velocity.length() > 0.6:
			_bob += delta * 11.0
			parts["body"].position.y = 0.95 + abs(sin(_bob)) * 0.07
		else:
			parts["body"].position.y = 0.95

func _setup_visual() -> void:
	_apply_visual({})

func _apply_visual(opts: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "Model"
	var body_color: Color = opts.get("body", Color(0.62, 0.62, 0.68))
	var accent: Color = opts.get("accent", Color(0.92, 0.86, 0.74))
	var scale_v: float = opts.get("scale", 1.0)

	var body := _make_mesh(CapsuleMesh.new(), body_color)
	body.mesh.radius = 0.42
	body.mesh.height = 1.15
	body.position.y = 0.95
	root.add_child(body)
	_body_mat = body.material_override as StandardMaterial3D
	_body_base = body_color

	var head := _make_mesh(SphereMesh.new(), accent)
	head.mesh.radius = 0.3
	head.mesh.height = 0.62
	head.position.y = 1.84
	root.add_child(head)

	for side in [-1.0, 1.0]:
		var leg := _make_mesh(BoxMesh.new(), body_color.darkened(0.25))
		leg.mesh.size = Vector3(0.2, 0.55, 0.22)
		leg.position = Vector3(side * 0.18, 0.28, 0.0)
		root.add_child(leg)
		var arm := _make_mesh(BoxMesh.new(), body_color.darkened(0.1))
		arm.mesh.size = Vector3(0.15, 0.62, 0.15)
		arm.position = Vector3(side * 0.56, 1.12, 0.0)
		root.add_child(arm)

	var swing := Node3D.new()
	swing.name = "Swing"
	swing.position = Vector3(0.56, 1.05, 0.08)
	root.add_child(swing)
	var blade := _make_mesh(BoxMesh.new(), Color(0.86, 0.88, 0.92))
	blade.mesh.size = Vector3(0.09, 0.95, 0.09)
	blade.position = Vector3(0.0, 0.5, 0.0)
	swing.add_child(blade)
	var hilt := _make_mesh(BoxMesh.new(), Color(0.45, 0.32, 0.16))
	hilt.mesh.size = Vector3(0.2, 0.09, 0.14)
	hilt.position = Vector3(0.0, 0.02, 0.0)
	swing.add_child(hilt)

	var ring := _make_mesh(CylinderMesh.new(), _ring_color())
	ring.mesh.top_radius = 0.72
	ring.mesh.bottom_radius = 0.72
	ring.mesh.height = 0.05
	ring.position.y = 0.03
	root.add_child(ring)

	root.scale = Vector3(scale_v, scale_v, scale_v)
	add_child(root)
	parts = {"root": root, "body": body, "head": head, "swing": swing, "ring": ring}

func _ring_color() -> Color:
	match team:
		"player": return Color(0.25, 0.55, 0.95, 0.85)
		"enemy": return Color(0.85, 0.2, 0.2, 0.8)
		"friend": return Color(0.25, 0.85, 0.4, 0.85)
		_: return Color(0.2, 0.8, 0.85, 0.8)

func _make_mesh(mesh: Mesh, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	mat.metallic = 0.0
	mi.material_override = mat
	return mi

func _make_hp_bar() -> void:
	if team == "npc" or team == "player":
		return
	_bar = Sprite3D.new()
	_bar.name = "HPBar"
	_bar.pixel_size = 0.012
	_bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bar.position = Vector3(0, entity_height + 0.6, 0)
	_bar.texture = _make_bar_texture(1.0, Color(0.85, 0.15, 0.15))
	add_child(_bar)
	_update_hp_bar()

func _make_bar_texture(ratio: float, color: Color) -> ImageTexture:
	var img := Image.create(100, 10, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.04, 0.04, 0.04, 0.85))
	var w := int(round(96.0 * clampf(ratio, 0.0, 1.0)))
	if w > 0:
		img.fill_rect(Rect2i(2, 2, w, 6), color)
	return ImageTexture.create_from_image(img)

func _update_hp_bar() -> void:
	if _bar == null:
		return
	var ratio := 0.0 if max_hp <= 0.0 else clampf(hp / max_hp, 0.0, 1.0)
	var col := Color(0.85, 0.15, 0.15)
	if team == "friend":
		col = Color(0.2, 0.85, 0.3)
	elif team == "player":
		col = Color(0.2, 0.6, 0.95)
	_bar.texture = _make_bar_texture(ratio, col)

func play_swing() -> void:
	_swing = 0.32

func flash() -> void:
	_flash = 0.12

func is_alive() -> bool:
	return not dead

func take_damage(amount: float, from: Node3D = null) -> void:
	if dead:
		return
	if blocking_front and from != null:
		var to_attacker := (from.global_position - global_position).normalized()
		if get_forward().dot(to_attacker) > 0.25:
			amount *= 0.2
	hp -= amount
	flash()
	_update_hp_bar()
	if hp <= 0.0:
		die()

func heal(amount: float) -> void:
	if dead:
		return
	hp = min(max_hp, hp + amount)
	_update_hp_bar()

func die() -> void:
	if dead:
		return
	dead = true
	hp = 0.0
	if _bar != null:
		_bar.visible = false
	velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0
	_fading = true
	_death_timer = 0.85
	emit_signal("died", self)
	_on_death()

func _on_death() -> void:
	pass

# ---------------------------------------------------------------- движение

func walk_to(target_pos: Vector3, speed: float, delta: float) -> void:
	var to := target_pos - global_position
	to.y = 0.0
	var dist := to.length()
	if dist < 0.1:
		velocity = Vector3.ZERO
		return
	var dir := to / dist
	velocity = dir * speed
	move_and_slide()
	_face(dir)

func walk_dir(dir: Vector3, speed: float) -> void:
	var d := dir
	d.y = 0.0
	if d.length_squared() < 0.0001:
		velocity = Vector3.ZERO
		return
	velocity = d.normalized() * speed
	move_and_slide()
	_face(d)

func _face(dir: Vector3) -> void:
	if dir.length_squared() < 0.0001:
		return
	var ang := atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, ang, 0.2)

func get_forward() -> Vector3:
	return -global_transform.basis.z

func distance_to_other(other: Node3D) -> float:
	return global_position.distance_to(other.global_position)

func has_los_to(other: Node3D) -> bool:
	var from := global_position + Vector3(0, 1.2, 0)
	var to := other.global_position + Vector3(0, 1.2, 0)
	var params := PhysicsRayQueryParameters3D.create(from, to)
	params.collision_mask = LAYER_WORLD
	params.collide_with_areas = false
	params.collide_with_bodies = true
	var res := get_world_3d().direct_space_state.intersect_ray(params)
	return res.is_empty()
