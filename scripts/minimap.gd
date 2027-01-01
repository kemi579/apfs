class_name Minimap
extends Control
## Мини-карта: рисует зоны, персонажей и цель задания.

var world_min: Vector3 = Vector3(-520, 0, -230)
var world_max: Vector3 = Vector3(780, 0, 230)
var margin: float = 10.0
var quest_marker: Vector3 = Vector3(INF, 0, INF)

func _draw() -> void:
	var sz := size
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.07, 0.11, 0.07, 0.85))
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.55, 0.6, 0.45, 0.6), false, 2.0)

	var avail := Vector2(sz.x - margin * 2.0, sz.y - margin * 2.0)
	var sc := minf(avail.x / (world_max.x - world_min.x), avail.y / (world_max.z - world_min.z))
	var origin := Vector2(margin, margin)

	for zone in GameData.ZONES:
		var c: Vector3 = zone["center"]
		var r: float = zone["radius"]
		var p := Vector2(origin.x + (c.x - world_min.x) * sc, origin.y + (c.z - world_min.z) * sc)
		var pr := Vector2(r * sc, r * sc)
		draw_rect(Rect2(p - pr, pr * 2.0), Color(0.25, 0.32, 0.2, 0.35), true)

	for e in get_tree().get_nodes_in_group("minimap"):
		if not is_instance_valid(e):
			continue
		var col := Color(0.9, 0.9, 0.9)
		var rad := 2.5
		if e.is_in_group("merchants"):
			col = Color(0.98, 0.85, 0.25)
			rad = 3.5
		elif e.is_in_group("villagers"):
			col = Color(0.4, 0.9, 0.95)
		elif e.is_in_group("interactables"):
			var k := str(e.get("kind"))
			match k:
				"sword": col = Color(0.65, 0.4, 1.0); rad = 4.0
				"pedestal": col = Color(0.95, 0.5, 0.95)
				"chest": col = Color(0.8, 0.6, 0.25)
				_: col = Color(0.9, 0.9, 0.9)
		if e.has_method("get") and e.get("team") != null:
			var team := str(e.get("team"))
			match team:
				"player":
					col = Color(1, 1, 1); rad = 4.0
				"enemy":
					col = Color(0.92, 0.25, 0.22)
				"friend":
					col = Color(0.3, 0.92, 0.4)
				"npc":
					col = Color(0.4, 0.85, 0.95)
		var p2 := Vector2(origin.x + (e.global_position.x - world_min.x) * sc, origin.y + (e.global_position.z - world_min.z) * sc)
		draw_circle(p2, rad, col)

	if quest_marker.x < 1e8:
		var pm := Vector2(origin.x + (quest_marker.x - world_min.x) * sc, origin.y + (quest_marker.z - world_min.z) * sc)
		draw_circle(pm, 5.0, Color(1.0, 0.75, 0.15, 0.9))
		draw_circle(pm, 8.0, Color(1.0, 0.75, 0.15, 0.35))

	if Game.player != null:
		var pp := Vector2(origin.x + (Game.player.global_position.x - world_min.x) * sc, origin.y + (Game.player.global_position.z - world_min.z) * sc)
		var fwd: Vector3 = Game.player.get_forward()
		draw_line(pp, pp + Vector2(fwd.x, fwd.z) * 8.0, Color(1, 1, 1, 0.9), 2.0)
