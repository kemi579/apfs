extends NPC
## Житель деревни: можно позвать в отряд убеждением или платой. Вправе отказать.

var has_family: bool = false
var pay: int = 30
var helped: bool = false
var refused: int = 0
var recruited: bool = false
var lines: Array = []
var npc_id: String = ""

func setup(props: Dictionary = {}) -> void:
	super.setup(props)
	has_family = bool(props.get("family", false))
	pay = int(props.get("pay", 30))
	lines = props.get("lines", [])
	npc_id = str(props.get("name", "villager"))
	add_to_group("villagers")

func _apply_visual(_opts: Dictionary) -> void:
	var body := Color(0.6, 0.5, 0.35)
	if has_family:
		body = Color(0.55, 0.35, 0.4)
	super._apply_visual({"body": body, "accent": Color(0.93, 0.87, 0.74), "scale": 0.97})

func get_interact_label() -> String:
	if recruited:
		return npc_name + " (в отряде)"
	return "Поговорить: " + npc_name

func interact() -> void:
	var ui = _ui()
	if ui == null:
		return
	if recruited:
		ui.show_dialogue({"name": npc_name, "text": "Я с вами, рыцарь. Куда скажете — туда и пойду.", "options": [], "npc": self})
		return
	if Game.get_quest("q_trail")["state"] == "active":
		Game.complete_quest("q_trail")
		Game.start_quest("q_bandits")
	var text := ""
	if lines.size() > 0:
		text = " ".join(PackedStringArray(lines))
	text += "\n\nВы хотите позвать меня в отряд?"
	ui.show_dialogue({
		"name": npc_name,
		"text": text,
		"options": [
			{"id": "recruit", "label": "Позвать в отряд"},
			{"id": "help", "label": "Помочь по хозяйству (+убеждение)"},
			{"id": "pay", "label": "Предложить плату (%d золота)" % pay},
			{"id": "leave", "label": "Отпустить"},
		],
		"npc": self,
	})

func handle_option(option_id: String) -> void:
	match option_id:
		"recruit":
			_attempt(false)
		"pay":
			_attempt(true)
		"help":
			helped = true
			Sfx.play("select")
			_show_after("Вы помогаете по хозяйству. %s оценил это — шанс убедить вырос." % npc_name)
		"leave":
			var ui = _ui()
			if ui != null:
				ui.close_dialogue()

func _chance() -> float:
	var c := 0.5
	if has_family:
		c -= 0.28
	else:
		c += 0.22
	c += Game.reputation / 350.0
	if helped:
		c += 0.15
	c -= 0.08 * refused
	return clampf(c, 0.05, 0.95)

func _attempt(with_pay: bool) -> void:
	if with_pay and Game.gold < pay:
		_show_after("У вас не хватает золота.")
		return
	var chance := _chance() + (0.3 if with_pay else 0.0)
	if with_pay:
		Game.spend_gold(pay)
	if randf() < chance:
		_recruit()
	else:
		refused += 1
		var reason := "Мне надо подумать."
		if has_family:
			reason = "У меня семья и дети... Простите, я не могу."
		_show_after(reason)

func _recruit() -> void:
	recruited = true
	Game.add_reputation(2)
	Game.advance_quest("q_recruit", 1)
	Sfx.play("quest")
	var ui = _ui()
	if ui != null:
		ui.show_dialogue({"name": npc_name, "text": "Хорошо! Я возьму оружие и пойду с вами.", "options": [{"id": "leave", "label": "В путь!"}], "npc": self})
	var mains := get_tree().get_nodes_in_group("main")
	if mains.size() > 0:
		mains[0].on_villager_recruited(self)

func _show_after(text: String) -> void:
	var ui = _ui()
	if ui == null:
		return
	ui.show_dialogue({
		"name": npc_name,
		"text": text,
		"options": [
			{"id": "recruit", "label": "Позвать в отряд"},
			{"id": "help", "label": "Помочь по хозяйству (+убеждение)"},
			{"id": "pay", "label": "Предложить плату (%d золота)" % pay},
			{"id": "leave", "label": "Отпустить"},
		],
		"npc": self,
	})
