extends "res://dummy.gd"

const Bolt := preload("res://hex_bolt.gd")
const HEX_RANGE := 235.0
const HEX_WINDUP := 0.78
const HEX_RECOVERY := 1.12

func _hex_visible() -> bool:
	var q := PhysicsRayQueryParameters2D.create(global_position, target.global_position, 1, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()

func _think(dt: float) -> float:
	if not _target_valid():
		state = State.IDLE
		return 0.0
	var offset: Vector2 = target.global_position - global_position
	if state == State.WINDUP:
		state_left -= dt
		if state_left <= 0:
			_fire()
			state = State.RECOVER
			state_left = HEX_RECOVERY
		return 0.0
	if state == State.RECOVER:
		state_left -= dt
		if state_left <= 0:
			state = State.IDLE
		return 0.0
	if absf(offset.x) > HEX_RANGE + 55 or absf(offset.y) > 90:
		state = State.IDLE
		return 0.0
	if absf(offset.x) > 2:
		facing = signf(offset.x)
	if absf(offset.x) <= HEX_RANGE and absf(offset.y) <= 30 and is_on_floor() and _hex_visible():
		state = State.WINDUP
		state_left = HEX_WINDUP
		return 0.0
	state = State.CHASE
	return facing * 44.0 if absf(offset.x) > 24 else 0.0

func _fire() -> void:
	if not _target_valid():
		return
	var bolt := Bolt.new()
	bolt.target = target
	bolt.direction = facing
	bolt.top_level = true
	add_child(bolt)
	bolt.global_position = global_position + Vector2(facing * 12, 0)

func _draw() -> void:
	if hp <= 0:
		super._draw()
		return
	var art: Texture2D = SKELETON[int(art_time * 8.0) % SKELETON.size()] if absf(velocity.x) > 10 else SKELETON[0]
	var tint := Color("#e0beff") if flash <= 0 else Color("#ff969b")
	draw_set_transform(Vector2.ZERO, 0, Vector2(-facing, 1))
	draw_texture_rect(art, Rect2(-17.6, -28.6, 35.2, 41.6), false, tint)
	draw_set_transform(Vector2.ZERO)
	draw_line(Vector2(facing * 12, 13), Vector2(facing * 12, -29), Color("#6a456d"), 3)
	draw_circle(Vector2(facing * 12, -29), 4, Color("#ba8fff"))
	if state == State.WINDUP:
		var glow := 1.0 - clampf(state_left / HEX_WINDUP, 0, 1)
		draw_line(Vector2.ZERO, Vector2(facing * HEX_RANGE, 0), Color(0.7, 0.45, 1.0, 0.32 + glow * 0.35), 1)
		draw_arc(Vector2(facing * 12, -29), 6 + glow * 6, 0, TAU, 20, Color("#efe0ff"), 2)
	draw_rect(Rect2(-13, -37, 26, 3), Color("#27222b"))
	draw_rect(Rect2(-13, -37, 26.0 * hp / max_hp, 3), Color("#b987e4"))
