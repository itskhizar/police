class_name PoolManager
extends Node2D

## Object pool manager for locked 60 FPS Web performance:
## Pools Skid Mark Line2Ds, CPUParticles2D bursts, FloatingText popups, Pickups, and Barriers.

const SKID_POOL_SIZE := 44
const SPARK_POOL_SIZE := 18
const EXPLOSION_POOL_SIZE := 12
const TEXT_POOL_SIZE := 24
const PICKUP_POOL_SIZE := 42
const BARRIER_POOL_SIZE := 36

var _skid_lines: Array[Dictionary] = []
var _skid_idx: int = 0

var _spark_bursts: Array[CPUParticles2D] = []
var _spark_idx: int = 0

var _explosion_bursts: Array[CPUParticles2D] = []
var _explosion_idx: int = 0

var _texts: Array[FloatingText] = []
var _text_idx: int = 0

var pickups: Array[Pickup] = []
var barriers: Array[Barrier] = []


func _ready() -> void:
	_init_skids()
	_init_particles()
	_init_texts()
	_init_pickups()
	_init_barriers()


func _init_skids() -> void:
	for _i in range(SKID_POOL_SIZE):
		var line := Line2D.new()
		line.width = 5.5
		line.default_color = Color(0.05, 0.06, 0.07, 0.62)
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.z_index = -2
		line.visible = false
		add_child(line)
		_skid_lines.append({"line": line, "age": 0.0, "active": false, "fading": false})


func _init_particles() -> void:
	for _i in range(SPARK_POOL_SIZE):
		var p := CPUParticles2D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.92
		p.amount = 16
		p.lifetime = 0.42
		p.spread = 180.0
		p.initial_velocity_min = 120.0
		p.initial_velocity_max = 320.0
		p.damping_min = 240.0
		p.damping_max = 380.0
		p.gravity = Vector2.ZERO
		p.scale_amount_min = 0.45
		p.scale_amount_max = 1.0
		p.texture = ProceduralArt.spark_tex
		p.z_index = 18
		add_child(p)
		_spark_bursts.append(p)

	for _i in range(EXPLOSION_POOL_SIZE):
		var e := CPUParticles2D.new()
		e.emitting = false
		e.one_shot = true
		e.explosiveness = 0.95
		e.amount = 26
		e.lifetime = 0.68
		e.spread = 180.0
		e.initial_velocity_min = 90.0
		e.initial_velocity_max = 360.0
		e.damping_min = 180.0
		e.damping_max = 300.0
		e.gravity = Vector2.ZERO
		e.scale_amount_min = 0.6
		e.scale_amount_max = 1.8
		e.texture = ProceduralArt.smoke_tex
		var grad := Gradient.new()
		grad.colors = PackedColorArray([
			Color("#fff3b0"),
			Color("#ff7b00"),
			Color("#e63946"),
			Color(0.18, 0.18, 0.2, 0.0),
		])
		grad.offsets = PackedFloat32Array([0.0, 0.25, 0.55, 1.0])
		e.color_ramp = grad
		e.z_index = 20
		add_child(e)
		_explosion_bursts.append(e)


func _init_texts() -> void:
	for _i in range(TEXT_POOL_SIZE):
		var ft := FloatingText.new()
		add_child(ft)
		_texts.append(ft)


func _init_pickups() -> void:
	for _i in range(PICKUP_POOL_SIZE):
		var pk := Pickup.new()
		add_child(pk)
		pickups.append(pk)


func _init_barriers() -> void:
	for _i in range(BARRIER_POOL_SIZE):
		var b := Barrier.new()
		b.active = false
		b.visible = false
		add_child(b)
		barriers.append(b)


func _process(delta: float) -> void:
	for entry in _skid_lines:
		if entry["fading"]:
			entry["age"] += delta
			var line: Line2D = entry["line"]
			var a := clampf(0.62 * (1.0 - entry["age"] / 5.5), 0.0, 0.62)
			line.default_color.a = a
			if entry["age"] >= 5.5:
				entry["fading"] = false
				entry["active"] = false
				line.visible = false
				line.clear_points()


func start_skid_line(start_pos: Vector2) -> int:
	var idx := _skid_idx
	_skid_idx = (_skid_idx + 1) % SKID_POOL_SIZE
	var entry := _skid_lines[idx]
	var line: Line2D = entry["line"]
	line.clear_points()
	line.add_point(start_pos)
	line.default_color = Color(0.05, 0.06, 0.07, 0.62)
	line.visible = true
	entry["age"] = 0.0
	entry["active"] = true
	entry["fading"] = false
	return idx


func append_skid_point(idx: int, pos: Vector2) -> void:
	if idx < 0 or idx >= SKID_POOL_SIZE:
		return
	var entry := _skid_lines[idx]
	if not entry["active"]:
		return
	var line: Line2D = entry["line"]
	if line.get_point_count() > 0:
		var last := line.get_point_position(line.get_point_count() - 1)
		if last.distance_squared_to(pos) < 64.0:
			return
	line.add_point(pos)
	if line.get_point_count() > 55:
		line.remove_point(0)


func finish_skid_line(idx: int) -> void:
	if idx < 0 or idx >= SKID_POOL_SIZE:
		return
	_skid_lines[idx]["fading"] = true
	_skid_lines[idx]["age"] = 0.0


func clear_all_skids() -> void:
	for entry in _skid_lines:
		entry["active"] = false
		entry["fading"] = false
		entry["age"] = 0.0
		var line: Line2D = entry["line"]
		line.clear_points()
		line.visible = false


func spawn_sparks(pos: Vector2, color: Color = Color("#ffbe0b"), count: int = 16) -> void:
	var p := _spark_bursts[_spark_idx]
	_spark_idx = (_spark_idx + 1) % SPARK_POOL_SIZE
	p.global_position = pos
	p.color = color
	p.amount = count
	p.restart()
	p.emitting = true


func spawn_explosion(pos: Vector2) -> void:
	var e := _explosion_bursts[_explosion_idx]
	_explosion_idx = (_explosion_idx + 1) % EXPLOSION_POOL_SIZE
	e.global_position = pos
	e.restart()
	e.emitting = true
	spawn_sparks(pos, Color("#ffdd55"), 20)


func spawn_floating_text(pos: Vector2, text: String, color: Color = Color("#ffde59"), font_size: int = 24, duration: float = 0.95) -> void:
	var ft := _texts[_text_idx]
	_text_idx = (_text_idx + 1) % TEXT_POOL_SIZE
	ft.show_popup(pos, text, color, font_size, duration)


func spawn_pickup(pos: Vector2, kind: String, value: int, player_ref: Node2D) -> Pickup:
	for pk in pickups:
		if not pk.active:
			pk.spawn(pos, kind, value, player_ref)
			return pk
	return null


func spawn_barrier(pos: Vector2, rot: float) -> Barrier:
	for b in barriers:
		if not b.active:
			b.setup(pos, rot)
			return b
	return null


func clear_world_objects() -> void:
	clear_all_skids()
	for pk in pickups:
		pk.deactivate()
	for b in barriers:
		b.active = false
		b.visible = false
	for ft in _texts:
		ft.active = false
		ft.visible = false
