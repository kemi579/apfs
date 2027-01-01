class_name GameData
extends RefCounted
## Статические данные игры: зоны, враги, предметы, спавн, головоломка, концовки.

# ---------------------------------------------------------------- зоны

static var ZONES := [
	{"id": "castle", "name": "Замок", "center": Vector3(-430, 0, 0), "radius": 100.0, "ground": Color(0.58, 0.55, 0.5)},
	{"id": "village", "name": "Деревня", "center": Vector3(-165, 0, 0), "radius": 130.0, "ground": Color(0.42, 0.6, 0.32)},
	{"id": "camp", "name": "Лагерь разбойников", "center": Vector3(-24, 0, 0), "radius": 45.0, "ground": Color(0.46, 0.41, 0.3)},
	{"id": "forest", "name": "Лес", "center": Vector3(120, 0, 0), "radius": 200.0, "ground": Color(0.2, 0.4, 0.18)},
	{"id": "ruins", "name": "Древние руины", "center": Vector3(420, 0, 0), "radius": 125.0, "ground": Color(0.62, 0.59, 0.5)},
	{"id": "fortress", "name": "Крепость разбойников", "center": Vector3(660, 0, 0), "radius": 130.0, "ground": Color(0.33, 0.33, 0.38)},
]

## Зоны, которые строятся и заселяются на данном этапе разработки.
static var ENABLED_ZONES := ["castle", "village", "camp", "forest", "ruins", "fortress"]

const WORLD_MIN := Vector3(-520, 0, -230)
const WORLD_MAX := Vector3(780, 0, 230)

# ---------------------------------------------------------------- враги

static var ENEMY_STATS := {
	"swordsman": {
		"name": "Мечник", "hp": 46.0, "damage": 10.0, "speed": 5.6,
		"attack_range": 2.3, "attack_cooldown": 1.1, "aggro": 16.0,
		"gold": 14.0, "scale": 1.0, "color": Color(0.7, 0.25, 0.2), "score": 1,
	},
	"shield": {
		"name": "Щитоносец", "hp": 95.0, "damage": 8.0, "speed": 4.1,
		"attack_range": 2.3, "attack_cooldown": 1.5, "aggro": 15.0,
		"gold": 22.0, "scale": 1.12, "color": Color(0.35, 0.4, 0.55), "score": 1,
	},
	"archer": {
		"name": "Лучник", "hp": 36.0, "damage": 9.0, "speed": 5.0,
		"attack_range": 14.0, "attack_cooldown": 2.2, "aggro": 20.0,
		"gold": 18.0, "scale": 0.95, "color": Color(0.45, 0.5, 0.25), "score": 1,
	},
	"boss": {
		"name": "Чёрный рыцарь", "hp": 430.0, "damage": 22.0, "speed": 6.2,
		"attack_range": 3.0, "attack_cooldown": 1.3, "aggro": 26.0,
		"gold": 140.0, "scale": 1.5, "color": Color(0.12, 0.1, 0.14), "score": 5,
	},
}

# ---------------------------------------------------------------- магазин

static var SHOP_ITEMS := [
	{"id": "potion", "name": "Зелье здоровья", "desc": "Восстанавливает 50 ед. здоровья.", "cost": 30, "icon": "зелье"},
	{"id": "armor", "name": "Улучшение брони", "desc": "+25 к максимуму здоровья.", "cost": 0, "icon": "броня"},
	{"id": "sword", "name": "Улучшение меча", "desc": "+7 к урону мечом.", "cost": 0, "icon": "меч"},
]

static func armor_cost(level: int) -> int:
	if level < 1 or level > 3:
		return 0
	return Game.ARMOR_COSTS[level - 1]

static func sword_cost(level: int) -> int:
	if level < 1 or level > 3:
		return 0
	return Game.SWORD_COSTS[level - 1]

static func shop_item_cost(item: Dictionary) -> int:
	match str(item["id"]):
		"potion":
			return int(item["cost"])
		"armor":
			return armor_cost(Game.armor_level + 1)
		"sword":
			return sword_cost(Game.sword_level + 1)
		_:
			return 0

static func shop_item_label(item: Dictionary) -> String:
	match str(item["id"]):
		"armor":
			if Game.armor_level >= 3:
				return "Броня: максимум"
			return "Броня: уровень %d -> %d" % [Game.armor_level + 1, Game.armor_level + 1]
		"sword":
			if Game.sword_level >= 3:
				return "Меч: максимум"
			return "Меч: уровень %d -> %d" % [Game.sword_level + 1, Game.sword_level + 1]
		_:
			return str(item["name"])

# ---------------------------------------------------------------- спавн

## type: king | guard | villager | merchant | enemy | pedestal | sword | boss | princess | chest | gate
static var SPAWNS := [
	# Замок
	{"zone": "castle", "type": "king", "pos": Vector3(-430, 0, 12), "name": "Король Эдмунд"},
	{"zone": "castle", "type": "guard", "pos": Vector3(-446, 0, -16), "name": "Страж Гарольд"},
	{"zone": "castle", "type": "guard", "pos": Vector3(-414, 0, -16), "name": "Страж Ричард"},
	# Деревня
	{"zone": "village", "type": "villager", "pos": Vector3(-150, 0, 24), "name": "Мельник Гром", "family": true, "pay": 45,
	 "lines": ["Слышал, как ночью грохотала телега по дороге к лесу.", "У меня жена и двое детей... но принцессу жалко."]},
	{"zone": "village", "type": "villager", "pos": Vector3(-172, 0, -22), "name": "Охотник Лука", "family": false, "pay": 25,
	 "lines": ["Я видел разбойников у лесной дороги. Там их лагерь.", "Готов идти с вами, если заплатите за добычу."]},
	{"zone": "village", "type": "merchant", "pos": Vector3(-120, 0, 4), "name": "Торговка Бела"},
	# Лагерь разбойников
	{"zone": "camp", "type": "enemy", "kind": "swordsman", "pos": Vector3(-24, 0, -8)},
	{"zone": "camp", "type": "enemy", "kind": "archer", "pos": Vector3(-12, 0, 12)},
	{"zone": "camp", "type": "chest", "pos": Vector3(-30, 0, 3)},
	# Лес
	{"zone": "forest", "type": "enemy", "kind": "swordsman", "pos": Vector3(60, 0, -32)},
	{"zone": "forest", "type": "enemy", "kind": "swordsman", "pos": Vector3(92, 0, 26)},
	{"zone": "forest", "type": "enemy", "kind": "archer", "pos": Vector3(150, 0, -6)},
	{"zone": "forest", "type": "pedestal", "pos": Vector3(40, 0, -62), "crystal": "red"},
	{"zone": "forest", "type": "pedestal", "pos": Vector3(120, 0, -72), "crystal": "green"},
	{"zone": "forest", "type": "pedestal", "pos": Vector3(202, 0, -52), "crystal": "blue"},
	{"zone": "forest", "type": "note", "pos": Vector3(72, 0, 42)},
	{"zone": "forest", "type": "gate", "pos": Vector3(292, 0, 0), "gate_id": "gate_forest"},
	# Руины
	{"zone": "ruins", "type": "enemy", "kind": "shield", "pos": Vector3(350, 0, -22)},
	{"zone": "ruins", "type": "enemy", "kind": "swordsman", "pos": Vector3(382, 0, 22)},
	{"zone": "ruins", "type": "enemy", "kind": "archer", "pos": Vector3(438, 0, -28)},
	{"zone": "ruins", "type": "sword", "pos": Vector3(430, 0, 6)},
	{"zone": "ruins", "type": "gate", "pos": Vector3(560, 0, 0), "gate_id": "gate_fortress"},
	# Крепость
	{"zone": "fortress", "type": "boss", "pos": Vector3(662, 0, 2)},
	{"zone": "fortress", "type": "enemy", "kind": "archer", "pos": Vector3(618, 0, 42)},
	{"zone": "fortress", "type": "princess", "pos": Vector3(686, 0, -20)},
]

# ---------------------------------------------------------------- головоломка

static var PUZZLE_ORDER := ["red", "green", "blue"]
static var CRYSTAL_NAMES := {"red": "алый", "green": "зелёный", "blue": "синий"}
static var PUZZLE_HINT := "«Сначала зажги цвет крови, потом цвет листвы, потом цвет неба»."
static var PUZZLE_SOLVED_TEXT := "Кристаллы вспыхивают в верном порядке. Где-то на востоке открылась калитка."

# ---------------------------------------------------------------- концовки

static func ending_text(ending_id: String) -> String:
	match ending_id:
		"gold":
			return "Принцесса спасена, сокровища замка возвращены, а по королевству ходят легенды о рыцаре, чей отряд не потерял ни одного человека. Король лично вручает вам орден Золотой звезды. Деревня зовёт вас кумом, а мельник Гром — другом семьи."
		"good":
			return "Принцесса спасена и украденное возвращено. Вы отказались от наград: достаточно того, что в королевстве снова мирно. Путники на дорогах рассказывают, что рыцарь держит слово."
		"bitter":
			return "Принцессу вы освободили, но цена была высока: друзья остались лежать на дорогах, а сокровища рассыпались по карманам разбойников. Король благодарит вас, но в его глазах — сомнение. Может, в другой раз вы найдёте путь, где не придётся платить столь дорого."
		_:
			return "Принцесса спасена. Путешествие окончено."
