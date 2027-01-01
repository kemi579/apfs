extends NPC
## Торговец: продаёт зелья, броню и улучшения меча.

func setup(props: Dictionary = {}) -> void:
	super.setup(props)
	add_to_group("merchants")

func _apply_visual(_opts: Dictionary) -> void:
	super._apply_visual({"body": Color(0.35, 0.5, 0.3), "accent": Color(0.95, 0.88, 0.7), "scale": 1.0})

func get_interact_label() -> String:
	return "Торговать: " + npc_name

func interact() -> void:
	var ui = _ui()
	if ui == null:
		return
	ui.open_shop(self)
