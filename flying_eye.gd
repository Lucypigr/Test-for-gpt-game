extends "res://dummy.gd"
## Airborne foe: aim a fixed point during telegraph, then dive once and recover.
const FLIGHT := preload("res://assets/luizmelo-fantasy/flying-eye/flight.png")
const ATTACK := preload("res://assets/luizmelo-fantasy/flying-eye/attack.png")
const HURT := preload("res://assets/luizmelo-fantasy/flying-eye/take-hit.png")
const DEATH := preload("res://assets/luizmelo-fantasy/flying-eye/death.png")
const EYE_AGGRO := 260.0
const EYE_WINDUP := 0.55
const EYE_RECOVERY := 0.8
const DIVE_SPEED := 275.0
const DIVE_TIME := 0.28
const DIVE_DAMAGE := 16
var home_y := 190.0
var dive_left := 0.0
var dive_direction := Vector2.ZERO
var dive_target := Vector2.ZERO
var dive_hit := false

func _ready() -> void:
	super._ready()
	home_y = position.y

func receive_hit(amount: int, direction: float, strength: float) -> bool:
	var applied := super.receive_hit(amount, direction, strength)
	if applied:
		dive_left = 0.0
		dive_direction = Vector2.ZERO
		dive_hit = true
	return applied

func _clear_line(point: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(global_position, point, 1, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()

func _try_dive_hit() -> void:
	if dive_hit or not _target_valid():
		return
	var offset: Vector2 = target.global_position - global_position
	if absf(offset.x) <= 23 and absf(offset.y) <= 22 and _clear_line(target.global_position):
		dive_hit = true
		target.receive_damage(DIVE_DAMAGE)

func _flight_velocity(dt: float) -> Vector2:
	if not _target_valid():
		state = State.IDLE
		dive_left = 0.0
		return Vector2(0, clampf((home_y - position.y) * 3.0, -80, 80))
	var offset: Vector2 = target.global_position - global_position
	if dive_left > 0.0:
		dive_left = maxf(0.0, dive_left - dt)
		_try_dive_hit()
		if dive_left <= 0.0:
			state_left = EYE_RECOVERY
			return Vector2.ZERO
		return dive_direction * DIVE_SPEED
	if state == State.WINDUP:
		state_left -= dt
		if state_left <= 0.0:
			dive_direction = (dive_target - global_position).normalized()
			dive_left = DIVE_TIME
			dive_hit = false
			state = State.RECOVER
			state_left = EYE_RECOVERY
			return dive_direction * DIVE_SPEED
		return Vector2.ZERO
	if state == State.RECOVER:
		state_left -= dt
		if state_left <= 0:
			state = State.CHASE
		return Vector2(0, -55) if offset.y < 26 and global_position.y > 90 else Vector2.ZERO
	if absf(offset.x) > EYE_AGGRO:
		state = State.IDLE
		return Vector2(0, clampf((home_y + sin(art_time * 3) * 4 - position.y) * 3.0, -65, 65))
	state = State.CHASE
	if absf(offset.x) > 2:
		facing = signf(offset.x)
	if offset.length() <= DIVE_SPEED * DIVE_TIME - 5.0 and _clear_line(target.global_position):
		dive_target = target.global_position
		state = State.WINDUP
		state_left = EYE_WINDUP
		return Vector2.ZERO
	# Hover close enough to be caught by jump attacks, and descend around ledges.
	var desired := target.global_position + Vector2(-facing * 42, -35 + sin(art_time * 3.0) * 5)
	return (desired - global_position).limit_length(95.0) * 0.85

func _physics_process(dt: float) -> void:
	art_time += dt
	_tick_elements(dt)
	if hp <= 0:
		death_time += dt
		if death_time < 0.45:
			velocity.x = move_toward(velocity.x, 0, 500 * dt)
			velocity.y = minf(velocity.y + 650 * dt, 300)
			move_and_slide()
		queue_redraw()
		return
	flash = maxf(0.0, flash - dt)
	freeze = maxf(0.0, freeze - dt)
	if freeze <= 0.0:
		var desired := _flight_velocity(dt) if ai_enabled else Vector2.ZERO
		if dive_left <= 0:
			desired *= element_move_scale()
		velocity = desired if dive_left > 0 else velocity.move_toward(desired, 600 * dt)
		move_and_slide()
		if dive_left > 0:
			_try_dive_hit()
		if dive_left > 0 and get_slide_collision_count() > 0:
			dive_left = 0.0
			state = State.RECOVER
			state_left = EYE_RECOVERY
			velocity = Vector2.ZERO
	queue_redraw()

func animation_sample() -> Array:
	if hp <= 0:
		return [DEATH, Art.progress(DEATH, death_time / 0.42)]
	if flash > 0:
		return [HURT, Art.progress(HURT, 1.0 - flash / 0.16)]
	if dive_left > 0:
		return [ATTACK, Art.progress(ATTACK, 0.5 + (1.0 - dive_left / DIVE_TIME) * 0.5)]
	if state == State.WINDUP:
		return [ATTACK, Art.progress(ATTACK, (1.0 - state_left / EYE_WINDUP) * 0.5)]
	return [FLIGHT, Art.loop(FLIGHT, art_time, 12)]

func _draw() -> void:
	if hp <= 0 and death_time >= 0.6:
		return
	if state == State.WINDUP:
		var local := to_local(dive_target)
		draw_line(Vector2.ZERO, local, Color(1.0, 0.35, 0.22, 0.65), 2, true)
		draw_arc(local, 12, 0, TAU, 20, Color("#ffc083"), 2, true)
	var sample := animation_sample()
	var tint := Color("#ffb3aa") if flash > 0 else Color.WHITE
	if hp <= 0:
		tint.a = clampf((0.60 - death_time) / 0.18, 0, 1)
	Art.draw_frame(self, sample[0], sample[1], facing, Vector2(75, 91), 0.82, tint)
	if hp > 0:
		_draw_hit_sparks()
		draw_rect(Rect2(-13,-26,26,3), Color("#27222b"))
		draw_rect(Rect2(-13,-26,26.0 * hp / max_hp,3), Color("#d86762"))
