extends CharacterBody2D

const SPEED := 155.0
const ACCEL := 1400.0
const DECEL := 1800.0
const GRAVITY := 1050.0
const JUMP_SPEED := -340.0
const COYOTE := 0.10
const BUFFER := 0.12

var touch_left := false
var touch_right := false
var touch_jump := false
var _jump_held := false
var _coyote := 0.0
var _buffer := 0.0
var _facing := 1.0
var _walk_time := 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var hitbox := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(18, 26)
	hitbox.shape = shape
	add_child(hitbox)

func _physics_process(delta: float) -> void:
	var axis := Input.get_axis("move_left", "move_right")
	if touch_left or touch_right:
		axis = float(touch_right) - float(touch_left)
	var jump_held := Input.is_action_pressed("jump") or touch_jump
	if jump_held and not _jump_held:
		_buffer = BUFFER
	else:
		_buffer = maxf(0.0, _buffer - delta)
	_jump_held = jump_held
	if is_on_floor():
		_coyote = COYOTE
	else:
		_coyote = maxf(0.0, _coyote - delta)
		velocity.y = minf(velocity.y + GRAVITY * delta, 540.0)
	if _buffer > 0.0 and _coyote > 0.0:
		velocity.y = JUMP_SPEED
		_buffer = 0.0
		_coyote = 0.0
	if not jump_held and velocity.y < -125.0:
		velocity.y = -125.0
	velocity.x = move_toward(velocity.x, axis * SPEED, (ACCEL if absf(axis) > 0.0 else DECEL) * delta)
	if absf(axis) > 0.0:
		_facing = signf(axis)
	move_and_slide()
	_walk_time += delta * absf(velocity.x) * 0.09
	if global_position.y > 440.0:
		global_position = Vector2(96, 270)
		velocity = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_facing, 1))
	var stride := 0.0
	if is_on_floor() and absf(velocity.x) > 15.0:
		stride = roundf(sin(_walk_time * 2.0) * 3.0)
	draw_rect(Rect2(-9, -9, 16, 17), Color("#242534"))
	draw_rect(Rect2(-13, -5, 7, 15), Color("#743d4a"))
	draw_rect(Rect2(-6, 5, 5, 8 + stride), Color("#67717c"))
	draw_rect(Rect2(1, 5, 5, 8 - stride), Color("#3c4656"))
	draw_rect(Rect2(-8, -14, 16, 12), Color("#89939c"))
	draw_rect(Rect2(-5, -11, 13, 6), Color("#2a303d"))
	draw_rect(Rect2(1, -9, 6, 2), Color("#f6bb72"))
	draw_rect(Rect2(-6, -2, 12, 7), Color("#65707c"))
	draw_rect(Rect2(5, 0, 6, 4), Color("#a2a7af"))
	draw_rect(Rect2(11, -6, 3, 19), Color("#b9bec4"))
	draw_rect(Rect2(8, 3, 9, 2), Color("#cc995a"))
	draw_set_transform(Vector2.ZERO)
