class_name PoliceCar
extends CharacterBody2D

## Pooled AI Pursuit Vehicle (Patrol, Interceptor, SWAT Van, Military Jeep).
## Features predictive pursuit steering, flanking offset, flashing red/blue siren halos,
## and high-impact wreck physics when slamming into other cops, barriers, or buildings.

signal wrecked(pos: Vector2, cash_reward: int, police_name: String)

var active: bool = false
var unit_type: String = "patrol"
var hp: float = 55.0
var max_hp: float = 55.0
var mass: float = 1.0
var max_speed: float = 575.0
var accel: float = 620.0
var turn_rate: float = 3.6
var wreck_cash: int = 250

var target_player: PlayerCar
var pool_manager: PoolManager

var _siren_phase: float = 0.0
var _flank_offset: Vector2 = Vector2.ZERO
var _flank_timer: float = 0.0
var _impact_stun: float = 0.0
var _col: CollisionShape2D
var _siren_red: Sprite2D
var _siren_blue: Sprite2D
var _headlight: Sprite2D


func _ready() -> void:
	collision_layer = 4 # Layer 3: Police
	collision_mask = 1 | 2 | 4 | 8 # World | Player | Police | Barriers
	z_index = 9

	_col = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(56, 28)
	_col.shape = shape
	add_child(_col)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_headlight = Sprite2D.new()
	_headlight.texture = ProceduralArt.headlight_tex
	_headlight.material = add_mat
	_headlight.centered = false
	_headlight.position = Vector2(22, -40)
	_headlight.modulate = Color(1.0, 0.96, 0.8, 0.55)
	_headlight.z_index = -1
	add_child(_headlight)

	_siren_red = Sprite2D.new()
	_siren_red.texture = ProceduralArt.glow_tex
	_siren_red.material = add_mat
	_siren_red.position = Vector2(0, -10)
	_siren_red.scale = Vector2(1.45, 1.45)
	_siren_red.modulate = Color(1.0, 0.14, 0.22, 0.72)
	_siren_red.z_index = 12
	add_child(_siren_red)

	_siren_blue = Sprite2D.new()
	_siren_blue.texture = ProceduralArt.glow_tex
	_siren_blue.material = add_mat
	_siren_blue.position = Vector2(0, 10)
	_siren_blue.scale = Vector2(1.45, 1.45)
	_siren_blue.modulate = Color(0.16, 0.62, 1.0, 0.72)
	_siren_blue.z_index = 12
	add_child(_siren_blue)

	deactivate()


func spawn(pos: Vector2, rot: float, type_id: String, player_ref: PlayerCar, pool_ref: PoolManager) -> void:
	unit_type = type_id
	target_player = player_ref
	pool_manager = pool_ref

	var pdata: Dictionary = VehicleData.POLICE_TYPES.get(type_id, VehicleData.POLICE_TYPES["patrol"])
	max_speed = float(pdata["max_speed"])
	accel = float(pdata["accel"])
	turn_rate = float(pdata["turn_rate"])
	max_hp = float(pdata["hp"])
	hp = max_hp
	mass = float(pdata["mass"])
	wreck_cash = int(pdata["wreck_cash"])

	var sz: Vector2 = pdata["size"]
	if _col and _col.shape is RectangleShape2D:
		(_col.shape as RectangleShape2D).size = sz * Vector2(0.9, 0.86)

	global_position = pos
	rotation = rot
	velocity = Vector2.RIGHT.rotated(rot) * (max_speed * 0.65)
	_siren_phase = randf() * TAU
	_impact_stun = 0.0
	_pick_flank()

	active = true
	visible = true
	if _col:
		_col.set_deferred("disabled", false)
	queue_redraw()


func deactivate() -> void:
	active = false
	visible = false
	velocity = Vector2.ZERO
	if _col:
		_col.set_deferred("disabled", true)


func _pick_flank() -> void:
	var angle := randf() * TAU
	var dist := randf_range(25.0, 95.0)
	_flank_offset = Vector2(cos(angle), sin(angle)) * dist
	_flank_timer = randf_range(1.6, 3.2)


func apply_impact(impulse: Vector2, damage: float, _from_player: bool) -> void:
	if not active:
		return
	velocity += impulse
	_impact_stun = maxf(_impact_stun, 0.25)
	hp -= damage
	if hp <= 0.0:
		_explode_wreck()
	else:
		queue_redraw()


func _explode_wreck() -> void:
	if not active:
		return
	var pos := global_position
	var pdata: Dictionary = VehicleData.POLICE_TYPES.get(unit_type, VehicleData.POLICE_TYPES["patrol"])
	var pname: String = pdata["name"]
	deactivate()
	if pool_manager:
		pool_manager.spawn_explosion(pos)
	AudioManager.play_wreck()
	wrecked.emit(pos, wreck_cash, pname)


func _physics_process(delta: float) -> void:
	if not active or not is_instance_valid(target_player):
		return

	_siren_phase += delta
	var flash_red := sin(_siren_phase * 14.0) >= 0.0
	_siren_red.visible = flash_red
	_siren_blue.visible = not flash_red

	_flank_timer -= delta
	if _flank_timer <= 0.0:
		_pick_flank()

	if _impact_stun > 0.0:
		_impact_stun -= delta
		velocity = velocity.lerp(Vector2.ZERO, delta * 1.8)
	else:
		# Predictive intercept aim point
		var to_player := target_player.global_position - global_position
		var dist := to_player.length()
		var lead_t := clampf(dist / 780.0, 0.0, 0.55)
		var aim_pos := target_player.global_position + target_player.velocity * lead_t
		if dist > 160.0:
			aim_pos += _flank_offset

		var desired_angle := (aim_pos - global_position).angle()
		var angle_diff := wrapf(desired_angle - rotation, -PI, PI)
		rotation += clampf(angle_diff, -turn_rate * delta, turn_rate * delta)

		# Arcade chase velocity with slight rubber-banding when far behind
		var forward := Vector2.RIGHT.rotated(rotation)
		var right := Vector2.DOWN.rotated(rotation)
		var catchup := 1.14 if dist > 560.0 else 1.0
		var fwd_spd := velocity.dot(forward)
		var lat_spd := velocity.dot(right)
		fwd_spd = move_toward(fwd_spd, max_speed * catchup, accel * delta)
		lat_spd = lerpf(lat_spd, 0.0, clampf(4.2 * delta, 0.0, 1.0))
		velocity = forward * fwd_spd + right * lat_spd

	move_and_slide()
	_process_collisions()
	queue_redraw()


func _process_collisions() -> void:
	var count := get_slide_collision_count()
	if count == 0:
		return

	for i in range(count):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		var hit_pos := col.get_position()

		if collider is PoliceCar:
			# Cops slamming into each other -> huge sparks & wreck damage!
			var other := collider as PoliceCar
			var rel := (velocity - other.velocity).length()
			if rel > 190.0:
				var dmg := rel * 0.12
				if pool_manager:
					pool_manager.spawn_sparks(hit_pos, Color("#ff7b00"), 16)
				AudioManager.play_crash(0.75)
				other.apply_impact((other.global_position - global_position).normalized() * 190.0, dmg, false)
				apply_impact(col.get_normal() * 190.0, dmg, false)
				if not active:
					return

		elif collider is Barrier:
			var b := collider as Barrier
			var spd := velocity.length()
			b.take_hit(spd > 320.0, false)
			if pool_manager:
				pool_manager.spawn_sparks(hit_pos, Color("#ffae00"), 14)
			AudioManager.play_crash(0.65)
			apply_impact(col.get_normal() * 210.0, 34.0, false)
			if not active:
				return

		elif not (collider is PlayerCar):
			# Building wall impact — high-speed slams wreck careless cops!
			var spd := velocity.length()
			if spd > 280.0:
				if pool_manager:
					pool_manager.spawn_sparks(hit_pos, Color("#ffae00"), 12)
				apply_impact(col.get_normal() * 160.0, spd * 0.085, false)
				if not active:
					return
			else:
				velocity = velocity.slide(col.get_normal()) * 0.85
				# Gently steer away from wall normal so cops don't get stuck
				var away := col.get_normal().angle()
				rotation = lerp_angle(rotation, away, 0.25)
				return


func _draw() -> void:
	if not active:
		return
	var dmg_ratio := 1.0 - clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	ProceduralArt.draw_police_vehicle(self, unit_type, _siren_phase, dmg_ratio)
