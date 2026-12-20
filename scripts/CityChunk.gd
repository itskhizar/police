class_name CityChunk
extends Node2D

## Modular 1024x1024 stylized city chunk.
## Road spans x=[0..ROAD_W] and y=[0..ROAD_W], forming a wide 4-way intersection
## with yellow crosswalks at the corner, and a 684x684 city block (buildings or park)
## with 2.5D rooftop depth, drop shadows, neon awnings, and park trees.

const CHUNK_SIZE := 1024.0
const ROAD_W := 340.0
const BLOCK_START := ROAD_W
const BLOCK_SIZE := CHUNK_SIZE - ROAD_W # 684.0
const SIDEWALK_W := 42.0

var grid_coord: Vector2i = Vector2i.ZERO
var variant: int = 0 # 0=downtown, 1=park, 2=plaza, 3=commercial
var _seed_val: int = 0
var _buildings: Array[Dictionary] = []
var _trees: Array[Dictionary] = []
var _block_body: StaticBody2D
var _block_col: CollisionShape2D


func _ready() -> void:
	z_index = -10
	_block_body = StaticBody2D.new()
	_block_body.collision_layer = 1 # Layer 1: World
	_block_body.collision_mask = 0
	_block_col = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	var inner := BLOCK_SIZE - SIDEWALK_W * 1.45
	shape.size = Vector2(inner, inner)
	_block_col.shape = shape
	_block_col.position = Vector2(BLOCK_START + BLOCK_SIZE * 0.5, BLOCK_START + BLOCK_SIZE * 0.5)
	_block_body.add_child(_block_col)
	add_child(_block_body)


func configure(coord: Vector2i) -> void:
	grid_coord = coord
	position = Vector2(float(coord.x) * CHUNK_SIZE, float(coord.y) * CHUNK_SIZE)
	_seed_val = absi(coord.x * 73856093 ^ coord.y * 19349663)
	variant = _seed_val % 4
	# Keep starting block near (0,0) vibrant downtown with park nearby
	if coord == Vector2i(0, 0):
		variant = 0
	elif coord == Vector2i(-1, 0) or coord == Vector2i(0, 1):
		variant = 1
	_generate_block_layout()
	queue_redraw()


func _generate_block_layout() -> void:
	_buildings.clear()
	_trees.clear()

	var rng := RandomNumberGenerator.new()
	rng.seed = _seed_val + 1337
	var bx := BLOCK_START + SIDEWALK_W + 8.0
	var by := BLOCK_START + SIDEWALK_W + 8.0
	var bw := BLOCK_SIZE - (SIDEWALK_W + 8.0) * 2.0 # ~584

	var palette: Array[Color] = [
		Color("#8d5b4c"), # warm brick
		Color("#5a6c82"), # steel slate
		Color("#b06d53"), # terracotta
		Color("#4a7c82"), # teal office
		Color("#705d7a"), # dusk violet
		Color("#9c7e54"), # sandstone
	]
	var awning_palette: Array[Color] = [
		Color("#00f5d4"), # neon cyan
		Color("#ff5964"), # coral red
		Color("#ffb703"), # warm gold
		Color("#4cc9f0"), # sky blue
	]

	match variant:
		1: # Lush City Park with green & autumn trees
			for _i in range(13):
				var tx := bx + rng.randf_range(42.0, bw - 42.0)
				var ty := by + rng.randf_range(42.0, bw - 42.0)
				var r := rng.randf_range(26.0, 44.0)
				var col := Color("#3d9e49") if rng.randf() > 0.28 else Color("#d9822b")
				if rng.randf() < 0.25:
					col = Color("#57b847")
				_trees.append({"pos": Vector2(tx, ty), "r": r, "col": col})

		2: # Corner High-Rise + Courtyard Trees
			_buildings.append({
				"rect": Rect2(bx + 12, by + 12, bw * 0.56, bw * 0.56),
				"col": palette[rng.randi() % palette.size()],
				"awning": awning_palette[rng.randi() % awning_palette.size()],
				"height": 26.0,
				"hvac": true,
				"helipad": true,
			})
			_buildings.append({
				"rect": Rect2(bx + bw * 0.62, by + 12, bw * 0.35, bw * 0.94),
				"col": palette[rng.randi() % palette.size()],
				"awning": awning_palette[rng.randi() % awning_palette.size()],
				"height": 20.0,
				"hvac": true,
				"helipad": false,
			})
			for i in range(4):
				_trees.append({
					"pos": Vector2(bx + 54.0 + float(i) * 72.0, by + bw - 58.0),
					"r": rng.randf_range(22.0, 30.0),
					"col": Color("#48a84c") if i % 2 == 0 else Color("#d9822b"),
				})

		3: # Dual Commercial Complex
			var split := bw * 0.48
			_buildings.append({
				"rect": Rect2(bx + 8, by + 8, bw - 16, split - 14),
				"col": palette[rng.randi() % palette.size()],
				"awning": awning_palette[rng.randi() % awning_palette.size()],
				"height": 22.0,
				"hvac": true,
				"helipad": false,
			})
			_buildings.append({
				"rect": Rect2(bx + 8, by + split + 10, bw * 0.48 - 10, bw - split - 18),
				"col": palette[rng.randi() % palette.size()],
				"awning": awning_palette[rng.randi() % awning_palette.size()],
				"height": 18.0,
				"hvac": true,
				"helipad": false,
			})
			_buildings.append({
				"rect": Rect2(bx + bw * 0.52, by + split + 10, bw * 0.48 - 16, bw - split - 18),
				"col": palette[rng.randi() % palette.size()],
				"awning": awning_palette[rng.randi() % awning_palette.size()],
				"height": 24.0,
				"hvac": false,
				"helipad": false,
			})

		_: # Variant 0: Classic Downtown 4-Building Block
			var half := bw * 0.5
			var gap := 16.0
			var rects := [
				Rect2(bx + 6, by + 6, half - gap, half - gap),
				Rect2(bx + half + 6, by + 6, half - gap - 6, half - gap),
				Rect2(bx + 6, by + half + 6, half - gap, half - gap - 6),
				Rect2(bx + half + 6, by + half + 6, half - gap - 6, half - gap - 6),
			]
			for r in rects:
				_buildings.append({
					"rect": r,
					"col": palette[rng.randi() % palette.size()],
					"awning": awning_palette[rng.randi() % awning_palette.size()],
					"height": rng.randf_range(16.0, 26.0),
					"hvac": rng.randf() > 0.3,
					"helipad": false,
				})


func _draw() -> void:
	var ink := Color(0.09, 0.11, 0.14, 1.0)

	# 1. Asphalt Road Base (fills entire chunk)
	draw_rect(Rect2(0, 0, CHUNK_SIZE, CHUNK_SIZE), Color("#383e47"), true)

	# Subtle darker tire-wear road tracks
	draw_rect(Rect2(ROAD_W * 0.25, 0, ROAD_W * 0.5, CHUNK_SIZE), Color("#333840"), true)
	draw_rect(Rect2(0, ROAD_W * 0.25, CHUNK_SIZE, ROAD_W * 0.5), Color("#333840"), true)

	# 2. Double Yellow Center Lane Lines (outside intersection)
	var mid := ROAD_W * 0.5
	var lane_col := Color("#e8b931")
	# Vertical road center lines
	draw_line(Vector2(mid - 3.5, ROAD_W + 46), Vector2(mid - 3.5, CHUNK_SIZE - 46), lane_col, 3.0)
	draw_line(Vector2(mid + 3.5, ROAD_W + 46), Vector2(mid + 3.5, CHUNK_SIZE - 46), lane_col, 3.0)
	# Horizontal road center lines
	draw_line(Vector2(ROAD_W + 46, mid - 3.5), Vector2(CHUNK_SIZE - 46, mid - 3.5), lane_col, 3.0)
	draw_line(Vector2(ROAD_W + 46, mid + 3.5), Vector2(CHUNK_SIZE - 46, mid + 3.5), lane_col, 3.0)

	# Dashed white outer lane dividers
	var dash_col := Color(0.75, 0.78, 0.84, 0.35)
	for d in range(int(ROAD_W + 70), int(CHUNK_SIZE - 60), 64):
		draw_line(Vector2(ROAD_W * 0.25, float(d)), Vector2(ROAD_W * 0.25, float(d) + 30.0), dash_col, 2.5)
		draw_line(Vector2(ROAD_W * 0.75, float(d)), Vector2(ROAD_W * 0.75, float(d) + 30.0), dash_col, 2.5)
		draw_line(Vector2(float(d), ROAD_W * 0.25), Vector2(float(d) + 30.0, ROAD_W * 0.25), dash_col, 2.5)
		draw_line(Vector2(float(d), ROAD_W * 0.75), Vector2(float(d) + 30.0, ROAD_W * 0.75), dash_col, 2.5)

	# 3. Bold Yellow Crosswalk Stripes around the 4-way Intersection
	var cw_col := Color("#eab308")
	var stripe_count := 8
	var stripe_gap := (ROAD_W - 44.0) / float(stripe_count)
	for i in range(stripe_count):
		var offset := 24.0 + float(i) * stripe_gap
		# Bottom crosswalk (south of intersection)
		draw_rect(Rect2(offset, ROAD_W + 6, stripe_gap * 0.58, 34), cw_col, true)
		# Right crosswalk (east of intersection)
		draw_rect(Rect2(ROAD_W + 6, offset, 34, stripe_gap * 0.58), cw_col, true)
		# Top crosswalk (north edge of chunk)
		draw_rect(Rect2(offset, CHUNK_SIZE - 40, stripe_gap * 0.58, 34), cw_col, true)
		# Left crosswalk (west edge of chunk)
		draw_rect(Rect2(CHUNK_SIZE - 40, offset, 34, stripe_gap * 0.58), cw_col, true)

	# 4. City Block Sidewalk + Curb Drop Shadow
	var block_rect := Rect2(BLOCK_START, BLOCK_START, BLOCK_SIZE, BLOCK_SIZE)
	draw_rect(Rect2(BLOCK_START + 8, BLOCK_START + 8, BLOCK_SIZE, BLOCK_SIZE), Color(0, 0, 0, 0.28), true)
	draw_rect(block_rect, Color("#9aa3ad"), true)
	draw_rect(block_rect, Color("#c3cbd4"), false, 4.0)
	draw_rect(block_rect, ink, false, 2.2)

	# Sidewalk paving grid lines
	var tile_col := Color(0.2, 0.24, 0.28, 0.22)
	for t in range(int(BLOCK_START) + 34, int(CHUNK_SIZE), 34):
		draw_line(Vector2(float(t), BLOCK_START), Vector2(float(t), BLOCK_START + SIDEWALK_W), tile_col, 1.4)
		draw_line(Vector2(float(t), CHUNK_SIZE - SIDEWALK_W), Vector2(float(t), CHUNK_SIZE), tile_col, 1.4)
		draw_line(Vector2(BLOCK_START, float(t)), Vector2(BLOCK_START + SIDEWALK_W, float(t)), tile_col, 1.4)
		draw_line(Vector2(CHUNK_SIZE - SIDEWALK_W, float(t)), Vector2(CHUNK_SIZE, float(t)), tile_col, 1.4)

	# Inner block ground
	var inner_rect := Rect2(BLOCK_START + SIDEWALK_W, BLOCK_START + SIDEWALK_W, BLOCK_SIZE - SIDEWALK_W * 2.0, BLOCK_SIZE - SIDEWALK_W * 2.0)
	if variant == 1:
		# Park grass lawn
		draw_rect(inner_rect, Color("#4ea846"), true)
		draw_rect(inner_rect, Color("#337330"), false, 5.0)
		# Cross park walkway
		var c := inner_rect.get_center()
		draw_rect(Rect2(c.x - 24, inner_rect.position.y, 48, inner_rect.size.y), Color("#b7bec7"), true)
		draw_rect(Rect2(inner_rect.position.x, c.y - 24, inner_rect.size.x, 48), Color("#b7bec7"), true)
		draw_circle(c, 42.0, Color("#c9cfd6"))
		draw_circle(c, 24.0, Color("#4cc9f0"))
		draw_arc(c, 24.0, 0.0, TAU, 24, Color("#8d99ae"), 4.0, true)
	else:
		# Urban concrete plaza interior
		draw_rect(inner_rect, Color("#565e69"), true)
		draw_rect(inner_rect, ink, false, 2.0)

	# 5. 2.5D Rooftop Buildings
	for b in _buildings:
		var r: Rect2 = b["rect"]
		var col: Color = b["col"]
		var awning: Color = b["awning"]
		var h: float = b["height"]

		# Building ground drop shadow (2.5D depth)
		draw_rect(Rect2(r.position + Vector2(h * 0.75, h * 0.85), r.size), Color(0, 0, 0, 0.36), true)

		# Glowing neon storefront awning along top/left edge
		draw_rect(Rect2(r.position.x + 14, r.position.y - 10, minf(90.0, r.size.x - 28), 10), awning, true)
		draw_rect(Rect2(r.position.x + 14, r.position.y - 10, minf(90.0, r.size.x - 28), 10), ink, false, 1.6)
		if ProceduralArt.glow_tex:
			draw_texture_rect(ProceduralArt.glow_tex, Rect2(r.position.x, r.position.y - 36, minf(120.0, r.size.x), 48), false, Color(awning.r, awning.g, awning.b, 0.28))

		# Facade wall (slightly darker base)
		draw_rect(r, col.darkened(0.24), true)
		draw_rect(r, ink, false, 2.4)

		# Elevated Roof slab (offset slightly up-left for 2.5D perspective)
		var roof := Rect2(r.position - Vector2(h * 0.22, h * 0.28), r.size)
		draw_rect(roof, col, true)
		# Inner roof parapet inset
		var inset := roof.grow(-11.0)
		draw_rect(inset, col.darkened(0.14), true)
		draw_rect(roof, ink, false, 2.6)
		draw_rect(inset, col.lightened(0.16), false, 2.0)

		# Rooftop HVAC & Skylight details
		if b["hvac"]:
			var ac := Rect2(inset.position + Vector2(14, 14), Vector2(36, 28))
			draw_rect(ac, Color("#8c97a6"), true)
			draw_rect(ac, ink, false, 1.8)
			draw_circle(ac.get_center(), 9.0, Color("#3a424d"))
			# Skylight glass
			if inset.size.x > 110:
				var sky := Rect2(inset.end - Vector2(68, 44), Vector2(52, 28))
				draw_rect(sky, Color("#4895ef"), true)
				draw_rect(sky, Color("#caf0f8"), false, 2.0)
				draw_line(sky.position, sky.end, Color(1, 1, 1, 0.35), 2.0)

		if b["helipad"]:
			var hc := inset.get_center()
			draw_arc(hc, 38.0, 0.0, TAU, 24, Color("#f4d35e"), 4.0, true)
			draw_line(hc + Vector2(-14, -18), hc + Vector2(-14, 18), Color("#f4d35e"), 5.0)
			draw_line(hc + Vector2(14, -18), hc + Vector2(14, 18), Color("#f4d35e"), 5.0)
			draw_line(hc + Vector2(-14, 0), hc + Vector2(14, 0), Color("#f4d35e"), 5.0)

	# 6. Stylized Park Trees (layered foliage + soft drop shadow)
	for tree_data in _trees:
		var p: Vector2 = tree_data["pos"]
		var rad: float = tree_data["r"]
		var tc: Color = tree_data["col"]
		draw_circle(p + Vector2(7, 9), rad, Color(0, 0, 0, 0.3))
		draw_circle(p, rad, tc.darkened(0.18))
		draw_arc(p, rad, 0.0, TAU, 20, ink, 2.2, true)
		draw_circle(p + Vector2(-rad * 0.2, -rad * 0.22), rad * 0.72, tc)
		draw_circle(p + Vector2(-rad * 0.32, -rad * 0.32), rad * 0.36, tc.lightened(0.2))

	# 7. Corner Streetlamps with warm glow pools
	var corners := [
		Vector2(BLOCK_START + 12, BLOCK_START + 12),
		Vector2(CHUNK_SIZE - 12, BLOCK_START + 12),
		Vector2(BLOCK_START + 12, CHUNK_SIZE - 12),
		Vector2(CHUNK_SIZE - 12, CHUNK_SIZE - 12),
	]
	for cp in corners:
		if ProceduralArt.glow_tex:
			draw_texture_rect(ProceduralArt.glow_tex, Rect2(cp - Vector2(56, 56), Vector2(112, 112)), false, Color(1.0, 0.9, 0.55, 0.22))
		draw_circle(cp, 6.0, Color("#495057"))
		draw_arc(cp, 6.0, 0.0, TAU, 12, ink, 1.8, true)
		draw_circle(cp, 3.0, Color("#fff3b0"))
