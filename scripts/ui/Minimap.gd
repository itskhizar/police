class_name Minimap
extends Control

## Compact city radar minimap (bottom-right) showing road grid, green player arrow,
## red police dots, and nearby cash/repair pickups.

var player_ref: PlayerCar
var police_spawner: PoliceSpawner
var pool_manager: PoolManager

const RADAR_RANGE := 1450.0


func _ready() -> void:
	custom_minimum_size = Vector2(158, 158)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var center := size * 0.5
	var scale_f := (size.x * 0.5 - 8.0) / RADAR_RANGE

	# Dark radar background
	draw_rect(rect, Color(0.11, 0.14, 0.19, 0.88), true)

	if is_instance_valid(player_ref):
		var ppos := player_ref.global_position
		var cs := CityChunk.CHUNK_SIZE
		var rw := CityChunk.ROAD_W

		# Draw nearby city road grid lines
		var min_cx := int(floor((ppos.x - RADAR_RANGE) / cs))
		var max_cx := int(floor((ppos.x + RADAR_RANGE) / cs))
		var min_cy := int(floor((ppos.y - RADAR_RANGE) / cs))
		var max_cy := int(floor((ppos.y + RADAR_RANGE) / cs))
		var road_col := Color(0.28, 0.34, 0.42, 0.72)

		for cx in range(min_cx, max_cx + 1):
			var wx := float(cx) * cs + rw * 0.5
			var sx := center.x + (wx - ppos.x) * scale_f
			if sx >= 4 and sx <= size.x - 4:
				draw_line(Vector2(sx, 4), Vector2(sx, size.y - 4), road_col, 7.0)

		for cy in range(min_cy, max_cy + 1):
			var wy := float(cy) * cs + rw * 0.5
			var sy := center.y + (wy - ppos.y) * scale_f
			if sy >= 4 and sy <= size.y - 4:
				draw_line(Vector2(4, sy), Vector2(size.x - 4, sy), road_col, 7.0)

		# Nearby pickups (subtle green cash / blue wrench dots)
		if pool_manager:
			for pk in pool_manager.pickups:
				if not pk.active:
					continue
				var rel := (pk.global_position - ppos) * scale_f
				if absf(rel.x) < size.x * 0.46 and absf(rel.y) < size.y * 0.46:
					var col := Color("#38b6ff") if pk.kind == "repair" else Color("#46e06f")
					draw_circle(center + rel, 2.8, col)

		# Police red dots
		if police_spawner:
			for cop in police_spawner.police_pool:
				if not cop.active:
					continue
				var rel := (cop.global_position - ppos) * scale_f
				rel.x = clampf(rel.x, -size.x * 0.45, size.x * 0.45)
				rel.y = clampf(rel.y, -size.y * 0.45, size.y * 0.45)
				var dp := center + rel
				draw_circle(dp, 5.2, Color(1.0, 0.15, 0.2, 0.35))
				draw_circle(dp, 3.6, Color("#ff2a3c"))
				draw_arc(dp, 3.6, 0.0, TAU, 12, Color("#111319"), 1.2, true)

		# Green directional player arrow in center
		var rot := player_ref.rotation
		var fwd := Vector2.RIGHT.rotated(rot)
		var side := Vector2.DOWN.rotated(rot)
		var arrow := PackedVector2Array([
			center + fwd * 9.5,
			center - fwd * 6.5 + side * 6.5,
			center - fwd * 3.0,
			center - fwd * 6.5 - side * 6.5,
		])
		draw_colored_polygon(arrow, Color("#38e54d"))
		arrow.append(arrow[0])
		draw_polyline(arrow, Color("#0b1f10"), 1.6, true)

	# Crisp outer radar bezel
	draw_rect(rect, Color("#94a3b8"), false, 2.5)
	draw_rect(rect.grow(-2.5), Color("#1e293b"), false, 1.5)
