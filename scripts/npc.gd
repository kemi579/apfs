class_name NPC
extends Entity
## Житель NPC: король, стражник, принцесса и прочие мирные персонажи.

var role: String = "npc"
var npc_name: String = "Житель"
var wander_center: Vector3 = Vector3.ZERO
var _wander_target: Vector3 = Vector3.ZERO
var _has_wander: bool = false
var _wait: float = 0.0
var _lines: Array = []

func setup(props: Dictionary = {}) -> void:
	role = str(props.get("role", "npc"))
	npc_name = str(props.get("name", "Житель"))
	display_name = npc_name
	_lines = props.get("lines", [])
	team = "npc"
	max_hp = 60.0
	hp = 60.0
	move_speed = 3.0
	entity_radius = 0.5
	entity_height = 2.0
	wander_center = props.get("pos", Vector3.ZERO)
	add_to_group("npcs")

func _apply_visual(_opts: Dictionary) -> void:
	var body := Color(0.55, 0.5, 0.42)
	var accent := Color(0.92, 0.86, 0.72)
	match role:
		"king":
			body = Color(0.5, 0.2, 0.6)
			accent = Color(0.95, 0.85, 0.6)
		"guard":
			body = Color(0.45, 0.48, 0.55)
			accent = Color(0.8, 0.82, 0.88)
		"princess":
			body = Color(0.95, 0.55, 0.8)
			accent = Color(0.98, 0.9, 0.75)
	super._apply_visual({"body": body, "accent": accent, "scale": 1.0})

func _tick_physics(delta: float) -> void:
	if dead:
		return
	if role == "princess":
		velocity = Vector3.ZERO
		return
	if not _has_wander:
		_wait -= delta
		if _wait <= 0.0:
			_wait = 2.5 + randf() * 3.5
			var ang := randf() * TAU
			var r := 1.5 + randf() * 4.0
			_wander_target = wander_center + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
			_has_wander = true
		velocity = Vector3.ZERO
		return
	if global_position.distance_to(_wander_target) < 0.4:
		_has_wander = false
		velocity = Vector3.ZERO
		return
	move_toward(_wander_target, move_speed, delta)

func get_interact_label() -> String:
	match role:
		"king": return "Говорить с королём"
		"guard": return "Поговорить: " + npc_name
		"princess": return "Освободить принцессу"
		_: return "Поговорить: " + npc_name

func interact() -> void:
	match role:
		"king":
			_talk_king()
		"guard":
			_talk_guard()
		"princess":
			_talk_princess()
		_:
			_talk_generic()

func _ui():
	var uis := get_tree().get_nodes_in_group("ui")
	return uis[0] if uis.size() > 0 else null

func _talk_king() -> void:
	var ui = _ui()
	if ui == null:
		return
	var q := Game.get_quest("q_king")
	if not Game.get_flag("met_king"):
		Game.set_flag("met_king", true)
		ui.show_dialogue({
			"name": npc_name,
			"text": "Рыцарь! Разбойники ночью ограбили замок и увезли мою дочь, принцессу Алину. Сокровища замка — в их руках. Я дам вам 50 золотых на дорогу. Идите по их следу — он ведёт через деревню на восток.",
			"options": [{"id": "swear", "label": "Клянусь спасти принцессу"}],
			"npc": self,
		})
	elif Game.get_quest("q_rescue")["state"] == "done":
		ui.show_dialogue({"name": npc_name, "text": "Вы сделали это! Алина дома, а сокровища возвращены. Королевство в долгу перед вами.", "options": [], "npc": self})
	else:
		var hint := "След ведёт через деревню, затем в лес. Жители деревни видели разбойников."
		if Game.get_flag("boss_dead"):
			hint = "Чёрный рыцарь повержен! Скорее к принцессе!"
		ui.show_dialogue({"name": npc_name, "text": hint, "options": [], "npc": self})

func handle_option(option_id: String) -> void:
	match option_id:
		"swear":
			if not Game.get_flag("king_reward"):
				Game.set_flag("king_reward", true)
				Game.add_gold(50)
				Game.complete_quest("q_king")
				Game.start_quest("q_trail")
				Sfx.play("quest")
			var ui = _ui()
			if ui != null:
				ui.close_dialogue()

func _talk_guard() -> void:
	var ui = _ui()
	if ui == null:
		return
	var text := "Стойте, чужак?.. Ладно, для рыцаря проход открыт. След разбойников ведёт на восток, через деревню."
	if Game.get_quest("q_king")["state"] == "done":
		text = "Деревня уже видела разбойников. Мельник Гром знает больше других."
	ui.show_dialogue({"name": npc_name, "text": text, "options": [], "npc": self})

func _talk_princess() -> void:
	var ui = _ui()
	if ui == null:
		return
	if Game.get_flag("boss_dead"):
		var mains := get_tree().get_nodes_in_group("main")
		if mains.size() > 0:
			mains[0].on_princess_rescued()
	else:
		ui.show_dialogue({"name": npc_name, "text": "Спасибо, что пришёл! Клетка заперта — ключ у чёрного рыцаря. Пожалуйста, победи его!", "options": [], "npc": self})

func _talk_generic() -> void:
	var ui = _ui()
	if ui == null:
		return
	ui.show_dialogue({"name": npc_name, "text": "Мир вам, рыцарь.", "options": [], "npc": self})
