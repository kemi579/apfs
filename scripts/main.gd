extends Node3D
## Главная сцена: мир, камера, интерфейс, сюжетные события.

const PlayerScript := preload("res://scripts/player.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const NPCScript := preload("res://scripts/npc.gd")
const VillagerScript := preload("res://scripts/villager.gd")
const MerchantScript := preload("res://scripts/merchant.gd")
const AllyScript := preload("res://scripts/ally.gd")
const InteractableScript := preload("res://scripts/interactable.gd")

var player: Player
var ui: Ui
var camera_rig: CameraRig
var current_zone: String = ""
var _puzzle_progress: int = 0
var _zone_timer: float = 0.0
var _marker_timer: float = 0.0
var _prompt_target: Node = null

func _ready() -> void:
	Fx.world = self
	add_to_group("main")
	var wb := WorldBuilder.new()
	add_child(wb)
	wb.build(self)

	player = PlayerScript.new()
	player.setup({})
	player.position = Vector3(-380, 0, 6)
	add_child(player)
	Game.player = player

	camera_rig = CameraRig.new()
	add_child(camera_rig)
	camera_rig.target = player
	player.camera = camera_rig.get_camera()

	spawn_entities()

	ui = Ui.new()
	add_child(ui)
	_connect_ui()

	if OS.has_environment("KNIGHT_AUTOTEST") or OS.get_cmdline_user_args().has("++autotest"):
		print("AUTOTEST: ready")
		_start_watchdog()
		Game.reset_run()
		Game.started = true
		Game.ended = false
		ui.hide_start()
		get_tree().paused = false
		_apply_player_state()
		update_quest_panel()
		_autotest()
	elif Game.apply_on_ready:
		Game.apply_on_ready = false
		if Game.has_save():
			Game.load_game()
		else:
			Game.reset_run()
		Game.started = true
		Game.ended = false
		ui.hide_start()
		get_tree().paused = false
		_apply_player_state()
		update_quest_panel()
	elif not Game.started:
		ui.show_start()
		get_tree().paused = true
	else:
		ui.hide_start()
		_apply_player_state()
		update_quest_panel()

func _connect_ui() -> void:
	ui.connect("start_requested", _on_ui_start)
	ui.connect("restart_requested", _on_ui_restart)
	ui.connect("shop_buy", _on_shop_buy)
	ui.connect("exit_requested", _on_ui_exit)

func _apply_player_state() -> void:
	if player == null:
		return
	player.max_hp = float(Game.player_max_hp())
	player.hp = clampf(float(Game.saved_hp), 1.0, player.max_hp)
	player.stamina = Player.STAMINA_MAX
	player.global_position = Game.saved_position
	ui.set_zone(current_zone)

# ---------------------------------------------------------------- спавн

func spawn_entities() -> void:
	for s in GameData.SPAWNS:
		var zone := str(s["zone"])
		if not GameData.ENABLED_ZONES.has(zone):
			continue
		var pos: Vector3 = s["pos"]
		match str(s["type"]):
			"king", "guard", "princess":
				_spawn_npc(NPCScript, s, pos, str(s["type"]))
			"villager":
				_spawn_npc(VillagerScript, s, pos, "villager")
			"merchant":
				_spawn_npc(MerchantScript, s, pos, "merchant")
			"enemy", "boss":
				_spawn_enemy(s, pos)
			"chest", "pedestal", "sword", "note":
				_spawn_interactable(s, pos)

func _spawn_npc(script: GDScript, props: Dictionary, pos: Vector3, role: String):
	var npc := script.new()
	var p := props.duplicate()
	p["role"] = role
	npc.setup(p)
	npc.position = pos
	add_child(npc)
	return npc

func _spawn_enemy(props: Dictionary, pos: Vector3) -> void:
	var e := EnemyScript.new()
	var kind := "boss" if str(props["type"]) == "boss" else str(props.get("kind", "swordsman"))
	e.setup({"kind": kind, "pos": pos})
	e.position = pos
	add_child(e)

func _spawn_interactable(props: Dictionary, pos: Vector3) -> void:
	var it := InteractableScript.new()
	var p := props.duplicate()
	p["kind"] = str(props["type"])
	if str(props["type"]) == "sword":
		p["label"] = "Взять легендарный меч"
	elif str(props["type"]) == "chest":
		p["label"] = "Осмотреть ящик"
	elif str(props["type"]) == "note":
		p["label"] = "Прочитать записку"
	elif str(props["type"]) == "pedestal":
		p["one_shot"] = false
	it.setup(p)
	it.position = pos
	add_child(it)

# ---------------------------------------------------------------- цикл

func _process(delta: float) -> void:
	if ui == null or player == null:
		return
	_zone_timer -= delta
	if _zone_timer <= 0.0:
		_zone_timer = 0.5
		_update_zone()
	_marker_timer -= delta
	if _marker_timer <= 0.0:
		_marker_timer = 0.6
		_update_quest_marker()
		_story_check()
	_update_prompt()

func _done(id: String) -> bool:
	return Game.get_quest(id)["state"] == "done"

func _locked(id: String) -> bool:
	return Game.get_quest(id)["state"] == "locked"

func _story_check() -> void:
	if _done("q_bandits"):
		if _locked("q_recruit"):
			Game.start_quest("q_recruit")
		if _locked("q_forest"):
			Game.start_quest("q_forest")
			ui.show_toast("След ведёт в лес: ищите кристаллы")

func _update_zone() -> void:
	var zone_name := "Дорога"
	for z in GameData.ZONES:
		if player.global_position.distance_to(z["center"]) <= float(z["radius"]):
			zone_name = str(z["name"])
			break
	if zone_name != current_zone:
		current_zone = zone_name
		ui.set_zone(zone_name)
		if Game.started:
			ui.show_banner(zone_name)
			Game.save_game(true)

func _update_quest_marker() -> void:
	var target := Vector3(INF, 0, INF)
	for q in Game.quests:
		if q["state"] != "active":
			continue
		match str(q["id"]):
			"q_king": target = Vector3(-430, 0, 12)
			"q_trail": target = Vector3(-150, 0, 24)
			"q_bandits": target = Vector3(-24, 0, 0)
			"q_recruit": target = Vector3(-165, 0, 0)
			"q_forest": target = Vector3(120, 0, -60)
			"q_sword": target = Vector3(430, 0, 6)
			"q_boss": target = Vector3(662, 0, 2)
			"q_rescue": target = Vector3(686, 0, -20)
		break
	ui.set_quest_marker(target)

func _update_prompt() -> void:
	if get_tree().paused or player.dead:
		ui.set_prompt("")
		_prompt_target = null
		return
	var best: Node = null
	var best_d := 3.4
	for obj in get_tree().get_nodes_in_group("interactables"):
		if not is_instance_valid(obj):
			continue
		var d: float = player.global_position.distance_to(obj.global_position)
		if d < best_d:
			best_d = d
			best = obj
	_prompt_target = best
	if best != null and best.has_method("get_interact_label"):
		ui.set_prompt("F — " + str(best.get_interact_label()))
	else:
		ui.set_prompt("")

func _try_interact() -> void:
	if _prompt_target != null and is_instance_valid(_prompt_target):
		if _prompt_target.has_method("interact"):
			_prompt_target.interact()

# ---------------------------------------------------------------- ввод

func _unhandled_input(event: InputEvent) -> void:
	if ui == null:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_rig.zoom(-2.4)
			get_viewport().set_input_as_handled()
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_rig.zoom(2.4)
			get_viewport().set_input_as_handled()
			return
	if get_tree().paused:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			if ui.any_panel_open():
				ui.close_all_panels()
		return
	if event.is_action_pressed("interact"):
		if ui.is_dialogue_open():
			ui.close_dialogue()
		elif ui.is_shop_open():
			pass
		else:
			_try_interact()
	elif event.is_action_pressed("inventory"):
		if not ui.is_dialogue_open() and not ui.is_shop_open():
			ui.toggle_inventory()
	elif event.is_action_pressed("quests"):
		if not ui.is_dialogue_open() and not ui.is_shop_open():
			ui.toggle_questlog()
	elif event.is_action_pressed("ui_cancel"):
		if ui.any_panel_open():
			ui.close_all_panels()

# ---------------------------------------------------------------- события

func on_interactable(inter) -> void:
	match str(inter.kind):
		"chest":
			if not inter.get_meta("opened", false):
				inter.set_meta("opened", true)
				Game.add_gold(25)
				Game.add_treasure(1)
				Sfx.play("coin")
				ui.show_toast("Найдено: 25 золота и часть сокровищ замка")
				inter.queue_free()
		"pedestal":
			_pedestal(inter)
		"sword":
			_take_sword(inter)
		"note":
			ui.show_dialogue({"name": "Записка", "text": GameData.PUZZLE_HINT, "options": [], "npc": null})

func _pedestal(inter) -> void:
	var crystal := str(inter.data.get("crystal", "red"))
	var order: Array = GameData.PUZZLE_ORDER
	if _puzzle_progress >= order.size():
		return
	if crystal == str(order[_puzzle_progress]):
		_puzzle_progress += 1
		Sfx.play("quest")
		Fx.ring(inter.global_position, Color(0.8, 0.45, 1.0), 3.0)
		ui.show_toast("Кристалл %s зажёгся (%d/3)" % [str(GameData.CRYSTAL_NAMES.get(crystal, crystal)), _puzzle_progress])
		if _puzzle_progress >= order.size():
			Game.complete_quest("q_forest")
			Game.add_reputation(3)
			Game.start_quest("q_sword")
			open_gate("gate_forest")
			ui.show_banner("Калитка в руины открыта")
	else:
		_puzzle_progress = 0
		Sfx.play("die")
		ui.show_toast("Кристаллы гаснут. Порядок неверен — начните сначала.")

func _take_sword(inter) -> void:
	if Game.get_flag("has_legendary_sword"):
		return
	Game.set_flag("has_legendary_sword", true)
	Game.sword_level = 3
	Game.emit_signal("sword_changed", 3)
	Game.complete_quest("q_sword")
	Game.add_reputation(4)
	Game.start_quest("q_boss")
	Sfx.play("quest")
	Fx.spark(inter.global_position + Vector3(0, 1.5, 0), Color(0.7, 0.5, 1.0))
	ui.show_banner("Легендарный клинок ваш!")
	ui.show_toast("Калитка к крепости открыта")
	open_gate("gate_fortress")
	Game.save_game(true)

func open_gate(gate_id: String) -> void:
	for g in get_tree().get_nodes_in_group("gates"):
		if g.get_meta("gate_id", "") == gate_id:
			var cs := g.get_node_or_null("CollisionShape3D")
			if cs != null:
				cs.disabled = true
			Sfx.play("gate")
			var tw := create_tween()
			tw.tween_property(g, "position:y", g.position.y - 8.0, 1.4)
			tw.tween_callback(g.queue_free)

func on_villager_recruited(npc) -> void:
	var ally := AllyScript.new()
	ally.setup({"name": npc.npc_name, "npc_id": npc.npc_id, "formation": Game.allies.size()})
	ally.global_position = npc.global_position
	add_child(ally)
	Game.add_ally(ally)
	Sfx.play("quest")
	ui.show_toast("%s присоединился к отряду!" % npc.npc_name)
	npc.queue_free()
	Game.save_game(true)

func on_boss_defeated() -> void:
	ui.show_banner("Чёрный рыцарь повержен")
	ui.show_toast("Клетка принцессы открыта")
	for c in get_tree().get_nodes_in_group("cage"):
		var cs := c.get_node_or_null("CollisionShape3D")
		if cs != null:
			cs.disabled = true
		var tw := create_tween()
		tw.tween_property(c, "position:y", c.position.y - 4.5, 1.0)
		tw.tween_callback(c.queue_free)
	Game.start_quest("q_rescue")
	Game.save_game(true)

func on_princess_rescued() -> void:
	if Game.ended:
		return
	Game.complete_quest("q_rescue")
	Game.set_flag("rescued", true)
	var ending := "good"
	if Game.reputation >= 30 and Game.allies_lost == 0:
		ending = "gold"
	elif Game.reputation < 0:
		ending = "bitter"
	Game.ended = true
	Game.started = true
	Game.save_game(true)
	Sfx.play("quest")
	Game.emit_signal("game_won", ending)

# ---------------------------------------------------------------- магазин

func _on_shop_buy(item_id: String) -> void:
	match item_id:
		"potion":
			if Game.spend_gold(30):
				Game.add_potions(1)
				Sfx.play("coin")
				ui.show_toast("Куплено зелье")
		"armor":
			if Game.armor_level >= 3:
				ui.show_toast("Броня уже на максимуме")
			else:
				var cost := GameData.armor_cost(Game.armor_level + 1)
				if Game.spend_gold(cost):
					Game.armor_level += 1
					Game.emit_signal("armor_changed", Game.armor_level)
					if player != null:
						player.max_hp = float(Game.player_max_hp())
						player.heal(float(Game.ARMOR_BONUS))
					Sfx.play("coin")
					ui.show_toast("Броня улучшена до %d ур." % Game.armor_level)
		"sword":
			if Game.get_flag("has_legendary_sword"):
				ui.show_toast("У вас легендарный клинок")
			elif Game.sword_level >= 3:
				ui.show_toast("Меч уже на максимуме")
			else:
				var cost := GameData.sword_cost(Game.sword_level + 1)
				if Game.spend_gold(cost):
					Game.sword_level += 1
					Game.emit_signal("sword_changed", Game.sword_level)
					Sfx.play("coin")
					ui.show_toast("Меч улучшен до %d ур." % Game.sword_level)

# ---------------------------------------------------------------- UI-сигналы

func _on_ui_start(continue_game: bool) -> void:
	if continue_game:
		if not Game.load_game():
			Game.reset_run()
	else:
		Game.reset_run()
	Game.started = true
	Game.ended = false
	ui.hide_start()
	get_tree().paused = false
	_apply_player_state()
	update_quest_panel()
	ui.show_banner("След ведёт на восток")
	Game.save_game(true)

func _on_ui_restart() -> void:
	Game.apply_on_ready = true
	Game.ended = false
	get_tree().reload_current_scene()

func _on_ui_exit() -> void:
	get_tree().quit()

func update_quest_panel() -> void:
	ui._refresh_quests()
	ui._refresh_squad()

# ---------------------------------------------------------------- автотест

func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func _start_watchdog() -> void:
	var wd := Timer.new()
	wd.name = "AutotestWatchdog"
	wd.wait_time = 115.0
	wd.one_shot = true
	wd.process_mode = Node.PROCESS_MODE_ALWAYS
	wd.timeout.connect(_on_watchdog)
	add_child(wd)
	wd.start()

func _on_watchdog() -> void:
	print("AUTOTEST_WATCHDOG_TIMEOUT")
	get_tree().quit(3)

func _find_npc(role: String):
	for n in get_tree().get_nodes_in_group("npcs"):
		if str(n.get("role")) == role:
			return n
	return null

func _nearest_enemy(pos: Vector3):
	var best = null
	var bd := 1e9
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.dead:
			continue
		var d := pos.distance_to(e.global_position)
		if d < bd:
			bd = d
			best = e
	return best

func _autotest() -> void:
	await _wait(0.4)
	if player == null or ui == null:
		print("AUTOTEST_DONE")
		get_tree().quit()
		return
	# 1) король: диалог и присяга
	player.global_position = Vector3(-430, 0, 16)
	await _wait(0.4)
	print("AUTOTEST: king")
	var king = _find_npc("king")
	if king != null:
		king.interact()
	await _wait(0.5)
	if king != null:
		king.handle_option("swear")
	ui.close_dialogue()
	await _wait(0.4)
	# 2) житель деревни: плата за уговор
	player.global_position = Vector3(-150, 0, 22)
	await _wait(0.4)
	print("AUTOTEST: villager")
	var v = _find_npc("villager")
	if v != null:
		v.interact()
	await _wait(0.5)
	if v != null:
		v.handle_option("pay")
	ui.close_dialogue()
	await _wait(0.5)
	# 3) бой в лагере разбойников
	print("AUTOTEST: combat")
	player.global_position = Vector3(-30, 0, 0)
	await _wait(0.5)
	var e = _nearest_enemy(player.global_position)
	if e != null:
		player.attack_target = e
	await _wait(7.0)
	if is_instance_valid(player):
		player.attack_target = null
	# 4) головоломка с кристаллами
	print("AUTOTEST: puzzle")
	player.global_position = Vector3(40, 0, -58)
	await _wait(0.4)
	for c in ["red", "green", "blue"]:
		for p in get_tree().get_nodes_in_group("interactables"):
			if str(p.get("kind")) == "pedestal" and str(p.data.get("crystal", "")) == c:
				p.interact()
		await _wait(0.4)
	await _wait(0.8)
	# 5) легендарный меч
	print("AUTOTEST: sword")
	for p in get_tree().get_nodes_in_group("interactables"):
		if str(p.get("kind")) == "sword":
			p.interact()
	await _wait(0.8)
	# 6) босс: добиваем напрямую
	print("AUTOTEST: boss")
	player.global_position = Vector3(650, 0, 2)
	await _wait(0.5)
	var boss = _nearest_enemy(player.global_position)
	if boss != null:
		player.attack_target = boss
		await _wait(2.0)
		if is_instance_valid(boss) and not boss.dead:
			boss.take_damage(99999.0, player)
	await _wait(1.5)
	if is_instance_valid(player):
		player.attack_target = null
	# 7) спасение принцессы
	print("AUTOTEST: rescue")
	player.global_position = Vector3(686, 0, -17)
	await _wait(0.6)
	var princess = _find_npc("princess")
	if princess != null:
		princess.interact()
	await _wait(1.5)
	print("AUTOTEST: ended=", Game.ended)
	print("AUTOTEST_DONE")
	get_tree().quit()
