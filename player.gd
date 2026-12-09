extends CharacterBody2D

const Combat := preload("res://combat.gd")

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
var touch_attack := false
var touch_dash := false
var _attack_held := false
var _dash_held := false
var combat = Combat.new(self)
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
	if absf(axis) > 0.0 and combat.dash_left <= 0.0:
		_facing = signf(axis)
	var attack_held := Input.is_action_pressed("attack") or touch_attack
	var dash_held := Input.is_action_pressed("dash") or touch_dash
	var frozen: bool = combat.tick(delta, attack_held and not _attack_held, dash_held and not _dash_held, axis, _facing)
	_attack_held = attack_held
	_dash_held = dash_held
	if frozen:
		queue_redraw()
		return
	if combat.hp <= 0:
		position = Vector2(96, 270)
		velocity = Vector2.ZERO
		combat.reset()
	if combat.dash_left > 0.0:
		_facing = combat.dash_dir
		velocity = Vector2(combat.dash_dir * Combat.DASH_SPEED, 0.0)
		_buffer = 0.0
		move_and_slide()
		queue_redraw()
		return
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
	if combat.hurt_left > 0.0 and int(combat.hurt_left * 24.0) % 2 == 0:
		draw_rect(Rect2(-10, -15, 20, 29), Color(1, 1, 1, 0.6))
	if combat.dash_left > 0.0:
		for i in range(1, 4):
			draw_rect(Rect2(-10-i*10, -10, 10, 20), Color(0.58, 0.69, 0.83, 0.25 / i))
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
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(combat.attack_dir, 1))
	if combat.stage > 0:
		var progress: float = combat.elapsed / Combat.DURATIONS[combat.stage - 1]
		var swing := lerpf(-1.65, 1.45, progress)
		var radius: float = Combat.REACH[combat.stage - 1] - 4.0
		draw_arc(Vector2(9, 0), radius, swing - 0.85, swing + 0.30, 16, Color(0.95, 0.65, 0.34, 0.48), 7.0, true)
		draw_arc(Vector2(9, 0), radius, swing - 0.65, swing + 0.20, 16, Color("#ffecd0"), 2.0, true)
	draw_set_transform(Vector2.ZERO)

func receive_damage(amount: int) -> bool:
	return combat.receive_damage(amount)
