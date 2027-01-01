extends Node
## Глобальное состояние игры (автозагрузка `Game`).
## Держит золото, инвентарь, репутацию, отряд, задания и прогресс сюжета.

signal gold_changed(value: int)
signal potions_changed(value: int)
signal hp_changed(hp: int, max_hp: int)
signal stamina_changed(value: float)
signal reputation_changed(value: int)
signal sword_changed(level: int)
signal armor_changed(level: int)
signal treasure_changed(value: int)
signal message(text: String)
signal toast(text: String)
signal squad_changed()
signal quest_list_changed()
signal quest_updated(id: String)
signal game_lost()
signal game_won(ending_id: String)

const SAVE_PATH := "user://save.cfg"
const ARMOR_BONUS := 25
const SWORD_BONUS := 7
const ARMOR_COSTS := [90, 170, 260]
const SWORD_COSTS := [110, 220, 340]
const LEGENDARY_SWORD_DAMAGE := 26

var player: Node = null
var gold: int = 120
var potions: int = 2
var sword_level: int = 0
var armor_level: int = 0
var reputation: int = 0
var treasure: int = 0
var allies_lost: int = 0
var allies: Array = []
var recruited_ids: Array = []
var quests: Array = []
var flags: Dictionary = {}
var kills: Dictionary = {}
var play_time: float = 0.0
var started: bool = false
var ended: bool = false
var apply_on_ready: bool = false
var saved_hp: int = 100
var saved_position: Vector3 = Vector3(-380, 0, 6)

var _autosave_timer: float = 0.0
const AUTOSAVE_INTERVAL := 25.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_init_quests()

func _process(delta: float) -> void:
	play_time += delta
	if started and not ended:
		_autosave_timer += delta
		if _autosave_timer >= AUTOSAVE_INTERVAL:
			_autosave_timer = 0.0
			save_game(true)

# ---------------------------------------------------------------- ввод

func _setup_input() -> void:
	_bind_key("attack", KEY_Q)
	_bind_key("block", KEY_W)
	_bind_key("dash", KEY_E)
	_bind_key("interact", KEY_F)
	_bind_key("potion", KEY_1)
	_bind_key("inventory", KEY_TAB)
	_bind_key("quests", KEY_J)

func _bind_key(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey and ev.physical_keycode == key:
			return
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	InputMap.action_add_event(action, ev)

# ---------------------------------------------------------------- задания

func _init_quests() -> void:
	quests = [
		_make_quest("q_king", "Глас короля", "Поговорите с королём в замке.", 1, 0),
		_make_quest("q_trail", "Следы разбойников", "Расспросите жителей деревни о следах.", 1, 0),
		_make_quest("q_bandits", "Разбойники у дороги", "Разберитесь с разбойниками у лесной дороги.", 2, 0),
		_make_quest("q_recruit", "Надёжные спутники", "Позовите хотя бы одного жителя в отряд.", 1, 0),
		_make_quest("q_forest", "Лесная головоломка", "Разгадайте головоломку трёх кристаллов в лесу.", 1, 0),
		_make_quest("q_sword", "Легендарный клинок", "Найдите меч в древних руинах.", 1, 0),
		_make_quest("q_boss", "Чёрный рыцарь", "Победите чёрного рыцаря в крепости.", 1, 0),
		_make_quest("q_rescue", "Спасение принцессы", "Освободите принцессу.", 1, 0),
	]
	for q in quests:
		q["state"] = "active" if str(q["id"]) == "q_king" else "locked"

func _make_quest(id: String, title: String, desc: String, goal: int, progress: int) -> Dictionary:
	return {
		"id": id,
		"title": title,
		"desc": desc,
		"goal": goal,
		"progress": progress,
		"state": "active",
	}

func get_quest(id: String) -> Dictionary:
	for q in quests:
		if q["id"] == id:
			return q
	return {}

func start_quest(id: String) -> void:
	var q := get_quest(id)
	if q.is_empty():
		return
	if q["state"] == "locked":
		q["state"] = "active"
		emit_signal("quest_list_changed")

func complete_quest(id: String) -> void:
	var q := get_quest(id)
	if q.is_empty() or q["state"] == "done" or q["state"] == "locked":
		return
	q["state"] = "done"
	q["progress"] = q["goal"]
	emit_signal("quest_updated", id)
	emit_signal("quest_list_changed")
	emit_signal("toast", "Задание выполнено: " + str(q["title"]))
	save_game(true)

func advance_quest(id: String, amount: int = 1) -> void:
	var q := get_quest(id)
	if q.is_empty() or q["state"] != "active":
		return
	q["progress"] = min(int(q["goal"]), int(q["progress"]) + amount)
	emit_signal("quest_updated", id)
	if int(q["progress"]) >= int(q["goal"]):
		complete_quest(id)

func set_quest_state(id: String, state: String) -> void:
	var q := get_quest(id)
	if q.is_empty():
		return
	q["state"] = state
	emit_signal("quest_list_changed")

# ---------------------------------------------------------------- флаги

func set_flag(key: String, value: bool = true) -> void:
	flags[key] = value

func get_flag(key: String, default_value: bool = false) -> bool:
	return bool(flags.get(key, default_value))

# ---------------------------------------------------------------- ресурсы

func add_gold(amount: int) -> void:
	gold = max(0, gold + amount)
	emit_signal("gold_changed", gold)

func spend_gold(amount: int) -> bool:
	if gold < amount:
		emit_signal("toast", "Не хватает золота")
		return false
	gold -= amount
	emit_signal("gold_changed", gold)
	return true

func add_potions(amount: int) -> void:
	potions = max(0, potions + amount)
	emit_signal("potions_changed", potions)

func add_treasure(amount: int) -> void:
	treasure += amount
	emit_signal("treasure_changed", treasure)

func add_reputation(amount: int) -> void:
	reputation = clampi(reputation + amount, -100, 100)
	emit_signal("reputation_changed", reputation)

func player_max_hp() -> int:
	return 100 + armor_level * ARMOR_BONUS

func player_damage() -> int:
	if get_flag("has_legendary_sword"):
		return LEGENDARY_SWORD_DAMAGE
	return 12 + sword_level * SWORD_BONUS

func register_kill(kind: String) -> void:
	kills[kind] = int(kills.get(kind, 0)) + 1

# ---------------------------------------------------------------- отряд

func add_ally(ally: Node) -> void:
	allies.append(ally)
	recruited_ids.append(ally.get("npc_id"))
	emit_signal("squad_changed")

func remove_ally(ally: Node) -> void:
	allies.erase(ally)
	emit_signal("squad_changed")

func notify_ally_lost(ally: Node) -> void:
	allies_lost += 1
	add_reputation(-8)
	remove_ally(ally)

# ---------------------------------------------------------------- сохранение

func save_game(quiet: bool = false) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "gold", gold)
	cfg.set_value("player", "potions", potions)
	cfg.set_value("player", "sword_level", sword_level)
	cfg.set_value("player", "armor_level", armor_level)
	cfg.set_value("player", "reputation", reputation)
	cfg.set_value("player", "treasure", treasure)
	cfg.set_value("player", "allies_lost", allies_lost)
	cfg.set_value("player", "play_time", play_time)
	cfg.set_value("player", "position", [0.0, 0.0, 0.0] if player == null else [player.global_position.x, player.global_position.y, player.global_position.z])
	cfg.set_value("player", "hp", 100 if player == null else int(player.hp))

	cfg.set_value("flags", "dict", flags)
	cfg.set_value("kills", "dict", kills)
	cfg.set_value("recruited", "list", recruited_ids)

	var qs := {}
	for q in quests:
		qs[str(q["id"])] = {"state": q["state"], "progress": q["progress"]}
	cfg.set_value("quests", "dict", qs)

	cfg.save(SAVE_PATH)
	if not quiet:
		emit_signal("toast", "Игра сохранена")

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func load_game() -> bool:
	if not has_save():
		return false
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return false
	gold = int(cfg.get_value("player", "gold", 120))
	potions = int(cfg.get_value("player", "potions", 2))
	sword_level = int(cfg.get_value("player", "sword_level", 0))
	armor_level = int(cfg.get_value("player", "armor_level", 0))
	reputation = int(cfg.get_value("player", "reputation", 0))
	treasure = int(cfg.get_value("player", "treasure", 0))
	allies_lost = int(cfg.get_value("player", "allies_lost", 0))
	play_time = float(cfg.get_value("player", "play_time", 0.0))
	flags = cfg.get_value("flags", "dict", {})
	kills = cfg.get_value("kills", "dict", {})
	recruited_ids = cfg.get_value("recruited", "list", [])
	var qs = cfg.get_value("quests", "dict", {})
	for q in quests:
		if qs.has(str(q["id"])):
			var st = qs[str(q["id"])]
			q["state"] = str(st.get("state", "active"))
			q["progress"] = int(st.get("progress", 0))
	var pos = cfg.get_value("player", "position", [-380.0, 0.0, 6.0])
	saved_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
	saved_hp = int(cfg.get_value("player", "hp", 100))
	return true

func reset_run() -> void:
	gold = 120
	potions = 2
	sword_level = 0
	armor_level = 0
	reputation = 0
	treasure = 0
	allies_lost = 0
	allies.clear()
	recruited_ids.clear()
	flags.clear()
	kills.clear()
	play_time = 0.0
	ended = false
	saved_hp = 100
	saved_position = Vector3(-380, 0, 6)
	_init_quests()
	emit_signal("gold_changed", gold)
	emit_signal("potions_changed", potions)
	emit_signal("reputation_changed", reputation)
	emit_signal("treasure_changed", treasure)
	emit_signal("sword_changed", sword_level)
	emit_signal("armor_changed", armor_level)
	emit_signal("squad_changed")
	emit_signal("quest_list_changed")

func clear_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
