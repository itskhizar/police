class_name PoliceSpawner
extends Node2D

## Manages Wanted Star escalation (1–5 Stars), pooled PoliceCar spawning,
## Wreck Combos, and Star 5 roadblocks.

signal wanted_stars_changed(stars: int)
signal police_wrecked(pos: Vector2, total_cash: int, wreck_combo: int, unit_name: String)

const POOL_SIZE := 14

var police_pool: Array[PoliceCar] = []
var wanted_stars: int = 1
var wrecks_count: int = 0

var player_ref: PlayerCar
var pool_manager: PoolManager
var city_manager: CityManager

var _active: bool = false
var _elapsed: float = 0.0
var _spawn_timer: float = 0.0
var _roadblock_timer: float = 0.0
var _wreck_combo: int = 0
var _wreck_combo_timer: float = 0.0


func _ready() -> void:
	for _i in range(POOL_SIZE):
		var cop := PoliceCar.new()
		cop.wrecked.connect(_on_cop_wrecked)
		add_child(cop)
		police_pool.append(cop)


func start_chase() -> void:
	reset_all()
	_active = true
	wanted_stars = 1
	wanted_stars_changed.emit(1)
	# Spawn 2 initial patrol cars immediately so chase heats up within 2 seconds!
	_spawn_police_unit("patrol", true)
	_spawn_police_unit("patrol", false)
	_spawn_timer = 2.0
	_roadblock_timer = 8.0


func stop_chase() -> void:
	_active = false


func reset_all() -> void:
	_active = false
	_elapsed = 0.0
	wanted_stars = 1
	wrecks_count = 0
	_wreck_combo = 0
	_wreck_combo_timer = 0.0
	for cop in police_pool:
		cop.deactivate()


func get_active_police() -> Array[PoliceCar]:
	var res: Array[PoliceCar] = []
	for cop in police_pool:
		if cop.active:
			res.append(cop)
	return res


func get_closest_cop_distance(pos: Vector2) -> float:
	var best := 9999.0
	for cop in police_pool:
		if cop.active:
			var d := cop.global_position.distance_to(pos)
			if d < best:
				best = d
	return best


func _process(delta: float) -> void:
	if not _active or not is_instance_valid(player_ref):
		return

	_elapsed += delta

	if _wreck_combo > 0:
		_wreck_combo_timer -= delta
		if _wreck_combo_timer <= 0.0:
			_wreck_combo = 0

	# Escalate Wanted Stars (1 -> 5) based on survival time OR wrecks
	var new_stars := 1
	if _elapsed >= 95.0 or wrecks_count >= 14:
		new_stars = 5
	elif _elapsed >= 64.0 or wrecks_count >= 9:
		new_stars = 4
	elif _elapsed >= 36.0 or wrecks_count >= 5:
		new_stars = 3
	elif _elapsed >= 16.0 or wrecks_count >= 2:
		new_stars = 2

	if new_stars > wanted_stars:
		wanted_stars = new_stars
		wanted_stars_changed.emit(wanted_stars)
		AudioManager.play_star_up()
		if wanted_stars == 5:
			CrazyGamesSDK.happytime()

	# Recycle cops that fall too far behind
	var ppos := player_ref.global_position
	var active_count := 0
	for cop in police_pool:
		if cop.active:
			if cop.global_position.distance_to(ppos) > 1650.0:
				cop.deactivate()
			else:
				active_count += 1

	# Target police count by Wanted Star level
	var max_cops := 3
	match wanted_stars:
		1: max_cops = 3
		2: max_cops = 5
		3: max_cops = 7
		4: max_cops = 9
		5: max_cops = 11

	_spawn_timer -= delta
	if _spawn_timer <= 0.0 and active_count < max_cops:
		_spawn_police_unit(_pick_unit_type(), randf() < 0.45)
		_spawn_timer = lerpf(2.8, 1.35, float(wanted_stars - 1) / 4.0)

	# Star 5 Roadblocks ahead of the player
	if wanted_stars >= 5 and city_manager != null:
		_roadblock_timer -= delta
		if _roadblock_timer <= 0.0:
			_roadblock_timer = 9.5
			var pdir := player_ref.velocity.normalized() if player_ref.velocity.length() > 80.0 else Vector2.RIGHT.rotated(player_ref.rotation)
			city_manager.spawn_roadblock_ahead(ppos, pdir)


func _pick_unit_type() -> String:
	var r := randf()
	match wanted_stars:
		1, 2:
			return "patrol"
		3:
			return "interceptor" if r < 0.55 else "patrol"
		4:
			if r < 0.35:
				return "swat"
			elif r < 0.78:
				return "interceptor"
			return "patrol"
		_: # Star 5
			if r < 0.38:
				return "military"
			elif r < 0.68:
				return "swat"
			return "interceptor"


func _spawn_police_unit(type_id: String, behind_player: bool) -> void:
	if not is_instance_valid(player_ref):
		return
	var free_cop: PoliceCar = null
	for cop in police_pool:
		if not cop.active:
			free_cop = cop
			break
	if free_cop == null:
		return

	# Snap spawn onto a road lane just outside camera view (~760–940px away)
	var ppos := player_ref.global_position
	var pdir := Vector2.RIGHT.rotated(player_ref.rotation)
	var spawn_dir := -pdir if behind_player else pdir.rotated(randf_range(-0.9, 0.9))
	var raw_pos := ppos + spawn_dir * randf_range(760.0, 940.0)
	var road_pos := _snap_to_nearest_road(raw_pos)
	var face_angle := (ppos - road_pos).angle()
	free_cop.spawn(road_pos, face_angle, type_id, player_ref, pool_manager)


func _snap_to_nearest_road(pos: Vector2) -> Vector2:
	# Roads occupy [0..340] in every 1024x1024 chunk
	var cs := CityChunk.CHUNK_SIZE
	var rw := CityChunk.ROAD_W
	var rx := fposmod(pos.x, cs)
	var ry := fposmod(pos.y, cs)
	var base_x := floorf(pos.x / cs) * cs
	var base_y := floorf(pos.y / cs) * cs

	if rx <= rw or ry <= rw:
		return pos # Already on a road!

	# Snap to whichever road axis is closer
	var dist_x := minf(rx - rw, cs - rx)
	var dist_y := minf(ry - rw, cs - ry)
	if dist_x < dist_y:
		var snapped_x := base_x + rw * 0.5 if (rx - rw < cs - rx) else base_x + cs + rw * 0.5
		return Vector2(snapped_x, pos.y)
	else:
		var snapped_y := base_y + rw * 0.5 if (ry - rw < cs - ry) else base_y + cs + rw * 0.5
		return Vector2(pos.x, snapped_y)


func _on_cop_wrecked(pos: Vector2, base_cash: int, unit_name: String) -> void:
	wrecks_count += 1
	_wreck_combo += 1
	_wreck_combo_timer = 4.2
	var total_cash := base_cash * mini(_wreck_combo, 5)
	police_wrecked.emit(pos, total_cash, _wreck_combo, unit_name)
