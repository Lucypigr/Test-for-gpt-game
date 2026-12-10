extends CharacterBody2D

const Combat := preload("res://combat.gd")
const VFX := preload("res://skill_vfx.gd")
const ElementVFX := preload("res://element_vfx.gd")
const WeaponArt := preload("res://weapon_art.gd")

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
# Capture taps between physics ticks, including very quick mobile presses.
var touch_edges := 0

func latch_touch(index: int) -> void:
	touch_edges |= 1 << index

func clear_touch_edges() -> void:
	touch_edges = 0

func consume_touch(index: int) -> bool:
	var bit := 1 << index
	var pressed := (touch_edges & bit) != 0
	touch_edges &= ~bit
	return pressed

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
	# Decode once at scene creation, never on the first skill press.
	VFX.texture_for("flame")
	VFX.texture_for("nova")
	WeaponArt.warmup([IDLE,RUN,JUMP,FALL,DASH,ATTACK,HURT,DEATH])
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
		clear_touch_edges()
		return
	var axis := Input.get_axis("move_left", "move_right")
	if touch_left or touch_right:
		axis = float(touch_right) - float(touch_left)
	if absf(axis) > 0.0 and combat.dash_left <= 0.0:
		_facing = signf(axis)
	var attack_held := Input.is_action_pressed("attack") or touch_attack
	var dash_held := Input.is_action_pressed("dash") or touch_dash
	var skill_held := Input.is_action_pressed("skill") or touch_skill
	var attack_tap := consume_touch(3)
	var dash_tap := consume_touch(4)
	var skill_tap := consume_touch(5)
	var frozen: bool = combat.tick(delta, attack_tap or (attack_held and not _attack_held), dash_tap or (dash_held and not _dash_held), axis, _facing, skill_tap or (skill_held and not _skill_held))
	_skill_held = skill_held
	_attack_held = attack_held
	_dash_held = dash_held
	if frozen:
		return
	if combat.dash_left > 0.0:
		_facing = combat.dash_dir
		velocity = Vector2(combat.dash_dir * Combat.DASH_SPEED, 0.0)
		_buffer = 0.0
		move_and_slide()
		return
	var jump_held := Input.is_action_pressed("jump") or touch_jump
	var jump_tap := consume_touch(2)
	if jump_tap or (jump_held and not _jump_held):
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
	if not jump_held and not jump_tap and velocity.y < -125.0:
		velocity.y = -125.0
	velocity.x = move_toward(velocity.x, axis * SPEED, (ACCEL if absf(axis) > 0.0 else DECEL) * delta)
	if absf(axis) > 0.0:
		_facing = signf(axis)
	move_and_slide()
	_walk_time += delta * absf(velocity.x) * 0.09
	if global_position.y > 440.0:
		global_position = Vector2(96, 270)
		velocity = Vector2.ZERO

const Art := preload("res://sprite_anim.gd")
const IDLE := preload("res://assets/luizmelo-fantasy/hero/idle.png")
const RUN := preload("res://assets/luizmelo-fantasy/hero/run.png")
const JUMP := preload("res://assets/luizmelo-fantasy/hero/jump.png")
const FALL := preload("res://assets/luizmelo-fantasy/hero/fall.png")
const DASH := preload("res://assets/luizmelo-fantasy/hero/dash.png")
const ATTACK := preload("res://assets/luizmelo-fantasy/hero/attack.png")
const HURT := preload("res://assets/luizmelo-fantasy/hero/take-hit.png")
const DEATH := preload("res://assets/luizmelo-fantasy/hero/death.png")
var art_time := 0.0
var death_art_time := 0.0

func _process(delta: float) -> void:
	if run_locked or defeated:
		combat.skill_flash = maxf(0.0, combat.skill_flash - delta)
	if combat.hitstop <= 0.0 or defeated:
		art_time += delta
	if defeated:
		death_art_time += delta
	queue_redraw()

func animation_sample() -> Array:
	if defeated:
		return [DEATH, Art.progress(DEATH, death_art_time / 0.75), Vector2(70, 83)]
	if combat.hurt_left > 0.40:
		return [HURT, Art.progress(HURT, (0.55 - combat.hurt_left) / 0.15), Vector2(70, 83)]
	if combat.stage > 0:
		var fraction: float = combat.elapsed / combat.attack_duration(combat.stage - 1)
		# The fourth-to-fifth frame transition coincides with the real damage event.
		var impact: float = combat.attack_windup_fraction(combat.stage - 1)
		var frame := clampi(int(fraction / impact * 4.0), 0, 3) if not combat.struck else (4 if fraction < impact + (1.0 - impact) * 0.5 else 5)
		if combat.weapon in ["spear", "dagger"]:
			# A crouched forward lunge rather than the sword's overhead swing.
			return [WeaponArt.body(RUN), [0, 1, 2, 3, 4, 5][frame], Vector2(83, 83)]
		if combat.weapon in ["scythe", "hammer"]:
			return [WeaponArt.body(ATTACK), frame, Vector2(70, 83)]
		return [ATTACK, frame, Vector2(70, 83)]
	if combat.dash_left > 0.0:
		return [DASH, Art.progress(DASH, 1.0 - combat.dash_left / Combat.DASH_TIME), Vector2(66, 77)]
	if not is_on_floor():
		var tex := JUMP if velocity.y < 0 else FALL
		return [tex, Art.loop(tex, art_time, 10), Vector2(70, 83)]
	if absf(velocity.x) > 15.0:
		return [RUN, Art.loop(RUN, art_time, 13), Vector2(83, 83)]
	return [IDLE, Art.loop(IDLE, art_time, 8), Vector2(70, 83)]

func _draw() -> void:
	var sample := animation_sample()
	var special := WeaponArt.supports(combat.weapon)
	if special:
		sample[0] = WeaponArt.body(sample[0])
	var facing: float = combat.dash_dir if combat.dash_left > 0 else (combat.attack_dir if combat.stage > 0 else _facing)
	if combat.dash_left > 0.0:
		for i in range(3, 0, -1):
			Art.draw_frame(self, sample[0], sample[1], facing, sample[2], 0.88, Color(0.78, 0.62, 1.0, 0.25 / i), Vector2(-i * 12, 0))
	var tint := Color(1.0, 0.65, 0.62) if combat.hurt_left > 0.0 and int(combat.hurt_left * 24.0) % 2 == 0 else Color.WHITE
	Art.draw_frame(self, sample[0], sample[1], facing, sample[2], 0.88, tint)
	if special and not defeated:
		WeaponArt.draw_weapon(self, combat, facing, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(combat.attack_dir, 1))
	if combat.stage > 0 and not special:
		var progress: float = combat.elapsed / combat.attack_duration(combat.stage - 1)
		var swing := lerpf(-1.65, 1.45, progress)
		var radius: float = combat.attack_reach(combat.stage - 1) - 4.0
		draw_arc(Vector2(9, 0), radius, swing - 0.85, swing + 0.30, 16, Color(0.40, 0.88, 0.98, 0.6) if combat.weapon == "rapier" else (Color(0.95, 0.25, 0.35, 0.68) if combat.weapon == "cleaver" else Color(0.95, 0.65, 0.34, 0.48)), 7.0, true)
		draw_arc(Vector2(9, 0), radius, swing - 0.65, swing + 0.20, 16, Color("#ffecd0"), 2.0, true)
	draw_set_transform(Vector2.ZERO)
	if combat.skill_flash > 0.0:
		if ElementVFX.supports(combat.skill_effect):
			ElementVFX.draw_effect(self, combat.skill_effect, combat.skill_flash, to_local(combat.skill_origin), combat.skill_dir)
		else:
			VFX.draw_effect(self, combat.skill_effect, combat.skill_flash, to_local(combat.skill_origin), combat.skill_dir)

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
	death_art_time = 0.0
	art_time = 0.0
	clear_touch_edges()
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


