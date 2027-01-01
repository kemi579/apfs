class_name Player
extends Entity
## Рыцарь: управление правой кнопкой мыши, удар Q, блок W, рывок E, зелье 1.

const ATTACK_COOLDOWN := 0.45
const ATTACK_RANGE := 2.5
const DASH_SPEED := 20.0
const DASH_TIME := 0.22
const DASH_COOLDOWN := 2.0
const STAMINA_MAX := 100.0

var camera: Camera3D = null
var target_point: Vector3 = Vector3.ZERO
var has_target_point: bool = false
var attack_target: Entity = null
var blocking: bool = false
var stamina: float = STAMINA_MAX
var attack_cd: float = 0.0
var dash_cd: float = 0.0
var dash_timer: float = 0.0
var dash_dir: Vector3 = Vector3.FORWARD
var iframes: float = 0.0
var _marker: MeshInstance3D = null
var _marker_mat: StandardMaterial3D = null
var _marker_time: float = 0.0

func setup(props: Dictionary = {}) -> void:
	display_name = "Рыцарь"
	team = "player"
	max_hp = float(Game.player_max_hp())
	hp = max_hp
	move_speed = 7.4
	entity_radius = 0.55
	entity_height = 2.0

func _apply_visual(_opts: Dictionary) -> void:
	super._apply_visual({"body": Color(0.3, 0.45, 0.78), "accent": Color(0.88, 0.9, 0.95), "scale": 1.0})

func _ready() -> void:
	super._ready()
	max_hp = float(Game.player_max_hp())
	hp = min(hp, max_hp)
	if hp <= 0.0:
		hp = max_hp
	add_to_group("player")
	_setup_marker()
	Game.connect("armor_changed", _on_armor_changed)

func _setup_marker() -> void:
	_marker = MeshInstance3D.new()
	_marker.name = "ClickMarker"
	_marker.mesh = CylinderMesh.new()
	_marker.mesh.top_radius = 0.45
	_marker.mesh.bottom_radius = 0.45
	_marker.mesh.height = 0.04
	_marker_mat = StandardMaterial3D.new()
	_marker_mat.albedo_color = Color(1, 1, 1, 0.8)
	_marker_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_marker_mat.emission_enabled = true
	_marker_mat.emission = Color(1, 1, 1, 0.7)
	_marker.material_override = _marker_mat
	_marker.visible = false
	add_child(_marker)

func _on_armor_changed(_level: int) -> void:
	var ratio := 0.0 if max_hp <= 0.0 else hp / max_hp
	max_hp = float(Game.player_max_hp())
	hp = max_hp * clampf(ratio, 0.0, 1.0)

func _tick(delta: float) -> void:
	super._tick(delta)
	attack_cd = max(0.0, attack_cd - delta)
	dash_cd = max(0.0, dash_cd - delta)
	iframes = max(0.0, iframes - delta)
	if not blocking:
		stamina = min(STAMINA_MAX, stamina + delta * 22.0)
	if _marker != null and _marker.visible:
		_marker_time -= delta
		_marker_mat.albedo_color.a = clampf(_marker_time / 0.5, 0.0, 1.0) * 0.8
		if _marker_time <= 0.0:
			_marker.visible = false

func _tick_physics(delta: float) -> void:
	if dead:
		return
	blocking = Input.is_action_pressed("block") and stamina > 0.0 and dash_timer <= 0.0
	if blocking:
		stamina = max(0.0, stamina - delta * 8.0)
		if stamina <= 0.0:
			blocking = false

	if dash_timer > 0.0:
		dash_timer -= delta
		velocity = dash_dir * DASH_SPEED
		move_and_slide()
		return

	if attack_target != null and is_instance_valid(attack_target) and not attack_target.dead:
		var dist := distance_to_other(attack_target)
		if dist > ATTACK_RANGE * 0.85:
			move_toward(attack_target.global_position, move_speed * (0.55 if blocking else 1.0), delta)
		else:
			velocity = Vector3.ZERO
			_face(attack_target.global_position - global_position)
			try_attack()
		return

	if has_target_point:
		var dist := global_position.distance_to(target_point)
		if dist < 0.35:
			has_target_point = false
			velocity = Vector3.ZERO
		else:
			move_toward(target_point, move_speed * (0.55 if blocking else 1.0), delta)
		return

	velocity = Vector3.ZERO

func _unhandled_input(event: InputEvent) -> void:
	if dead:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_handle_right_click()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		try_attack()
	elif event.is_action_pressed("attack"):
		try_attack()
	elif event.is_action_pressed("dash"):
		try_dash()
	elif event.is_action_pressed("potion"):
		use_potion()

func _handle_right_click() -> void:
	if camera == null:
		return
	var mouse := get_viewport().get_mouse_position()
	var from := camera.project_ray_origin(mouse)
	var dir := camera.project_ray_normal(mouse)
	var params := PhysicsRayQueryParameters3D.create(from, from + dir * 220.0)
	params.collision_mask = Entity.LAYER_ENEMY
	params.collide_with_areas = false
	params.collide_with_bodies = true
	var res := get_world_3d().direct_space_state.intersect_ray(params)
	if not res.is_empty():
		var col = res["collider"]
		if col is Entity and col.team == "enemy" and not col.dead:
			attack_target = col
			has_target_point = false
			return
	attack_target = null
	if absf(dir.y) > 0.0001:
		var t := -from.y / dir.y
		if t > 0.0:
			var p := from + dir * t
			p.y = 0.0
			target_point = p
			has_target_point = true
			_show_marker(p)

func _show_marker(p: Vector3) -> void:
	if _marker == null:
		return
	_marker.global_position = Vector3(p.x, 0.04, p.z)
	_marker.visible = true
	_marker_time = 0.5

func try_attack() -> void:
	if dead or attack_cd > 0.0 or blocking:
		return
	attack_cd = ATTACK_COOLDOWN
	play_swing()
	Sfx.play("swing")
	var fwd := get_forward()
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.dead:
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		var dist := to.length()
		if dist <= ATTACK_RANGE and (dist < 0.9 or fwd.dot(to / max(dist, 0.001)) > 0.1):
			e.take_damage(float(Game.player_damage()), self)
			Sfx.play("hit")

func try_dash() -> void:
	if dead or dash_cd > 0.0 or blocking:
		return
	var dir := velocity
	if dir.length_squared() < 0.01:
		dir = get_forward()
	dir.y = 0.0
	dash_dir = dir.normalized()
	dash_timer = DASH_TIME
	dash_cd = DASH_COOLDOWN
	iframes = max(iframes, 0.35)
	Sfx.play("dash")

func use_potion() -> void:
	if dead:
		return
	if Game.potions <= 0:
		Game.emit_signal("toast", "Зелий нет")
		return
	if hp >= max_hp:
		Game.emit_signal("toast", "Здоровье полное")
		return
	Game.add_potions(-1)
	heal(50.0)
	Sfx.play("potion")
	Game.emit_signal("toast", "Зелье выпито: +50 здоровья")

func take_damage(amount: float, from: Node3D = null) -> void:
	if dead or iframes > 0.0:
		return
	if blocking and from != null:
		var to_attacker := (from.global_position - global_position).normalized()
		if get_forward().dot(to_attacker) > -0.1:
			amount *= 0.22
			stamina = max(0.0, stamina - 10.0)
			Sfx.play("block")
	iframes = 0.3
	super.take_damage(amount, from)

func _on_death() -> void:
	Game.emit_signal("game_lost")
