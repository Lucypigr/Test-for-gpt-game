extends CharacterBody2D

enum State { IDLE, CHASE, WINDUP, RECOVER, DEAD }
const AGGRO := 165.0
const REACH := 34.0
const DAMAGE := 14
const WINDUP_TIME := 0.46
const RECOVERY_TIME := 0.72
const WALK_SPEED := 64.0

var hp := 90
var max_hp := 90
var ai_enabled := false
var target: CharacterBody2D
var state := State.IDLE
var state_left := 0.0
var facing := -1.0
var swing_left := 0.0
var flash := 0.0
var freeze := 0.0
var art_time := 0.0
var death_time := 0.0

func _ready() -> void:
	max_hp = hp
	add_to_group("damageable")
	collision_layer = 4
	collision_mask = 1
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(18, 26)
	collider.shape = shape
	add_child(collider)

func receive_hit(amount: int, direction: float, strength: float) -> bool:
	if hp <= 0 or amount <= 0:
		return false
	hp = maxi(0, hp - amount)
	flash = 0.16
	freeze = 0.045
	velocity.x = direction * strength
	if hp <= 0:
		state = State.DEAD
		state_left = 0.0
		swing_left = 0.0
	elif ai_enabled:
		state = State.RECOVER
		state_left = 0.25
		swing_left = 0.0
	queue_redraw()
	return true

func _target_valid() -> bool:
	return is_instance_valid(target) and not target.defeated and not target.run_locked

func _visible_target() -> bool:
	if not _target_valid():
		return false
	var offset: Vector2 = target.global_position - global_position
	if absf(offset.x) > AGGRO or absf(offset.y) > 72.0:
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position, target.global_position, 1, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _strike() -> void:
	swing_left = 0.16
	if not _target_valid():
		return
	var offset: Vector2 = target.global_position - global_position
	if offset.x * facing < -5.0 or offset.x * facing > REACH or absf(offset.y) > 25.0:
		return
	if _visible_target():
		target.receive_damage(DAMAGE)

func _think(dt: float) -> float:
	if not _target_valid():
		state = State.IDLE
		return 0.0
	if state == State.WINDUP:
		state_left -= dt
		if state_left <= 0.0:
			_strike()
			state = State.RECOVER
			state_left = RECOVERY_TIME
		return 0.0
	if state == State.RECOVER:
		state_left -= dt
		if state_left <= 0.0:
			state = State.IDLE
		return 0.0
	if not _visible_target():
		state = State.IDLE
		return 0.0
	var offset: Vector2 = target.global_position - global_position
	if absf(offset.x) > 2.0:
		facing = signf(offset.x)
	if absf(offset.x) <= REACH - 4.0 and absf(offset.y) <= 25.0 and is_on_floor():
		state = State.WINDUP
		state_left = WINDUP_TIME
		return 0.0
	state = State.CHASE
	# Stay on the floor below a jumping player without jittering at the same x.
	return facing * WALK_SPEED if absf(offset.x) > 22.0 else 0.0

func _physics_process(dt: float) -> void:
	art_time += dt
	swing_left = maxf(0.0, swing_left - dt)
	if hp <= 0:
		death_time += dt
		queue_redraw()
		return
	flash = maxf(0.0, flash - dt)
	freeze = maxf(0.0, freeze - dt)
	if freeze <= 0.0:
		if not is_on_floor():
			velocity.y = minf(velocity.y + 1050.0 * dt, 540.0)
		var desired := _think(dt) if ai_enabled else 0.0
		velocity.x = move_toward(velocity.x, desired, 650.0 * dt)
		move_and_slide()
	queue_redraw()

const SKELETON := [preload("res://assets/cemetery/skeleton-1.png"), preload("res://assets/cemetery/skeleton-2.png"), preload("res://assets/cemetery/skeleton-3.png"), preload("res://assets/cemetery/skeleton-4.png"), preload("res://assets/cemetery/skeleton-5.png"), preload("res://assets/cemetery/skeleton-6.png"), preload("res://assets/cemetery/skeleton-7.png"), preload("res://assets/cemetery/skeleton-8.png")]
const DEATH := [preload("res://assets/cemetery/enemy-death-1.png"), preload("res://assets/cemetery/enemy-death-2.png"), preload("res://assets/cemetery/enemy-death-3.png"), preload("res://assets/cemetery/enemy-death-4.png"), preload("res://assets/cemetery/enemy-death-5.png")]
func _draw() -> void:
	if hp <= 0:
		var frame := int(death_time * 13.0)
		if frame < DEATH.size():
			draw_texture_rect(DEATH[frame], Rect2(-17.6, -28.6, 35.2, 41.6), false)
		return
	var art: Texture2D = SKELETON[int(art_time * 8.0) % SKELETON.size()] if absf(velocity.x) > 10.0 else SKELETON[0]
	var tint := Color(1.0, 0.7, 0.7) if flash > 0.0 else Color.WHITE
	if state == State.WINDUP:
		tint = Color(1.0, 0.54, 0.38) if int(art_time * 12.0) % 2 == 0 else Color(1.0, 0.86, 0.60)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-facing, 1.0))
	draw_texture_rect(art, Rect2(-17.6, -28.6, 35.2, 41.6), false, tint)
	draw_set_transform(Vector2.ZERO)
	if state == State.WINDUP:
		draw_line(Vector2(0, 12), Vector2(facing * REACH, 12), Color(1, 0.28, 0.18, 0.85), 3.0)
		draw_circle(Vector2(0, -37), 3.0 + 2.0 * (1.0 - state_left / WINDUP_TIME), Color("#ffba65"))
	if swing_left > 0.0:
		var angle := 0.0 if facing > 0 else PI
		draw_arc(Vector2.ZERO, REACH, angle - 0.75, angle + 0.75, 14, Color(1, 0.39, 0.22, swing_left / 0.16), 4.0, true)
	draw_rect(Rect2(-13,-31,26,3), Color("#27222b"))
	draw_rect(Rect2(-13,-31,26.0 * hp / max_hp,3), Color("#d86762"))
