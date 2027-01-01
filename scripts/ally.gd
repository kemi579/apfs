extends Entity
## Союзник: следует за рыцарем и сражается с врагами. Может погибнуть.

var npc_id: String = ""
var target: Entity = null
var attack_cd: float = 0.0
var formation_index: int = 0
var _retarget: float = 0.0

func setup(props: Dictionary = {}) -> void:
	display_name = str(props.get("name", "Союзник"))
	team = "friend"
	npc_id = str(props.get("npc_id", ""))
	max_hp = 80.0
	hp = 80.0
	move_speed = 6.9
	entity_radius = 0.5
	entity_height = 2.0
	formation_index = int(props.get("formation", 0))
	add_to_group("allies")

func _apply_visual(_opts: Dictionary) -> void:
	super._apply_visual({"body": Color(0.3, 0.62, 0.42), "accent": Color(0.9, 0.85, 0.7), "scale": 1.0})

func _tick_physics(delta: float) -> void:
	if dead:
		return
	attack_cd = max(0.0, attack_cd - delta)
	_retarget = max(0.0, _retarget - delta)
	if _retarget <= 0.0:
		_retarget = 0.4
		_acquire()
	if target != null and (not is_instance_valid(target) or target.dead):
		target = null

	if target != null:
		var dist := distance_to_other(target)
		if dist > 2.2:
			move_toward(target.global_position, move_speed, delta)
		else:
			velocity = Vector3.ZERO
			_face(target.global_position - global_position)
			if attack_cd <= 0.0:
				attack_cd = 0.9
				play_swing()
				Sfx.play("swing")
				target.take_damage(10.0, self)
		return

	_follow_player(delta)

func _acquire() -> void:
	var best: Entity = null
	var best_dist := 9.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is Entity) or e.dead:
			continue
		var d := distance_to_other(e)
		if d < best_dist:
			best_dist = d
			best = e
	target = best

func _follow_player(delta: float) -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() == 0:
		velocity = Vector3.ZERO
		return
	var p: Entity = players[0]
	if p.dead:
		velocity = Vector3.ZERO
		return
	var dist := distance_to_other(p)
	if dist > 45.0:
		global_position = p.global_position + Vector3(1.5, 0, 1.5)
		return
	var ang := TAU * float(formation_index + 1) / 6.0
	var offset := Vector3(cos(ang) * 2.6, 0.0, sin(ang) * 2.6)
	var goal := p.global_position + offset
	if global_position.distance_to(goal) > 2.2:
		move_toward(goal, move_speed, delta)
	else:
		velocity = Vector3.ZERO
		_face(p.global_position - global_position)

func _on_death() -> void:
	Fx.spark(global_position + Vector3(0, 1.2, 0), Color(0.4, 0.9, 0.5))
	Game.notify_ally_lost(self)
	Sfx.play("die")
