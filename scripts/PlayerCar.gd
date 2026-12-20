class_name PlayerCar
extends CharacterBody2D

## Fast, buttery arcade drift controller with auto-acceleration, Nitro Boost,
## persistent tire skid marks, drift smoke, cyan Nitro flames, and Busted detection.

signal drift_banked(points: int, combo: int)
signal nitro_activated
signal damaged(hp_ratio: float)
signal barrier_crushed(pos: Vector2)
signal busted(reason: String)

var vdata: Dictionary = VehicleData.PLAYER_VEHICLES[0]
var pool_manager: PoolManager
var active: bool = false # True during PLAYING, false during LOBBY / BUSTED
var demo_cruise: bool = true # Gentle autonomous cruise in lobby

# Live state read by HUD & Camera
var hp: float = 100.0
var max_hp: float = 100.0
var nitro: float = 65.0 # Start with nitro mostly ready for instant fun!
var nitro_active: bool = false
var is_drifting: bool = false
var drift_intensity: float = 0.0
var live_drift_score: float = 0.0
var combo: int = 1
var combo_timer: float = 0.0
var bust_progress: float = 0.0
var distance_traveled: float = 0.0
var current_mph: int = 0
var current_gear: int = 1

# Mobile touch inputs (driven by GameHUD)
var touch_steer: float = 0.0
var touch_nitro: bool = false

var _steer_input: float = 0.0
var _steer_visual: float = 0.0
var _drift_bank_cooldown: float = 0.0
var _skid_left_idx: int = -1
var _skid_right_idx: int = -1
var _hit_invuln: float = 0.0
var _closest_cop_dist: float = 9999.0

var _col: CollisionShape2D
var _headlight_l: Sprite2D
var _headlight_r: Sprite2D
var _smoke_l: CPUParticles2D
var _smoke_r: CPUParticles2D
var _nitro_l: CPUParticles2D
var _nitro_r: CPUParticles2D
var _nitro_sparks: CPUParticles2D


func _ready() -> void:
	collision_layer = 2 # Layer 2: Player
	collision_mask = 1 | 4 | 8 # World | Police | Barriers
	z_index = 10

	_col = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(54, 28)
	_col.shape = shape
	add_child(_col)

	_setup_lights_and_particles()
	apply_vehicle(SaveManager.get_active_vehicle_id())


func _setup_lights_and_particles() -> void:
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_headlight_l = Sprite2D.new()
	_headlight_l.texture = ProceduralArt.headlight_tex
	_headlight_l.material = add_mat
	_headlight_l.centered = false
	_headlight_l.position = Vector2(24, -48)
	_headlight_l.modulate = Color(1.0, 0.96, 0.75, 0.72)
	_headlight_l.z_index = -1
	add_child(_headlight_l)

	_headlight_r = Sprite2D.new()
	_headlight_r.texture = ProceduralArt.headlight_tex
	_headlight_r.material = add_mat
	_headlight_r.centered = false
	_headlight_r.position = Vector2(24, -36)
	_headlight_r.modulate = Color(1.0, 0.96, 0.75, 0.72)
	_headlight_r.z_index = -1
	add_child(_headlight_r)

	# White tire drift smoke (left & right rear wheels)
	_smoke_l = _make_smoke_emitter(Vector2(-22, -13))
	_smoke_r = _make_smoke_emitter(Vector2(-22, 13))
	add_child(_smoke_l)
	add_child(_smoke_r)

	# Electric cyan Nitro twin exhaust flames
	_nitro_l = _make_nitro_emitter(Vector2(-32, -8))
	_nitro_r = _make_nitro_emitter(Vector2(-32, 8))
	add_child(_nitro_l)
	add_child(_nitro_r)

	# Electric cyan drift/nitro sparks
	_nitro_sparks = CPUParticles2D.new()
	_nitro_sparks.position = Vector2(-24, 0)
	_nitro_sparks.emitting = false
	_nitro_sparks.amount = 18
	_nitro_sparks.lifetime = 0.28
	_nitro_sparks.direction = Vector2(-1, 0)
	_nitro_sparks.spread = 48.0
	_nitro_sparks.initial_velocity_min = 140.0
	_nitro_sparks.initial_velocity_max = 280.0
	_nitro_sparks.gravity = Vector2.ZERO
	_nitro_sparks.scale_amount_min = 0.45
	_nitro_sparks.scale_amount_max = 0.95
	_nitro_sparks.texture = ProceduralArt.spark_tex
	_nitro_sparks.color = Color("#00f5ff")
	_nitro_sparks.material = add_mat
	_nitro_sparks.z_index = 12
	add_child(_nitro_sparks)


func _make_smoke_emitter(offset: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = offset
	p.emitting = false
	p.amount = 18
	p.lifetime = 0.42
	p.local_coords = false
	p.direction = Vector2(-1, 0)
	p.spread = 35.0
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 65.0
	p.gravity = Vector2.ZERO
	p.scale_amount_min = 0.45
	p.scale_amount_max = 1.25
	p.texture = ProceduralArt.smoke_tex
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.95, 0.97, 1.0, 0.65), Color(0.85, 0.88, 0.92, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	p.color_ramp = g
	p.z_index = -1
	return p


func _make_nitro_emitter(offset: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = offset
	p.emitting = false
	p.amount = 24
	p.lifetime = 0.18
	p.local_coords = false
	p.direction = Vector2(-1, 0)
	p.spread = 14.0
	p.initial_velocity_min = 180.0
	p.initial_velocity_max = 320.0
	p.gravity = Vector2.ZERO
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.15
	p.texture = ProceduralArt.glow_tex
	var g := Gradient.new()
	g.colors = PackedColorArray([Color("#ffffff"), Color("#00f5ff"), Color("#0077ff"), Color(0, 0.4, 1.0, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	p.color_ramp = g
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	p.z_index = 9
	return p


func apply_vehicle(vehicle_id: String) -> void:
	vdata = VehicleData.get_vehicle(vehicle_id)
	max_hp = float(vdata["max_hp"])
	hp = max_hp
	var sz: Vector2 = vdata["size"]
	if _col and _col.shape is RectangleShape2D:
		(_col.shape as RectangleShape2D).size = sz * Vector2(0.92, 0.88)
	queue_redraw()


func reset_for_run(start_pos: Vector2, vehicle_id: String) -> void:
	apply_vehicle(vehicle_id)
	global_position = start_pos
	rotation = 0.0
	# Instant launch speed so full-speed chase begins within <2s!
	velocity = Vector2(360.0, 0.0)
	hp = max_hp
	nitro = 75.0
	nitro_active = false
	is_drifting = false
	drift_intensity = 0.0
	live_drift_score = 0.0
	combo = 1
	combo_timer = 0.0
	bust_progress = 0.0
	distance_traveled = 0.0
	_hit_invuln = 0.0
	_end_skids()
	active = true
	demo_cruise = false
	queue_redraw()


func set_lobby_mode(pos: Vector2, vehicle_id: String) -> void:
	apply_vehicle(vehicle_id)
	global_position = pos
	rotation = 0.0
	velocity = Vector2(210.0, 0.0)
	nitro_active = false
	is_drifting = false
	bust_progress = 0.0
	_end_skids()
	_smoke_l.emitting = false
	_smoke_r.emitting = false
	_nitro_l.emitting = false
	_nitro_r.emitting = false
	_nitro_sparks.emitting = false
	active = false
	demo_cruise = true
	queue_redraw()


func get_hp_ratio() -> float:
	return clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)


func repair(amount: float) -> void:
	hp = minf(max_hp, hp + amount)
	damaged.emit(get_hp_ratio())


func set_closest_cop_distance(dist: float) -> void:
	_closest_cop_dist = dist


func _physics_process(delta: float) -> void:
	if demo_cruise:
		# Smooth straight cruise along the boulevard for the live Lobby camera
		velocity = Vector2.RIGHT.rotated(rotation) * 240.0
		move_and_slide()
		current_mph = 64
		current_gear = 2
		return

	if not active:
		_smoke_l.emitting = false
		_smoke_r.emitting = false
		_nitro_l.emitting = false
		_nitro_r.emitting = false
		_nitro_sparks.emitting = false
		return

	_hit_invuln = maxf(0.0, _hit_invuln - delta)

	# 1. Read keyboard + touch steering & Nitro
	var kb_steer := Input.get_axis("steer_left", "steer_right")
	_steer_input = clampf(kb_steer + touch_steer, -1.0, 1.0)
	_steer_visual = lerpf(_steer_visual, _steer_input, delta * 14.0)

	var want_nitro := Input.is_action_pressed("nitro") or touch_nitro
	if want_nitro and not nitro_active and nitro >= 22.0:
		nitro_active = true
		AudioManager.play_nitro()
		nitro_activated.emit()
	elif nitro_active and (not want_nitro or nitro <= 0.0):
		nitro_active = false

	if nitro_active:
		nitro = maxf(0.0, nitro - 34.0 * delta)
	else:
		# Passive slight recharge so player is never stuck dry
		nitro = minf(100.0, nitro + 4.5 * delta)

	# 2. Arcade Drift Physics (forward + lateral velocity decomposition)
	var forward := Vector2.RIGHT.rotated(rotation)
	var right := Vector2.DOWN.rotated(rotation)
	var fwd_speed := velocity.dot(forward)
	var lat_speed := velocity.dot(right)

	var target_max := float(vdata["nitro_speed"]) if nitro_active else float(vdata["max_speed"])
	var accel := float(vdata["accel"]) * (1.65 if nitro_active else 1.0)

	# Auto-accelerate forward
	fwd_speed = move_toward(fwd_speed, target_max, accel * delta)

	# Steering angular velocity scales smoothly with speed
	var speed_factor := clampf(velocity.length() / 220.0, 0.35, 1.0)
	var turn_rate := float(vdata["turn_rate"]) * (1.12 if absf(lat_speed) > 120.0 else 1.0)
	rotation += _steer_input * turn_rate * speed_factor * delta

	# Re-project velocity onto new facing vector
	forward = Vector2.RIGHT.rotated(rotation)
	right = Vector2.DOWN.rotated(rotation)
	fwd_speed = velocity.dot(forward)
	lat_speed = velocity.dot(right)

	# Re-apply auto-acceleration along new forward
	fwd_speed = move_toward(fwd_speed, target_max, accel * delta)

	# Lateral grip: looser while actively steering at speed for buttery sideways drifts!
	var steering_hard := absf(_steer_input) > 0.15 and fwd_speed > 260.0
	var grip := float(vdata["drift_grip"]) if steering_hard else float(vdata["normal_grip"])
	lat_speed = lerpf(lat_speed, 0.0, clampf(grip * delta, 0.0, 1.0))

	velocity = forward * fwd_speed + right * lat_speed

	# Cap absolute speed
	var spd := velocity.length()
	if spd > target_max * 1.08:
		velocity = velocity.normalized() * (target_max * 1.08)
		spd = velocity.length()

	var prev_pos := global_position
	move_and_slide()
	distance_traveled += global_position.distance_to(prev_pos) / 22.0 # meters

	# 3. Handle Collisions (Barriers, Police, Buildings)
	_process_collisions()

	# 4. Drift Detection, Nitro Charge, Combo & Skid Marks
	var slip := absf(lat_speed)
	is_drifting = spd > 220.0 and slip > 105.0
	drift_intensity = clampf((slip - 90.0) / 220.0, 0.0, 1.0) if is_drifting else 0.0

	if is_drifting:
		var drift_mult := float(vdata.get("drift_bonus", 1.0))
		live_drift_score += (slip * 0.55 + spd * 0.14) * drift_mult * delta
		nitro = minf(100.0, nitro + (18.0 + drift_intensity * 20.0) * delta)
		combo_timer = 3.6
		_drift_bank_cooldown += delta
		# Escalate combo smoothly up to x10
		var target_combo := clampi(1 + int(live_drift_score / 220.0), combo, 10)
		if target_combo > combo:
			combo = target_combo
		_update_skids(true)
	else:
		_update_skids(false)
		if live_drift_score >= 45.0:
			var banked := int(live_drift_score)
			live_drift_score = 0.0
			_drift_bank_cooldown = 0.0
			drift_banked.emit(banked, combo)
		else:
			live_drift_score = maxf(0.0, live_drift_score - 120.0 * delta)

		if combo > 1:
			combo_timer -= delta
			if combo_timer <= 0.0:
				combo = 1

	# 5. Particle VFX
	_smoke_l.emitting = is_drifting
	_smoke_r.emitting = is_drifting
	_nitro_l.emitting = nitro_active
	_nitro_r.emitting = nitro_active
	_nitro_sparks.emitting = nitro_active or (is_drifting and drift_intensity > 0.65)

	# 6. Speedometer & Gear
	current_mph = int(roundf(spd * 0.255))
	if current_mph < 45:
		current_gear = 1
	elif current_mph < 85:
		current_gear = 2
	elif current_mph < 125:
		current_gear = 3
	elif current_mph < 165:
		current_gear = 4
	elif current_mph < 205:
		current_gear = 5
	else:
		current_gear = 6

	# 7. Busted Check (Pinned by police at low speed)
	if spd < 125.0 and _closest_cop_dist < 125.0:
		bust_progress = minf(1.0, bust_progress + delta / 2.4)
		if bust_progress >= 1.0:
			_trigger_busted("PINNED BY POLICE!")
	else:
		bust_progress = maxf(0.0, bust_progress - delta * 1.6)

	queue_redraw()


func _process_collisions() -> void:
	var count := get_slide_collision_count()
	if count == 0:
		return

	var crushes: bool = bool(vdata.get("crushes_barriers", false))
	var ram_mult: float = float(vdata.get("ram_damage_mult", 1.0))

	for i in range(count):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		var hit_pos := col.get_position()

		if collider is Barrier:
			var b := collider as Barrier
			if crushes or nitro_active:
				b.smash(true)
				barrier_crushed.emit(hit_pos)
				if pool_manager:
					pool_manager.spawn_sparks(hit_pos, Color("#d4dde8"), 18)
				AudioManager.play_crash(0.85)
			else:
				var destroyed := b.take_hit(velocity.length() > 380.0, true)
				if destroyed:
					barrier_crushed.emit(hit_pos)
				velocity = velocity.bounce(col.get_normal()) * 0.68
				if pool_manager:
					pool_manager.spawn_sparks(hit_pos, Color("#ffbe0b"), 14)
				AudioManager.play_crash(0.7)
				_take_damage(8.0)

		elif collider is PoliceCar:
			var cop := collider as PoliceCar
			var rel_speed := (velocity - cop.velocity).length()
			var push_dir := (cop.global_position - global_position).normalized()
			var player_mass := float(vdata["mass"])
			# Shunt police car hard when boosting or heavy vehicle
			var shunt_force := (460.0 if nitro_active else 240.0) * (player_mass / maxf(0.8, cop.mass))
			cop.apply_impact(push_dir * shunt_force, (rel_speed * 0.075 + (45.0 if nitro_active else 14.0)) * ram_mult, true)
			if pool_manager:
				pool_manager.spawn_sparks(hit_pos, Color("#ffae00"), 18)
			AudioManager.play_crash(clampf(rel_speed / 500.0, 0.35, 1.0))
			if not nitro_active:
				var dmg := clampf(rel_speed * 0.022 * (cop.mass / player_mass), 5.0, 18.0)
				_take_damage(dmg)
				velocity = velocity.slide(col.get_normal()) * 0.88

		else:
			# Building / World wall: smooth curb scrape with sparks so player never dead-stops
			if velocity.length() > 180.0:
				if pool_manager and randf() < 0.45:
					pool_manager.spawn_sparks(hit_pos, Color("#ffcf40"), 8)
				if _hit_invuln <= 0.0:
					AudioManager.play_crash(0.45)
					_take_damage(5.0)
			velocity = velocity.slide(col.get_normal()) * 0.94


func _take_damage(amount: float) -> void:
	if _hit_invuln > 0.0 or not active:
		return
	_hit_invuln = 0.32
	hp = maxf(0.0, hp - amount)
	damaged.emit(get_hp_ratio())
	if hp <= 0.0:
		_trigger_busted("VEHICLE WRECKED!")


func _trigger_busted(reason: String) -> void:
	if not active:
		return
	active = false
	nitro_active = false
	_end_skids()
	if pool_manager:
		pool_manager.spawn_explosion(global_position)
	busted.emit(reason)


func _update_skids(emitting: bool) -> void:
	if pool_manager == null:
		return
	var rear_l := to_global(Vector2(-20, -12))
	var rear_r := to_global(Vector2(-20, 12))
	if emitting:
		if _skid_left_idx == -1:
			_skid_left_idx = pool_manager.start_skid_line(rear_l)
			_skid_right_idx = pool_manager.start_skid_line(rear_r)
		else:
			pool_manager.append_skid_point(_skid_left_idx, rear_l)
			pool_manager.append_skid_point(_skid_right_idx, rear_r)
	else:
		_end_skids()


func _end_skids() -> void:
	if pool_manager == null:
		return
	if _skid_left_idx != -1:
		pool_manager.finish_skid_line(_skid_left_idx)
		_skid_left_idx = -1
	if _skid_right_idx != -1:
		pool_manager.finish_skid_line(_skid_right_idx)
		_skid_right_idx = -1


func _draw() -> void:
	ProceduralArt.draw_player_vehicle(self, vdata, _steer_visual, nitro_active)
	# Pulsing red BUSTED proximity ring when boxed in
	if bust_progress > 0.05:
		draw_arc(Vector2.ZERO, 44.0, -PI * 0.5, -PI * 0.5 + TAU * bust_progress, 32, Color("#ff2a3c"), 5.0, true)
		draw_arc(Vector2.ZERO, 44.0, 0.0, TAU, 32, Color(1, 0.2, 0.25, 0.25), 5.0, true)
