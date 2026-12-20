class_name HelicopterSpotlight
extends Node2D

## Sweeping circular Helicopter Spotlight beam with rotating rotor shadow
## cast across the city streets at 3+ Wanted Stars (matching the reference visual).

var active: bool = false
var target_player: Node2D
var _sweep_time: float = 0.0
var _rotor_angle: float = 0.0
var _beam_pos: Vector2 = Vector2.ZERO
var _alpha: float = 0.0


func _ready() -> void:
	z_index = 25
	visible = false


func set_active(enabled: bool) -> void:
	active = enabled
	if enabled and is_instance_valid(target_player):
		_beam_pos = target_player.global_position + Vector2(220, -180)
		visible = true


func _process(delta: float) -> void:
	if active:
		_alpha = minf(1.0, _alpha + delta * 1.4)
		visible = true
	else:
		_alpha = maxf(0.0, _alpha - delta * 2.0)
		if _alpha <= 0.01:
			visible = false
			return

	_sweep_time += delta
	_rotor_angle += delta * 11.5

	if is_instance_valid(target_player):
		# Sweep smoothly in a figure-8 search pattern around the player
		var offset := Vector2(sin(_sweep_time * 1.25) * 180.0, cos(_sweep_time * 0.85) * 145.0)
		var desired := target_player.global_position + offset
		_beam_pos = _beam_pos.lerp(desired, clampf(delta * 2.4, 0.0, 1.0))

	global_position = _beam_pos
	queue_redraw()


func _draw() -> void:
	if _alpha <= 0.01:
		return

	var radius := 152.0
	# Outer soft warm spotlight halo
	if ProceduralArt.glow_tex:
		draw_texture_rect(
			ProceduralArt.glow_tex,
			Rect2(-radius * 1.35, -radius * 1.35, radius * 2.7, radius * 2.7),
			false,
			Color(1.0, 0.94, 0.68, 0.34 * _alpha)
		)

	# Crisp inner spotlight circle
	draw_circle(Vector2.ZERO, radius, Color(1.0, 0.96, 0.78, 0.24 * _alpha))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(1.0, 0.98, 0.85, 0.32 * _alpha), 3.0, true)

	# Rotating Helicopter Silhouette + Spinning Rotor Shadow cast inside the spotlight!
	var shadow_col := Color(0.06, 0.08, 0.12, 0.36 * _alpha)
	# Fuselage shadow
	draw_set_transform(Vector2(6, 4), 0.35, Vector2.ONE)
	draw_rect(Rect2(-14, -28, 28, 46), shadow_col, true)
	draw_rect(Rect2(-4, 16, 8, 42), shadow_col, true) # Tail boom
	draw_rect(Rect2(-16, 52, 32, 7), shadow_col, true) # Tail fin
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 4-blade spinning main rotor shadow
	for i in range(4):
		var a := _rotor_angle + float(i) * (PI * 0.5)
		var dir := Vector2(cos(a), sin(a))
		draw_line(Vector2.ZERO, dir * (radius * 0.88), shadow_col, 11.0, true)
	draw_circle(Vector2.ZERO, 12.0, shadow_col)
