extends CharacterBody2D

const Combat := preload("res://combat.gd")

const SPEED := 155.0
const ACCEL := 1400.0
const DECEL := 1800.0
const GRAVITY := 1050.0
const JUMP_SPEED := -340.0
const COYOTE := 0.10
const BUFFER := 0.12

var defeated := false
var run_locked := false
var touch_left := false
var touch_right := false
var touch_jump := false
var touch_attack := false
var touch_dash := false
var touch_skill := false
var _skill_held := false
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
	if combat.hp <= 0:
		defeated = true
	if defeated or run_locked:
		velocity = Vector2.ZERO
		queue_redraw()
		return
	var axis := Input.get_axis("move_left", "move_right")
	if touch_left or touch_right:
		axis = float(touch_right) - float(touch_left)
	if absf(axis) > 0.0 and combat.dash_left <= 0.0:
		_facing = signf(axis)
	var attack_held := Input.is_action_pressed("attack") or touch_attack
	var dash_held := Input.is_action_pressed("dash") or touch_dash
	var skill_held := Input.is_action_pressed("skill") or touch_skill
	var frozen: bool = combat.tick(delta, attack_held and not _attack_held, dash_held and not _dash_held, axis, _facing, skill_held and not _skill_held)
	_skill_held = skill_held
	_attack_held = attack_held
	_dash_held = dash_held
	if frozen:
		queue_redraw()
		return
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

const IDLE := [preload("res://assets/cemetery/hero-idle-1.png"), preload("res://assets/cemetery/hero-idle-2.png"), preload("res://assets/cemetery/hero-idle-3.png"), preload("res://assets/cemetery/hero-idle-4.png")]
const RUN := [preload("res://assets/cemetery/hero-run-1.png"), preload("res://assets/cemetery/hero-run-2.png"), preload("res://assets/cemetery/hero-run-3.png"), preload("res://assets/cemetery/hero-run-4.png"), preload("res://assets/cemetery/hero-run-5.png"), preload("res://assets/cemetery/hero-run-6.png")]
const JUMP := [preload("res://assets/cemetery/hero-jump-1.png"), preload("res://assets/cemetery/hero-jump-2.png"), preload("res://assets/cemetery/hero-jump-3.png"), preload("res://assets/cemetery/hero-jump-4.png")]
const ATTACK := [preload("res://assets/cemetery/hero-attack-1.png"), preload("res://assets/cemetery/hero-attack-2.png"), preload("res://assets/cemetery/hero-attack-3.png"), preload("res://assets/cemetery/hero-attack-4.png"), preload("res://assets/cemetery/hero-attack-5.png")]
const HURT := preload("res://assets/cemetery/hero-hurt.png")
var art_time := 0.0

func _process(delta: float) -> void:
	if combat.hitstop <= 0.0:
		art_time += delta
	queue_redraw()

func _art_texture() -> Texture2D:
	if defeated:
		return HURT
	if combat.hurt_left > 0.40:
		return HURT
	if combat.stage > 0:
		var duration: float = combat.attack_duration(combat.stage - 1)
		return ATTACK[clampi(int(combat.elapsed / duration * ATTACK.size()), 0, ATTACK.size() - 1)]
	if combat.dash_left > 0.0:
		return RUN[2]
	if not is_on_floor():
		return JUMP[0 if velocity.y < -100 else (1 if velocity.y < 0 else 2)]
	if absf(velocity.x) > 15.0:
		return RUN[int(art_time * 13.0) % RUN.size()]
	return IDLE[int(art_time * 5.0) % IDLE.size()]

func _draw() -> void:
	var art: Texture2D = _art_texture()
	var facing: float = combat.attack_dir if combat.stage > 0 else _facing
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))
	var sprite_rect := Rect2(-34, -34.2, 80, 47.2)
	if combat.dash_left > 0.0:
		for i in range(3, 0, -1):
			draw_texture_rect(art, Rect2(sprite_rect.position - Vector2(i * 12, 0), sprite_rect.size), false, Color(0.78, 0.62, 1.0, 0.2 / i))
	var tint := Color(1.0, 0.65, 0.62) if combat.hurt_left > 0.0 and int(combat.hurt_left * 24.0) % 2 == 0 else Color.WHITE
	draw_texture_rect(art, sprite_rect, false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(combat.attack_dir, 1))
	if combat.stage > 0:
		var progress: float = combat.elapsed / combat.attack_duration(combat.stage - 1)
		var swing := lerpf(-1.65, 1.45, progress)
		var radius: float = combat.attack_reach(combat.stage - 1) - 4.0
		draw_arc(Vector2(9, 0), radius, swing - 0.85, swing + 0.30, 16, Color(0.40, 0.88, 0.98, 0.6) if combat.weapon == "rapier" else (Color(0.95, 0.25, 0.35, 0.68) if combat.weapon == "cleaver" else Color(0.95, 0.65, 0.34, 0.48)), 7.0, true)
		draw_arc(Vector2(9, 0), radius, swing - 0.65, swing + 0.20, 16, Color("#ffecd0"), 2.0, true)
	draw_set_transform(Vector2.ZERO)
	if combat.skill_flash > 0.0:
		var alpha: float = combat.skill_flash / 0.26
		if combat.skill == "nova":
			draw_arc(Vector2.ZERO, 86, 0, TAU, 40, Color(0.72, 0.62, 1.0, alpha), 5.0, true)
			draw_arc(Vector2.ZERO, 68, 0, TAU, 32, Color(0.92, 0.85, 1.0, alpha * 0.7), 2.0, true)
		else:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(combat.skill_dir, 1))
			draw_colored_polygon(PackedVector2Array([Vector2(0, -12), Vector2(130, 0), Vector2(0, 12), Vector2(32, 0)]), Color(1.0, 0.48, 0.15, alpha))
			draw_line(Vector2(0, 0), Vector2(125, 0), Color(1.0, 0.9, 0.58, alpha), 3.0)
			draw_set_transform(Vector2.ZERO)

func receive_damage(amount: int) -> bool:
	if defeated or run_locked:
		return false
	var applied: bool = combat.receive_damage(amount)
	if combat.hp <= 0:
		defeated = true
		combat.stage = 0
		combat.dash_left = 0.0
		velocity = Vector2.ZERO
	return applied

func reset_for_run(spawn: Vector2) -> void:
	position = spawn
	velocity = Vector2.ZERO
	defeated = false
	run_locked = false
	combat.reset()
	_coyote = 0.0
	_buffer = 0.0
	_facing = 1.0
	_attack_held = Input.is_action_pressed("attack")
	_dash_held = Input.is_action_pressed("dash")
	_skill_held = Input.is_action_pressed("skill")
	_jump_held = Input.is_action_pressed("jump")
	touch_left = false
	touch_right = false
	touch_jump = false
	touch_attack = false
	touch_dash = false
	touch_skill = false


