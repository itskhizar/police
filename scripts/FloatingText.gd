class_name FloatingText
extends Node2D

## Pooled floating world-space popup (+840 DRIFT!, POLICE WRECKED!, +$500, etc.)

var active: bool = false
var _label: Label
var _timer: float = 0.0
var _duration: float = 0.95
var _vel: Vector2 = Vector2(0, -75)


func _ready() -> void:
	z_index = 40
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_constant_override("outline_size", 6)
	_label.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.09, 0.95))
	add_child(_label)
	visible = false


func show_popup(pos: Vector2, text: String, color: Color = Color("#ffde59"), font_size: int = 24, duration: float = 0.95) -> void:
	global_position = pos
	_label.text = text
	_label.add_theme_color_override("font_color", color)
	_label.add_theme_font_size_override("font_size", font_size)
	_label.position = Vector2(-120, -20)
	_label.size = Vector2(240, 40)
	_duration = duration
	_timer = 0.0
	_vel = Vector2(randf_range(-18, 18), -88.0)
	scale = Vector2(0.55, 0.55)
	modulate = Color(1, 1, 1, 1)
	active = true
	visible = true


func _process(delta: float) -> void:
	if not active:
		return
	_timer += delta
	if _timer >= _duration:
		active = false
		visible = false
		return
	var t := _timer / _duration
	global_position += _vel * delta
	_vel *= pow(0.18, delta)
	# Punchy pop-in then steady
	var s := 1.18 if t < 0.16 else lerpf(1.18, 1.0, minf((t - 0.16) * 4.0, 1.0))
	scale = Vector2(s, s)
	if t > 0.65:
		modulate.a = clampf(1.0 - (t - 0.65) / 0.35, 0.0, 1.0)
