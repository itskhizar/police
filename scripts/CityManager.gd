class_name CityManager
extends Node2D

## Chunk-based infinite 3x3 city grid around the player.
## Recycles 9 CityChunk nodes with zero allocations and populates roads with
## glowing Cash stacks, Repair wrenches, and destructible concrete barriers.

const GRID_RADIUS := 1 # 3x3 = 9 chunks (3072x3072 coverage around player)

var _chunks: Array[CityChunk] = []
var _active_coords: Dictionary = {} # Vector2i -> CityChunk
var _populated_coords: Dictionary = {} # Vector2i -> true
var _last_player_chunk: Vector2i = Vector2i(999999, 999999)

var pool_manager: PoolManager
var player_ref: Node2D


func _ready() -> void:
	for _i in range((GRID_RADIUS * 2 + 1) * (GRID_RADIUS * 2 + 1)):
		var chunk := CityChunk.new()
		add_child(chunk)
		_chunks.append(chunk)


func reset_city(center_pos: Vector2) -> void:
	_active_coords.clear()
	_populated_coords.clear()
	_last_player_chunk = Vector2i(999999, 999999)
	update_chunks(center_pos, false)


func update_chunks(player_pos: Vector2, spawn_props: bool = true) -> void:
	var cx := int(floor(player_pos.x / CityChunk.CHUNK_SIZE))
	var cy := int(floor(player_pos.y / CityChunk.CHUNK_SIZE))
	var center := Vector2i(cx, cy)
	if center == _last_player_chunk:
		return
	_last_player_chunk = center

	var needed: Array[Vector2i] = []
	for dy in range(-GRID_RADIUS, GRID_RADIUS + 1):
		for dx in range(-GRID_RADIUS, GRID_RADIUS + 1):
			needed.append(Vector2i(cx + dx, cy + dy))

	# Recycle chunks no longer in the 3x3 window
	var free_chunks: Array[CityChunk] = []
	for coord in _active_coords.keys():
		if not needed.has(coord):
			free_chunks.append(_active_coords[coord])
			_active_coords.erase(coord)
			_populated_coords.erase(coord)

	# On initial reset, all 9 chunks are free
	if _active_coords.is_empty():
		free_chunks = _chunks.duplicate()

	for coord in needed:
		if not _active_coords.has(coord):
			var chunk: CityChunk = free_chunks.pop_back()
			chunk.configure(coord)
			_active_coords[coord] = chunk
			if spawn_props and not _populated_coords.has(coord):
				_populate_chunk_props(coord)
				_populated_coords[coord] = true

	# Clean up distant pickups & barriers so pools stay fresh
	if pool_manager:
		var max_dist_sq := (CityChunk.CHUNK_SIZE * 1.85) * (CityChunk.CHUNK_SIZE * 1.85)
		for pk in pool_manager.pickups:
			if pk.active and pk.global_position.distance_squared_to(player_pos) > max_dist_sq:
				pk.deactivate()
		for b in pool_manager.barriers:
			if b.active and b.global_position.distance_squared_to(player_pos) > max_dist_sq:
				b.active = false
				b.visible = false


func _populate_chunk_props(coord: Vector2i) -> void:
	if pool_manager == null or player_ref == null:
		return
	# Skip spawning right on top of the player's starting intersection
	if coord == Vector2i(0, 0):
		_spawn_cash_line(Vector2(380, 170), Vector2(1, 0), 3)
		return

	var base := Vector2(float(coord.x) * CityChunk.CHUNK_SIZE, float(coord.y) * CityChunk.CHUNK_SIZE)
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(coord.x * 928371 ^ coord.y * 419283) + Time.get_ticks_msec() % 97

	# 1. Spawn a line of 3 glowing Cash stacks along a road lane or drift curve
	if rng.randf() < 0.78:
		if rng.randf() < 0.5:
			_spawn_cash_line(base + Vector2(CityChunk.ROAD_W + 170.0, CityChunk.ROAD_W * 0.5), Vector2(1, 0), 3)
		else:
			_spawn_cash_line(base + Vector2(CityChunk.ROAD_W * 0.5, CityChunk.ROAD_W + 170.0), Vector2(0, 1), 3)

	# 2. Spawn a Repair Wrench occasionally (more likely if player is damaged)
	var repair_chance := 0.22
	if player_ref.has_method("get_hp_ratio") and player_ref.get_hp_ratio() < 0.7:
		repair_chance = 0.55
	if rng.randf() < repair_chance:
		var rpos := base + Vector2(CityChunk.ROAD_W * 0.5, CityChunk.ROAD_W * 0.5)
		pool_manager.spawn_pickup(rpos, "repair", 35, player_ref)

	# 3. Spawn 1-2 Concrete Barriers along road shoulders or partial lane chicanes
	if rng.randf() < 0.65:
		if rng.randf() < 0.5:
			# Horizontal road partial barrier
			var bx := base.x + CityChunk.ROAD_W + rng.randf_range(160.0, 520.0)
			var by := base.y + (95.0 if rng.randf() < 0.5 else CityChunk.ROAD_W - 95.0)
			pool_manager.spawn_barrier(Vector2(bx, by), 0.0)
		else:
			# Vertical road partial barrier
			var bx := base.x + (95.0 if rng.randf() < 0.5 else CityChunk.ROAD_W - 95.0)
			var by := base.y + CityChunk.ROAD_W + rng.randf_range(160.0, 520.0)
			pool_manager.spawn_barrier(Vector2(bx, by), PI * 0.5)


func _spawn_cash_line(start_pos: Vector2, dir: Vector2, count: int) -> void:
	for i in range(count):
		pool_manager.spawn_pickup(start_pos + dir * float(i) * 76.0, "cash", 100, player_ref)


func spawn_roadblock_ahead(player_pos: Vector2, player_dir: Vector2) -> void:
	if pool_manager == null:
		return
	# Snap roadblock onto the nearest road segment ~620px ahead of player
	var ahead := player_pos + player_dir.normalized() * 620.0
	var perp := Vector2(-player_dir.y, player_dir.x).normalized()
	var rot := perp.angle()
	pool_manager.spawn_barrier(ahead - perp * 52.0, rot)
	pool_manager.spawn_barrier(ahead + perp * 52.0, rot)
