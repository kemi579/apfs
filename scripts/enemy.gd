extends Entity
## Вражеский боец: мечник, щитоносец, лучник или босс (чёрный рыцарь).

var kind: String = "swordsman"
var stats: Dictionary = {}
var target: Entity = null
var attack_cd: float = 0.0
var patrol_center: Vector3 = Vector3.ZERO
var patrol_target: Vector3 = Vector3.ZERO
var has_patrol_target: bool = false
var _retarget: float = 0.0
var _patrol_wait: float = 0.0
var _slam_timer: float = 6.0
var _slamming: float = 0.0

func setup(props: Dictionary = {}) -> void:
	kind = str(props.get("kind", "swordsman"))
	if GameData.ENEMY_STATS.has(kind):
		stats = GameData.ENEMY_STATS[kind].duplicate()
	else:
		stats = GameData.ENEMY_STATS["swordsman"].duplicate()
	display_name = str(stats.get("name", kind))
	team = "enemy"
	max_hp = float(stats.get("hp", 50.0))
	hp = max_hp
	move_speed = float(stats.get("speed", 5.0))
	entity_radius = 0.55 * float(stats.get("scale", 1.0))
	entity_height = 2.0 * float(stats.get("scale", 1.0))
	blocking_front = kind == "shield"
	patrol_center = props.get("pos", Vector3.ZERO)
	add_to_group("enemies")

func _apply_visual(_opts: Dictionary) -> void:
	var color: Color = stats.get("color", Color(0.7, 0.25, 0.2))
	super._apply_visual({"body": color, "accent": color.lightened(0.55), "scale": float(stats.get("scale", 1.0))})
	if not parts.has("root"):
		return
	if kind == "shield":
		var shield := _make_mesh(BoxMesh.new(), Color(0.55, 0.6, 0.72))
		shield.mesh.size = Vector3(0.78, 0.98, 0.09)
		shield.position = Vector3(-0.62, 1.05, 0.2)
		parts["root"].add_child(shield)
	elif kind == "archer":
		var bow := _make_mesh(BoxMesh.new(), Color(0.42, 0.26, 0.12))
		bow.mesh.size = Vector3(0.08, 1.25, 0.08)
		bow.position = Vector3(0.58, 1.1, 0.12)
		bow.rotation.z = 0.18
		parts["root"].add_child(bow)
	elif kind == "boss":
		for side in [-1.0, 1.0]:
			var horn := _make_mesh(CylinderMesh.new(), Color(0.85, 0.8, 0.7))
			horn.mesh.top_radius = 0.01
			horn.mesh.bottom_radius = 0.1
			horn.mesh.height = 0.4
			horn.position = Vector3(side * 0.22, 2.1, 0.0)
			horn.rotation.z = -side * 0.35
			parts["root"].add_child(horn)
		var crown := _make_mesh(BoxMesh.new(), Color(0.9, 0.75, 0.2))
		crown.mesh.size = Vector3(0.5, 0.12, 0.5)
		crown.position = Vector3(0.0, 2.0, 0.0)
		parts["root"].add_child(crown)

func _tick(delta: float) -> void:
	super._tick(delta)
	attack_cd = max(0.0, attack_cd - delta)
	_retarget = max(0.0, _retarget - delta)
	if _slamming > 0.0:
		_slamming = max(0.0, _slamming - delta)

func _tick_physics(delta: float) -> void:
	if dead:
		return
	if _retarget <= 0.0:
		_retarget = 0.3
		_acquire_target()
	if target != null and (not is_instance_valid(target) or target.dead):
		target = null
	if _slam_timer > 0.0:
		_slam_timer -= delta

	if target != null:
		var dist := distance_to_other(target)
		_face(target.global_position - global_position)
		if kind == "archer":
			_archer_behavior(dist, delta)
		else:
			_melee_behavior(dist, delta)
		if kind == "boss" and _slam_timer <= 0.0 and dist <= 5.0:
			_slam()
		return

	_patrol(delta)

func _acquire_target() -> void:
	var best: Entity = null
	var best_dist := 1e9
	for group in ["player", "allies"]:
		for e in get_tree().get_nodes_in_group(group):
			if not (e is Entity) or e.dead:
				continue
			var d := distance_to_other(e)
			if d < best_dist:
				best_dist = d
				best = e
	if best != null and best_dist <= float(stats.get("aggro", 16.0)):
		target = best
	else:
		target = null

func _melee_behavior(dist: float, delta: float) -> void:
	var range := float(stats.get("attack_range", 2.2))
	if dist > range:
		move_toward(target.global_position, move_speed, delta)
	elif attack_cd <= 0.0:
		attack_cd = float(stats.get("attack_cooldown", 1.2))
		play_swing()
		Sfx.play("swing")
		target.take_damage(float(stats.get("damage", 8.0)), self)

func _archer_behavior(dist: float, delta: float) -> void:
	var range := float(stats.get("attack_range", 14.0))
	if dist < 7.0:
		var away := (global_position - target.global_position).normalized()
		move_dir(away, move_speed, delta)
	elif dist > range:
		move_toward(target.global_position, move_speed, delta)
	elif attack_cd <= 0.0:
		attack_cd = float(stats.get("attack_cooldown", 2.2))
		play_swing()
		_shoot()

func _shoot() -> void:
	if target == null or not is_instance_valid(target):
		return
	var from := global_position + Vector3(0, 1.4, 0)
	var to := target.global_position + Vector3(0, 1.0, 0)
	Fx.tracer(from, to, Color(0.95, 0.85, 0.4))
	Sfx.play("bow")
	if has_los_to(target):
		target.take_damage(float(stats.get("damage", 9.0)), self)

func _slam() -> void:
	_slam_timer = 6.0
	_slamming = 0.45
	play_swing()
	Sfx.play("slam")
	Fx.ring(global_position, Color(0.9, 0.3, 0.2), 5.0)
	for group in ["player", "allies"]:
		for e in get_tree().get_nodes_in_group(group):
			if e is Entity and not e.dead and distance_to_other(e) <= 5.0:
				e.take_damage(float(stats.get("damage", 20.0)) * 1.2, self)

func _patrol(delta: float) -> void:
	if not has_patrol_target:
		_patrol_wait -= delta
		if _patrol_wait <= 0.0:
			_patrol_wait = 2.0 + randf() * 3.0
			var ang := randf() * TAU
			var r := 2.0 + randf() * 5.0
			patrol_target = patrol_center + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
			has_patrol_target = true
		velocity = Vector3.ZERO
		return
	var dist := global_position.distance_to(patrol_target)
	if dist < 0.4:
		has_patrol_target = false
		velocity = Vector3.ZERO
		return
	move_toward(patrol_target, move_speed * 0.4, delta)

func _on_death() -> void:
	var g := int(stats.get("gold", 0))
	Game.add_gold(g)
	Game.register_kill(kind)
	Fx.spark(global_position + Vector3(0, 1.2, 0), Color(0.9, 0.35, 0.2))
	if kind == "boss":
		Game.complete_quest("q_boss")
		Game.add_treasure(3)
		Game.add_reputation(10)
		Game.set_flag("boss_dead", true)
		var mains := get_tree().get_nodes_in_group("main")
		if mains.size() > 0:
			mains[0].on_boss_defeated()
	else:
		Game.advance_quest("q_bandits", 1)
	Sfx.play("die")
