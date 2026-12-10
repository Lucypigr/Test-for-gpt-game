extends "res://dummy.gd"
# Uses the previously unused CC0 skeleton shield sheet.
const SHIELD := preload("res://assets/luizmelo-fantasy/skeleton/shield.png")
var blocked_left := 0.0

func guarding() -> bool:
	return hp > 0 and state in [State.IDLE, State.CHASE] and ai_enabled

func receive_hit(amount: int, direction: float, strength: float) -> bool:
	if hp <= 0 or amount <= 0:
		return false
	if guarding() and direction * facing < 0 and strength > 0:
		blocked_left = 0.22
		# Frontal hits still chip armor; attacking from behind or during recovery is stronger.
		hp = maxi(0, hp - maxi(1, roundi(amount * 0.3)))
		if hp <= 0:
			state = State.DEAD
			swing_left = 0.0
		queue_redraw()
		return true
	return super.receive_hit(amount, direction, strength)

func receive_guard_break(amount: int, direction: float, strength: float) -> bool:
	blocked_left = 0.0
	return super.receive_hit(amount, direction, strength)

func melee_reach() -> float:
	return 53.0

func melee_windup() -> float:
	return 0.68

func melee_recovery() -> float:
	return 1.05

func melee_damage() -> int:
	return 23

func melee_speed() -> float:
	return 58.0

func _physics_process(dt: float) -> void:
	blocked_left = maxf(0.0, blocked_left - dt)
	# Switch to the player's direction only through the normal AI.
	super._physics_process(dt)

func animation_sample() -> Array:
	if guarding() or blocked_left > 0.0 and hp > 0:
		return [SHIELD, Art.loop(SHIELD, art_time, 7)]
	return super.animation_sample()

func _draw_body(tint: Color = Color.WHITE) -> void:
	var sample := animation_sample()
	Art.draw_frame(self, sample[0], sample[1], facing, Vector2(75,101), 0.85, tint * Color("#eac27d"))
	if guarding():
		draw_arc(Vector2(facing * 12, -7), 15, -PI/2 if facing > 0 else PI/2, PI/2 if facing > 0 else PI*1.5, 10, Color("#ffcc76"), 1.5)
	if blocked_left > 0 and hp > 0:
		for i in range(5):
			var pos := Vector2(facing*(14+i*3), -12+i*4)
			draw_line(pos,pos+Vector2(facing*8,-6),Color(1,0.81,0.33,blocked_left/0.22),2)
