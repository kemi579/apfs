class_name Ui
extends CanvasLayer
## Весь интерфейс: HUD, мини-карта, диалоги, магазин, инвентарь, задания, экраны.

signal start_requested(continue_game: bool)
signal restart_requested()
signal shop_buy(item_id: String)
signal exit_requested()

var _root: Control
var _hp_bar: ProgressBar
var _stamina_bar: ProgressBar
var _gold_label: Label
var _potion_label: Label
var _treasure_label: Label
var _rep_label: Label
var _equip_label: Label
var _zone_label: Label
var _quest_box: VBoxContainer
var _squad_box: VBoxContainer
var _prompt_label: Label
var _toast_label: Label
var _banner_label: Label
var _map: Minimap
var _dialogue: PanelContainer
var _dialogue_name: Label
var _dialogue_text: Label
var _dialogue_options: VBoxContainer
var _shop: PanelContainer
var _shop_title: Label
var _shop_gold: Label
var _shop_box: VBoxContainer
var _inventory: PanelContainer
var _inventory_box: VBoxContainer
var _questlog: PanelContainer
var _questlog_box: VBoxContainer
var _start_screen: Control
var _death_screen: Control
var _victory_screen: Control
var _victory_text: Label
var _help_text: Label
var _prompt_text: String = ""
var _toast_time: float = 0.0
var _banner_time: float = 0.0
var _map_time: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("ui")
	_build()

func _process(delta: float) -> void:
	if Game.player != null and is_instance_valid(Game.player):
		_hp_bar.max_value = Game.player.max_hp
		_hp_bar.value = maxf(0.0, Game.player.hp)
		_stamina_bar.max_value = Player.STAMINA_MAX
		_stamina_bar.value = Game.player.stamina
	_gold_label.text = "Золото: %d" % Game.gold
	_potion_label.text = "Зелья: %d (клавиша 1)" % Game.potions
	_treasure_label.text = "Сокровища: %d" % Game.treasure
	_rep_label.text = "Репутация: %d" % Game.reputation
	_equip_label.text = "Меч: %d ур.   Броня: %d ур." % [Game.sword_level, Game.armor_level]
	if _prompt_text != "":
		_prompt_label.visible = true
		_prompt_label.text = _prompt_text
	else:
		_prompt_label.visible = false
	if _toast_time > 0.0:
		_toast_time -= delta
		_toast_label.modulate.a = clampf(_toast_time / 2.0, 0.0, 1.0)
	if _banner_time > 0.0:
		_banner_time -= delta
		_banner_label.modulate.a = clampf(_banner_time / 2.5, 0.0, 1.0)
	_map_time -= delta
	if _map_time <= 0.0:
		_map_time = 0.2
		if _map != null:
			_map.queue_redraw()

# ---------------------------------------------------------------- стиль

func _panel(bg: Color = Color(0.07, 0.09, 0.13, 0.93)) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(0.55, 0.58, 0.5, 0.7)
	sb.border_width_bottom = 2
	sb.border_width_top = 2
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", sb)
	return p

func _label(text: String, size: int = 18, color: Color = Color(0.93, 0.94, 0.9)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func _button(text: String, size: int = 18) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(0, 36)
	return b

func _bar() -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(190, 16)
	b.show_percentage = false
	return b

# ---------------------------------------------------------------- построение

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_hud()
	_build_dialogue()
	_build_shop()
	_build_inventory()
	_build_questlog()
	_build_start()
	_build_death()
	_build_victory()
	_connect_game()

func _build_hud() -> void:
	var hud := Control.new()
	hud.name = "HUD"
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(hud)

	var tl := VBoxContainer.new()
	tl.position = Vector2(16, 12)
	tl.custom_minimum_size = Vector2(300, 10)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(tl)

	var hp_row := HBoxContainer.new()
	tl.add_child(hp_row)
	hp_row.add_child(_label("Здоровье", 16, Color(1, 0.6, 0.6)))
	_hp_bar = _bar()
	tl.add_child(_hp_bar)
	_stamina_bar = _bar()
	_stamina_bar.custom_minimum_size = Vector2(190, 10)
	tl.add_child(_stamina_bar)

	_gold_label = _label("", 17, Color(1, 0.88, 0.4))
	_potion_label = _label("", 16)
	_treasure_label = _label("", 16, Color(0.8, 0.9, 1))
	_rep_label = _label("", 16, Color(0.7, 0.95, 0.8))
	_equip_label = _label("", 16, Color(0.85, 0.85, 0.95))
	tl.add_child(_gold_label)
	tl.add_child(_potion_label)
	tl.add_child(_treasure_label)
	tl.add_child(_rep_label)
	tl.add_child(_equip_label)

	var map_panel := _panel(Color(0.05, 0.08, 0.05, 0.8))
	map_panel.anchor_left = 1.0
	map_panel.anchor_right = 1.0
	map_panel.offset_left = -230
	map_panel.offset_right = -16
	map_panel.offset_top = 12
	map_panel.offset_bottom = 260
	map_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(map_panel)
	var mv := VBoxContainer.new()
	mv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_panel.add_child(mv)
	_map = Minimap.new()
	_map.custom_minimum_size = Vector2(200, 200)
	_map.size = Vector2(200, 200)
	mv.add_child(_map)
	_zone_label = _label("Замок", 16, Color(1, 0.95, 0.7))
	_zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(_zone_label)

	_quest_box = VBoxContainer.new()
	_quest_box.position = Vector2(16, 0)
	_quest_box.anchor_top = 1.0
	_quest_box.anchor_bottom = 1.0
	_quest_box.offset_top = -260
	_quest_box.offset_bottom = -16
	_quest_box.custom_minimum_size = Vector2(330, 10)
	_quest_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_quest_box)

	_squad_box = VBoxContainer.new()
	_squad_box.anchor_left = 1.0
	_squad_box.anchor_right = 1.0
	_squad_box.offset_left = -210
	_squad_box.offset_right = -16
	_squad_box.offset_top = 280
	_squad_box.custom_minimum_size = Vector2(194, 10)
	_squad_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_squad_box)

	_prompt_label = _label("", 19, Color(1, 1, 0.8))
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.position = Vector2(-220, -120)
	_prompt_label.size = Vector2(440, 30)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_label.visible = false
	hud.add_child(_prompt_label)

	_toast_label = _label("", 18, Color(1, 0.95, 0.7))
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_label.position = Vector2(-300, 90)
	_toast_label.size = Vector2(600, 30)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.modulate.a = 0.0
	hud.add_child(_toast_label)

	_banner_label = _label("", 34, Color(1, 0.9, 0.55))
	_banner_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_label.position = Vector2(-400, 130)
	_banner_label.size = Vector2(800, 50)
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.modulate.a = 0.0
	hud.add_child(_banner_label)

func _build_dialogue() -> void:
	_dialogue = _panel(Color(0.05, 0.07, 0.11, 0.97))
	_dialogue.anchor_left = 0.0
	_dialogue.anchor_right = 1.0
	_dialogue.anchor_top = 1.0
	_dialogue.anchor_bottom = 1.0
	_dialogue.offset_left = 130
	_dialogue.offset_right = -130
	_dialogue.offset_top = -210
	_dialogue.offset_bottom = -24
	_dialogue.visible = false
	_root.add_child(_dialogue)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_dialogue.add_child(vb)
	_dialogue_name = _label("", 20, Color(1, 0.85, 0.45))
	vb.add_child(_dialogue_name)
	_dialogue_text = _label("", 18)
	_dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_text.custom_minimum_size = Vector2(900, 60)
	vb.add_child(_dialogue_text)
	_dialogue_options = VBoxContainer.new()
	_dialogue_options.add_theme_constant_override("separation", 4)
	vb.add_child(_dialogue_options)

func _build_shop() -> void:
	_shop = _panel()
	_shop.anchor_left = 0.5
	_shop.anchor_right = 0.5
	_shop.anchor_top = 0.5
	_shop.anchor_bottom = 0.5
	_shop.offset_left = -300
	_shop.offset_right = 300
	_shop.offset_top = -230
	_shop.offset_bottom = 230
	_shop.visible = false
	_root.add_child(_shop)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_shop.add_child(vb)
	_shop_title = _label("Лавка торговки Белы", 24, Color(1, 0.85, 0.45))
	vb.add_child(_shop_title)
	_shop_gold = _label("", 18, Color(1, 0.88, 0.4))
	vb.add_child(_shop_gold)
	_shop_box = VBoxContainer.new()
	_shop_box.add_theme_constant_override("separation", 6)
	vb.add_child(_shop_box)
	var close := _button("Закрыть (Esc)")
	close.pressed.connect(_on_shop_close)
	vb.add_child(close)

func _build_inventory() -> void:
	_inventory = _panel()
	_inventory.anchor_left = 1.0
	_inventory.anchor_right = 1.0
	_inventory.anchor_top = 0.5
	_inventory.anchor_bottom = 0.5
	_inventory.offset_left = -380
	_inventory.offset_right = -16
	_inventory.offset_top = -190
	_inventory.offset_bottom = 190
	_inventory.visible = false
	_root.add_child(_inventory)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_inventory.add_child(vb)
	vb.add_child(_label("Инвентарь", 24, Color(1, 0.85, 0.45)))
	_inventory_box = VBoxContainer.new()
	_inventory_box.add_theme_constant_override("separation", 4)
	vb.add_child(_inventory_box)
	var close := _button("Закрыть (Tab)")
	close.pressed.connect(_on_inventory_close)
	vb.add_child(close)

func _build_questlog() -> void:
	_questlog = _panel()
	_questlog.anchor_left = 0.5
	_questlog.anchor_right = 0.5
	_questlog.anchor_top = 0.5
	_questlog.anchor_bottom = 0.5
	_questlog.offset_left = -320
	_questlog.offset_right = 320
	_questlog.offset_top = -220
	_questlog.offset_bottom = 220
	_questlog.visible = false
	_root.add_child(_questlog)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_questlog.add_child(vb)
	vb.add_child(_label("Задания", 24, Color(1, 0.85, 0.45)))
	_questlog_box = VBoxContainer.new()
	_questlog_box.add_theme_constant_override("separation", 5)
	vb.add_child(_questlog_box)
	var close := _button("Закрыть (J)")
	close.pressed.connect(_on_questlog_close)
	vb.add_child(close)

func _build_start() -> void:
	_start_screen = Control.new()
	_start_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_start_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_start_screen)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.08, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_start_screen.add_child(bg)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.position = Vector2(-220, -190)
	vb.size = Vector2(440, 380)
	vb.add_theme_constant_override("separation", 14)
	_start_screen.add_child(vb)
	var title := _label("РЫЦАРЬ", 52, Color(1, 0.88, 0.45))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var sub := _label("По следам похитителей", 24, Color(0.9, 0.9, 0.95))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	vb.add_child(_label("", 10))
	var new_btn := _button("Новая игра", 22)
	new_btn.pressed.connect(_on_start_new)
	vb.add_child(new_btn)
	var cont_btn := _button("Продолжить", 22)
	cont_btn.pressed.connect(_on_start_continue)
	cont_btn.disabled = not Game.has_save()
	vb.add_child(cont_btn)
	var help_btn := _button("Управление", 20)
	help_btn.pressed.connect(_on_help)
	vb.add_child(help_btn)
	var exit_btn := _button("Выход", 20)
	exit_btn.pressed.connect(_on_exit)
	vb.add_child(exit_btn)
	var help := _label("ПКМ — идти / атаковать\nQ — удар, W — блок, E — рывок\nF — взаимодействие, 1 — зелье\nTab — инвентарь, J — задания\nКолесо мыши — приближение камеры", 16, Color(0.8, 0.85, 0.85))
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.name = "HelpText"
	help.visible = false
	vb.add_child(help)
	_help_text = help

func _build_death() -> void:
	_death_screen = _screen(Color(0.12, 0.02, 0.03, 0.94), "ВЫ ПАЛИ В БОЮ")
	_death_screen.visible = false
	_root.add_child(_death_screen)

func _build_victory() -> void:
	_victory_screen = _screen(Color(0.05, 0.12, 0.06, 0.95), "ПОБЕДА!")
	_victory_screen.visible = false
	_root.add_child(_victory_screen)
	_victory_text = _label("", 19, Color(0.95, 0.95, 0.9))
	_victory_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_victory_text.custom_minimum_size = Vector2(760, 200)
	for child in _victory_screen.get_children():
		if child is VBoxContainer:
			child.add_child(_victory_text)
			break

func _screen(bg: Color, title: String) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	var r := ColorRect.new()
	r.color = bg
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(r)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.position = Vector2(-260, -200)
	vb.size = Vector2(520, 400)
	vb.add_theme_constant_override("separation", 14)
	c.add_child(vb)
	var t := _label(title, 46, Color(1, 0.85, 0.4))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	if title == "ВЫ ПАЛИ В БОЮ":
		var again := _button("Продолжить с сохранения", 20)
		again.pressed.connect(_on_restart)
		vb.add_child(again)
		var menu := _button("В главное меню", 20)
		menu.pressed.connect(_on_to_menu)
		vb.add_child(menu)
	else:
		var again := _button("Сыграть ещё раз", 20)
		again.pressed.connect(_on_restart)
		vb.add_child(again)
		var menu := _button("В главное меню", 20)
		menu.pressed.connect(_on_to_menu)
		vb.add_child(menu)
	return c

# ---------------------------------------------------------------- сигналы

func _connect_game() -> void:
	Game.connect("quest_list_changed", _refresh_quests)
	Game.connect("quest_updated", _refresh_quests)
	Game.connect("squad_changed", _refresh_squad)
	Game.connect("toast", _show_toast)
	Game.connect("game_lost", _on_game_lost)
	Game.connect("game_won", _on_game_won)

func _on_start_new() -> void:
	Sfx.play("select")
	Game.reset_run()
	Game.clear_save()
	emit_signal("start_requested", false)

func _on_start_continue() -> void:
	Sfx.play("select")
	emit_signal("start_requested", true)

func _on_help() -> void:
	if _help_text != null:
		_help_text.visible = not _help_text.visible

func _on_exit() -> void:
	emit_signal("exit_requested")

func _on_restart() -> void:
	Sfx.play("select")
	emit_signal("restart_requested")

func _on_to_menu() -> void:
	Sfx.play("select")
	Game.started = false
	Game.ended = false
	get_tree().reload_current_scene()

func _on_shop_close() -> void:
	_shop.visible = false

func _on_inventory_close() -> void:
	_inventory.visible = false

func _on_questlog_close() -> void:
	_questlog.visible = false

# ---------------------------------------------------------------- публичное

func set_prompt(text: String) -> void:
	_prompt_text = text

func set_zone(text: String) -> void:
	_zone_label.text = text

func show_toast(text: String) -> void:
	_show_toast(text)

func _show_toast(text: String) -> void:
	_toast_label.text = text
	_toast_time = 2.2

func show_banner(text: String) -> void:
	_banner_label.text = text
	_banner_time = 2.6

func show_dialogue(data: Dictionary) -> void:
	_dialogue_name.text = str(data.get("name", ""))
	_dialogue_text.text = str(data.get("text", ""))
	for c in _dialogue_options.get_children():
		c.queue_free()
	var options: Array = data.get("options", [])
	if options.is_empty():
		var b := _button("Закрыть (F)")
		b.pressed.connect(_on_dialogue_close)
		_dialogue_options.add_child(b)
	else:
		for opt in options:
			var b := _button(str(opt.get("label", "...")))
			var npc = data.get("npc")
			var id := str(opt.get("id", ""))
			b.pressed.connect(_on_dialogue_option.bind(id, npc))
			_dialogue_options.add_child(b)
	_dialogue.visible = true
	get_tree().paused = true

func _on_dialogue_option(id: String, npc) -> void:
	Sfx.play("select")
	if npc != null and is_instance_valid(npc) and npc.has_method("handle_option"):
		npc.handle_option(id)
	else:
		close_dialogue()

func _on_dialogue_close() -> void:
	close_dialogue()

func close_dialogue() -> void:
	_dialogue.visible = false
	if get_tree().paused:
		get_tree().paused = false

func is_dialogue_open() -> bool:
	return _dialogue.visible

func open_shop(merchant) -> void:
	_refresh_shop()
	_shop.visible = true
	get_tree().paused = true

func close_shop() -> void:
	_shop.visible = false
	if get_tree().paused:
		get_tree().paused = false

func is_shop_open() -> bool:
	return _shop.visible

func toggle_inventory() -> void:
	if _inventory.visible:
		_inventory.visible = false
		return
	_refresh_inventory()
	_inventory.visible = true

func toggle_questlog() -> void:
	if _questlog.visible:
		_questlog.visible = false
		return
	_refresh_questlog()
	_questlog.visible = true

func any_panel_open() -> bool:
	return _inventory.visible or _questlog.visible or _shop.visible or _dialogue.visible

func close_all_panels() -> void:
	_inventory.visible = false
	_questlog.visible = false
	_shop.visible = false
	if _dialogue.visible:
		close_dialogue()

func set_quest_marker(pos: Vector3) -> void:
	if _map != null:
		_map.quest_marker = pos

func show_start() -> void:
	_start_screen.visible = true

func hide_start() -> void:
	_start_screen.visible = false

# ---------------------------------------------------------------- обновления

func _refresh_quests(_id: String = "") -> void:
	for c in _quest_box.get_children():
		c.queue_free()
	var title := _label("Задания", 19, Color(1, 0.85, 0.45))
	_quest_box.add_child(title)
	var shown := 0
	for q in Game.quests:
		if q["state"] != "active":
			continue
		shown += 1
		var line := _label("%s  (%d/%d)" % [q["title"], q["progress"], q["goal"]], 16)
		_quest_box.add_child(line)
		var desc := _label(str(q["desc"]), 13, Color(0.75, 0.78, 0.75))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_quest_box.add_child(desc)
	if shown == 0:
		_quest_box.add_child(_label("Пока нет активных заданий", 15, Color(0.7, 0.7, 0.7)))

func _refresh_squad() -> void:
	for c in _squad_box.get_children():
		c.queue_free()
	_squad_box.add_child(_label("Отряд", 19, Color(0.6, 1, 0.7)))
	if Game.allies.is_empty():
		_squad_box.add_child(_label("Пусто", 15, Color(0.7, 0.7, 0.7)))
		return
	for a in Game.allies:
		if not is_instance_valid(a):
			continue
		_squad_box.add_child(_label("%s  %d/%d" % [a.display_name, int(a.hp), int(a.max_hp)], 15, Color(0.85, 0.95, 0.85)))

func _refresh_shop() -> void:
	_shop_gold.text = "Ваше золото: %d" % Game.gold
	for c in _shop_box.get_children():
		c.queue_free()
	for item in GameData.SHOP_ITEMS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var info := VBoxContainer.new()
		info.custom_minimum_size = Vector2(300, 0)
		var name_text := str(item["name"])
		match str(item["id"]):
			"armor":
				name_text = GameData.shop_item_label(item) if Game.armor_level < 3 else "Броня: максимум"
			"sword":
				name_text = GameData.shop_item_label(item) if Game.sword_level < 3 else "Меч: максимум"
		info.add_child(_label(name_text, 18))
		info.add_child(_label(str(item["desc"]), 14, Color(0.75, 0.78, 0.75)))
		row.add_child(info)
		var cost := GameData.shop_item_cost(item)
		var can := cost > 0 and Game.gold >= cost
		var b := _button("Купить (%d)" % cost)
		b.disabled = not can
		b.pressed.connect(_on_shop_buy.bind(str(item["id"])))
		row.add_child(b)
		_shop_box.add_child(row)

func _on_shop_buy(item_id: String) -> void:
	emit_signal("shop_buy", item_id)
	_refresh_shop()

func _refresh_inventory() -> void:
	for c in _inventory_box.get_children():
		c.queue_free()
	_inventory_box.add_child(_label("Золото: %d" % Game.gold, 18, Color(1, 0.88, 0.4)))
	_inventory_box.add_child(_label("Зелья: %d" % Game.potions, 18))
	_inventory_box.add_child(_label("Броня: %d ур. (+%d HP)" % [Game.armor_level, Game.armor_level * Game.ARMOR_BONUS], 18))
	_inventory_box.add_child(_label("Меч: %d ур." % Game.sword_level + ("  (легендарный)" if Game.get_flag("has_legendary_sword") else ""), 18))
	_inventory_box.add_child(_label("Сокровища замка: %d" % Game.treasure, 18, Color(0.8, 0.9, 1)))
	_inventory_box.add_child(_label("Репутация: %d" % Game.reputation, 18, Color(0.7, 0.95, 0.8)))
	_inventory_box.add_child(_label("Потеряно союзников: %d" % Game.allies_lost, 16, Color(0.9, 0.6, 0.6)))

func _refresh_questlog() -> void:
	for c in _questlog_box.get_children():
		c.queue_free()
	for q in Game.quests:
		var mark := "[ ]"
		var col := Color(0.9, 0.9, 0.9)
		if q["state"] == "done":
			mark = "[x]"
			col = Color(0.5, 0.85, 0.5)
		var line := _label("%s %s (%d/%d)" % [mark, q["title"], q["progress"], q["goal"]], 17, col)
		_questlog_box.add_child(line)
		var desc := _label(str(q["desc"]), 13, Color(0.7, 0.72, 0.7))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_questlog_box.add_child(desc)

func _on_game_lost() -> void:
	_death_screen.visible = true
	get_tree().paused = true

func _on_game_won(ending_id: String) -> void:
	_victory_text.text = GameData.ending_text(ending_id)
	_victory_screen.visible = true
	get_tree().paused = true
