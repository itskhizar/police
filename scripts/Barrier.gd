class_name Barrier
extends StaticBody2D

## Concrete jersey barrier. Can be smashed by Monster Truck / Tank without slowing down,
## or shattered by high-speed impacts & police collisions.

signal shattered(pos: Vector2, by_player: bool)

const LENGTH := 82.0
const WIDTH := 20.0

var active: bool = true
var damaged: bool = false
var _col: CollisionShape2D


func _ready() -> void:
	collision_layer = 8 # Layer 4: Barriers
	collision_mask = 0
	_col = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(LENGTH, WIDTH)
	_col.shape = shape
	add_child(_col)
	z_index = 2


func setup(pos: Vector2, rot: float) -> void:
	global_position = pos
	rotation = rot
	active = true
	damaged = false
	visible = true
	if _col:
		_col.set_deferred("disabled", false)
	queue_redraw()


func smash(by_player: bool = true) -> void:
	if not active:
		return
	active = false
	visible = false
	if _col:
		_col.set_deferred("disabled", true)
	shattered.emit(global_position, by_player)


func take_hit(heavy: bool, by_player: bool) -> bool:
	if not active:
		return false
	if heavy or damaged:
		smash(by_player)
		return true
	damaged = true
	queue_redraw()
	return false


func _draw() -> void:
	if not active:
		return
	ProceduralArt.draw_barrier(self, LENGTH, WIDTH, damaged)
