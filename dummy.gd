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
var impact_direction := 1.0
const ElementStatus := preload("res://element_status.gd")
var elements := ElementStatus.new()
var element_resistant := false

func apply_element(kind: String, rank: int, relic_count: int) -> void:
	if hp > 0:
		elements.apply(kind, rank, relic_count)

func backstab_vulnerable(direction: float) -> bool:
	return hp > 0 and facing * direction > 0

func element_melee_multiplier() -> float:
	return elements.melee_multiplier()

func element_move_scale() -> float:
	return elements.movement_scale(element_resistant)

func _tick_elements(dt: float) -> void:
	if hp <= 0 or (is_instance_valid(target) and (target.defeated or target.run_locked)):
		elements.clear()
		return
	var damage := elements.tick(dt)
	if damage <= 0:
		return
	# Damage-over-time never interrupts an enemy. Bosses still transition phases;
	# a lethal tick uses the normal death path (including projectile cleanup).
	if damage >= hp or element_resistant:
		receive_hit(damage, impact_direction, 0.0)
	else:
		hp -= damage
	if hp <= 0:
		elements.clear()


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
	impact_direction = direction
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

func melee_reach() -> float:
	return 48.0 if visual_type == "goblin" else (60.0 if visual_type == "mushroom" else REACH)

func melee_windup() -> float:
	return 0.30 if visual_type == "goblin" else (0.72 if visual_type == "mushroom" else WINDUP_TIME)

func melee_recovery() -> float:
	return 0.58 if visual_type == "goblin" else (0.95 if visual_type == "mushroom" else RECOVERY_TIME)

func melee_damage() -> int:
	return 12 if visual_type == "goblin" else (19 if visual_type == "mushroom" else DAMAGE)

func melee_speed() -> float:
	return 108.0 if visual_type == "goblin" else (39.0 if visual_type == "mushroom" else WALK_SPEED)

func _strike() -> void:
	swing_left = 0.16
	if not _target_valid():
		return
	var offset: Vector2 = target.global_position - global_position
	if absf(offset.y) > 25.0:
		return
	if absf(offset.x) > melee_reach() if visual_type == "mushroom" else (offset.x * facing < -5.0 or offset.x * facing > melee_reach()):
		return
	if _visible_target():
		target.receive_damage(melee_damage())

func _think(dt: float) -> float:
	if not _target_valid():
		state = State.IDLE
		return 0.0
	if state == State.WINDUP:
		state_left -= dt
		if state_left <= 0.0:
			_strike()
			state = State.RECOVER
			state_left = melee_recovery()
			return 0.0
		# Goblins cover a short distance at the end of their visible windup.
		if visual_type == "goblin" and state_left < 0.10:
			return facing * clampf((target.global_position.x - global_position.x) * facing - 12.0, 0.0, 180.0 * dt) / dt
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
	if absf(offset.x) <= melee_reach() - 4.0 and absf(offset.y) <= 25.0 and is_on_floor():
		state = State.WINDUP
		state_left = melee_windup()
		return 0.0
	state = State.CHASE
	# Stay on the floor below a jumping player without jittering at the same x.
	return facing * melee_speed() if absf(offset.x) > 22.0 else 0.0

func _physics_process(dt: float) -> void:
	art_time += dt
	_tick_elements(dt)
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
		var desired := (_think(dt) * element_move_scale()) if ai_enabled else 0.0
		if visual_type == "goblin" and state == State.WINDUP and state_left < 0.10:
			velocity.x = desired
		else:
			velocity.x = move_toward(velocity.x, desired, 650.0 * dt)
		move_and_slide()
	queue_redraw()

const Art := preload("res://sprite_anim.gd")
const ANIMATIONS := {
	"skeleton": [preload("res://assets/luizmelo-fantasy/skeleton/idle.png"), preload("res://assets/luizmelo-fantasy/skeleton/walk.png"), preload("res://assets/luizmelo-fantasy/skeleton/attack.png"), preload("res://assets/luizmelo-fantasy/skeleton/take-hit.png"), preload("res://assets/luizmelo-fantasy/skeleton/death.png")],
	"goblin": [preload("res://assets/luizmelo-fantasy/goblin/idle.png"), preload("res://assets/luizmelo-fantasy/goblin/run.png"), preload("res://assets/luizmelo-fantasy/goblin/attack.png"), preload("res://assets/luizmelo-fantasy/goblin/take-hit.png"), preload("res://assets/luizmelo-fantasy/goblin/death.png")],
	"mushroom": [preload("res://assets/luizmelo-fantasy/mushroom/idle.png"), preload("res://assets/luizmelo-fantasy/mushroom/run.png"), preload("res://assets/luizmelo-fantasy/mushroom/attack.png"), preload("res://assets/luizmelo-fantasy/mushroom/take-hit.png"), preload("res://assets/luizmelo-fantasy/mushroom/death.png")],
	"mage": [preload("res://assets/luizmelo-fantasy/mage/idle.png"), preload("res://assets/luizmelo-fantasy/mage/move.png"), preload("res://assets/luizmelo-fantasy/mage/attack.png"), preload("res://assets/luizmelo-fantasy/mage/take-hit.png"), preload("res://assets/luizmelo-fantasy/mage/death.png")],
}
var visual_type := "skeleton"

func animation_sample() -> Array:
	var sheets: Array = ANIMATIONS[visual_type]
	if hp <= 0:
		return [sheets[4], Art.progress(sheets[4], death_time / 0.42)]
	if flash > 0.0:
		return [sheets[3], Art.progress(sheets[3], 1.0 - flash / 0.16)]
	if swing_left > 0.0:
		return [sheets[2], Art.progress(sheets[2], 0.75 + 0.25 * (1.0 - swing_left / 0.16))]
	if state == State.WINDUP:
		if visual_type == "mage":
			return [sheets[0], Art.loop(sheets[0], art_time, 12)]
		return [sheets[2], Art.progress(sheets[2], (1.0 - state_left / melee_windup()) * 0.75)]
	if absf(velocity.x) > 10.0:
		return [sheets[1], Art.loop(sheets[1], art_time, 10)]
	return [sheets[0], Art.loop(sheets[0], art_time, 6)]

func _draw_body(tint: Color = Color.WHITE) -> void:
	var sample := animation_sample()
	var scale := 0.70 if visual_type == "skeleton" else (0.66 if visual_type == "mage" else 0.90)
	Art.draw_frame(self, sample[0], sample[1], facing, Vector2(75, 101), scale, tint)

func _draw_hit_sparks() -> void:
	if hp > 0:
		elements.draw_status(self, art_time)
	if flash <= 0.0 or hp <= 0:
		return
	var t := 1.0 - clampf(flash / 0.16, 0.0, 1.0)
	for i in range(7):
		var angle := -1.0 + 2.0 * i / 6.0
		var ray := Vector2(cos(angle) * impact_direction, sin(angle))
		var pos := ray * (5.0 + t * 20.0)
		draw_line(pos, pos + ray * (5.0 - 2.5 * t), Color(1.0, 0.77, 0.35, 1.0 - t), 2.0)
		draw_rect(Rect2(pos - Vector2.ONE, Vector2(2, 2)), Color(1.0, 0.94, 0.75, 1.0-t))

func _draw() -> void:
	if hp <= 0:
		if death_time < 0.60:
			_draw_body(Color(1, 1, 1, clampf((0.60 - death_time) / 0.18, 0, 1)))
		return
	var tint := Color(1.0, 0.7, 0.7) if flash > 0.0 else Color.WHITE
	if state == State.WINDUP:
		tint = Color(1.0, 0.54, 0.38) if int(art_time * 12.0) % 2 == 0 else Color(1.0, 0.86, 0.60)
	_draw_body(tint)
	_draw_hit_sparks()
	if state == State.WINDUP:
		if visual_type == "mushroom":
			draw_line(Vector2(-melee_reach(), 12), Vector2(melee_reach(), 12), Color(1, 0.48, 0.18, 0.85), 4.0)
		else:
			draw_line(Vector2(0, 12), Vector2(facing * melee_reach(), 12), Color(1, 0.28, 0.18, 0.85), 3.0)
		draw_circle(Vector2(0, -37), 3.0 + 2.0 * (1.0 - state_left / melee_windup()), Color("#ffba65"))
	if swing_left > 0.0:
		var angle := 0.0 if facing > 0 else PI
		if visual_type == "mushroom":
			draw_arc(Vector2.ZERO, melee_reach(), PI, TAU, 24, Color(1, 0.64, 0.26, swing_left / 0.16), 4.0, true)
		else:
			draw_arc(Vector2.ZERO, melee_reach(), angle - 0.75, angle + 0.75, 14, Color(1, 0.39, 0.22, swing_left / 0.16), 4.0, true)
	draw_rect(Rect2(-13,-31,26,3), Color("#27222b"))
	draw_rect(Rect2(-13,-31,26.0 * hp / max_hp,3), Color("#d86762"))
