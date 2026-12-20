class_name Pickup
extends Area2D

## Pooled Cash stack or Repair wrench pickup with smooth magnetic pull toward the player.

signal collected(pickup: Pickup, kind: String, value: int)

var kind: String = "cash" # "cash" or "repair"
var value: int = 100
var active: bool = false
var _pulse: float = 0.0
var _col: CollisionShape2D
var _target_player: Node2D = null


func _ready() -> void:
	collision_layer = 16 # Layer 5: Pickups
	collision_mask = 2   # Layer 2: Player
	monitoring = false
	monitorable = false
	_col = CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 28.0
	_col.shape = shape
	add_child(_col)
	z_index = 3
	body_entered.connect(_on_body_entered)


func spawn(pos: Vector2, pickup_kind: String, pickup_value: int, player_ref: Node2D) -> void:
	global_position = pos
	kind = pickup_kind
	value = pickup_value
	_target_player = player_ref
	_pulse = randf() * TAU
	active = true
	visible = true
	set_deferred("monitoring", true)
	queue_redraw()


func deactivate() -> void:
	active = false
	visible = false
	set_deferred("monitoring", false)


func _process(delta: float) -> void:
	if not active:
		return
	_pulse += delta
	# Gentle magnetic pull when player drifts nearby
	if is_instance_valid(_target_player):
		var to_p := _target_player.global_position - global_position
		var dist := to_p.length()
		if dist < 135.0 and dist > 4.0:
			global_position += to_p.normalized() * (420.0 * delta)
	queue_redraw()


func _on_body_entered(_body: Node2D) -> void:
	if not active:
		return
	deactivate()
	collected.emit(self, kind, value)


func _draw() -> void:
	if not active:
		return
	if kind == "repair":
		ProceduralArt.draw_repair_wrench(self, _pulse)
	else:
		ProceduralArt.draw_cash_stack(self, _pulse)
