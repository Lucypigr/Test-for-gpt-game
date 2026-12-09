extends "res://dummy.gd"

var elite := false
var attack_kind := "slash"
var attack_count := 0
var phase := 1
var charging_left := 0.0
var charge_hit := false
var windup_total := 0.8
var effect_left := 0.0
const SLASH_REACH := 62.0
const SLAM_REACH := 115.0
const CHARGE_SPEED := 310.0

func receive_hit(amount: int, _direction: float, _strength: float) -> bool:
	if hp <= 0 or amount <= 0:
		return false
	hp = maxi(0, hp - amount)
	flash = 0.13
	# Super armor: damage still applies, but rapid combos cannot stun-lock the boss.
	if hp <= 0:
		state = State.DEAD
		charging_left = 0.0
		effect_left = 0.0
	elif hp * 2 <= max_hp:
		phase = 2
	queue_redraw()
	return true

func _recover() -> void:
	state = State.RECOVER
	state_left = 0.85 if phase == 1 else 0.64

func _telegraph(kind: String) -> void:
	attack_kind = kind
	state = State.WINDUP
	windup_total = (0.78 if kind == "slash" else 1.05) * (0.78 if phase == 2 else 1.0)
	state_left = windup_total
	attack_count += 1

func _damage_player(range_x: float, range_y: float, both_sides: bool, amount: int) -> bool:
	if not _target_valid():
		return false
	var offset: Vector2 = target.global_position - global_position
	if absf(offset.y) > range_y:
		return false
	if absf(offset.x) > range_x if both_sides else (offset.x * facing < -5.0 or offset.x * facing > range_x):
		return false
	var q := PhysicsRayQueryParameters2D.create(global_position, target.global_position, 1, [get_rid()])
	if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
		return false
	target.receive_damage(amount + (4 if elite else 0))
	return true

func _think(dt: float) -> float:
	effect_left = maxf(0, effect_left - dt)
	if not _target_valid():
		state = State.IDLE
		charging_left = 0
		return 0.0
	if charging_left > 0:
		if not charge_hit and _damage_player(32, 23, true, 22):
			charge_hit = true
		charging_left -= dt
		if charging_left <= 0 or is_on_wall():
			charging_left = 0
			_recover()
			return 0.0
		return facing * CHARGE_SPEED
	if state == State.WINDUP:
		state_left -= dt
		if state_left <= 0:
			if attack_kind == "charge":
				charging_left = 0.60
				charge_hit = false
				return facing * CHARGE_SPEED
			effect_left = 0.24
			if attack_kind == "slash":
				_damage_player(SLASH_REACH, 29, false, 18)
			else:
				_damage_player(SLAM_REACH, 21, true, 24)
			_recover()
		return 0.0
	if state == State.RECOVER:
		state_left -= dt
		if state_left <= 0:
			state = State.IDLE
		return 0.0
	var offset: Vector2 = target.global_position - global_position
	if absf(offset.x) > 3:
		facing = signf(offset.x)
	var kind := "slash"
	if phase == 1:
		kind = "slam" if attack_count % 2 == 1 else "slash"
	else:
		kind = ["charge", "slam", "slash"][attack_count % 3]
	var reach := 48.0 if kind == "slash" else (92.0 if kind == "slam" else 165.0)
	if absf(offset.x) <= reach and is_on_floor():
		_telegraph(kind)
		return 0.0
	state = State.CHASE
	return facing * (84.0 if phase == 2 else 64.0)

func _physics_process(dt: float) -> void:
	# Charge reaches its advertised speed instead of inheriting gradual knockback acceleration.
	if charging_left > 0.0 and ai_enabled and hp > 0:
		velocity.x = facing * CHARGE_SPEED
	super._physics_process(dt)

func _draw() -> void:
	if hp <= 0:
		var frame := int(death_time * 13.0)
		if frame < DEATH.size():
			draw_texture_rect(DEATH[frame], Rect2(-35, -66, 70, 79), false, Color("#e4b1c6"))
		return
	var art: Texture2D = SKELETON[int(art_time * 7.0) % SKELETON.size()] if absf(velocity.x) > 10 else SKELETON[0]
	var tint := Color("#ffc4a0") if elite else Color("#d6c3de")
	if phase == 2:
		tint = Color("#fa817c")
	if flash > 0:
		tint = Color.WHITE
	draw_set_transform(Vector2.ZERO, 0, Vector2(-facing, 1))
	draw_texture_rect(art, Rect2(-34, -68, 68, 81), false, tint)
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(PackedVector2Array([Vector2(-11,-56),Vector2(-13,-70),Vector2(-5,-64),Vector2(0,-76),Vector2(6,-64),Vector2(13,-70),Vector2(11,-56)]), Color("#c89b57"))
	draw_circle(Vector2(0,-57), 3, Color("#fa796e") if phase == 2 else Color("#fff0b2"))
	if state == State.WINDUP and charging_left <= 0:
		var progress := 1.0 - clampf(state_left / windup_total, 0, 1)
		var c := Color(1.0,0.32,0.22,0.25 + progress * 0.55)
		if attack_kind == "slam":
			draw_rect(Rect2(-SLAM_REACH, 6, SLAM_REACH * 2, 7), c)
		else:
			var reach := SLASH_REACH if attack_kind == "slash" else CHARGE_SPEED * 0.60 + 32
			draw_line(Vector2(0, 12), Vector2(facing * reach, 12), c, 7)
		draw_arc(Vector2(0,-81), 7, -PI/2, -PI/2 + TAU * maxf(progress,0.01), 20, Color("#ffcc8e"), 2)
	if effect_left > 0:
		var alpha := effect_left / 0.24
		if attack_kind == "slam":
			draw_arc(Vector2(0,12), SLAM_REACH, PI, TAU, 32, Color(1.0,0.45,0.25,alpha), 4)
		else:
			var angle := 0.0 if facing > 0 else PI
			draw_arc(Vector2.ZERO, SLASH_REACH, angle-0.8, angle+0.8, 20, Color(1.0,0.72,0.36,alpha), 5)
	if charging_left > 0:
		draw_line(Vector2(-facing*44, 1),Vector2.ZERO,Color(1,0.3,0.2,0.65),8)
