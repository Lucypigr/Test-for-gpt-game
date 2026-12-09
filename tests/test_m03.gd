extends SceneTree

const Enemy := preload("res://dummy.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func frames(n: int) -> void:
	for i in range(n):
		await physics_frame

func check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func wait_for_state(enemy, wanted: int, limit: int) -> bool:
	for i in range(limit):
		if enemy.state == wanted:
			return true
		await physics_frame
	return false

func _run() -> void:
	var world = load("res://main.tscn").instantiate()
	world.single_room_mode = true
	root.add_child(world)
	await frames(10)
	var p = world.player
	var e = world.enemies[0]
	var far = world.enemies[2]
	check(world.alive_count == 3 and e.ai_enabled, "three real enemies spawn")
	var start: float = e.position.x
	await frames(25)
	check(e.position.x < start - 10.0, "enemy chases nearby player")
	check(far.state == Enemy.State.IDLE, "distant enemy does not aggro")
	check(await wait_for_state(e, Enemy.State.WINDUP, 140), "enemy telegraphs before damage")
	check(p.combat.hp == 100, "windup does not damage immediately")
	var before: int = p.combat.hp
	p.position.x = 28
	await frames(32)
	check(p.combat.hp == before, "leaving reach avoids enemy attack")
	check(e.state == Enemy.State.RECOVER, "attack enters recovery")
	p.position.x = e.position.x - 24
	p.position.y = e.position.y
	check(await wait_for_state(e, Enemy.State.WINDUP, 100), "enemy can attack again")
	await frames(32)
	check(p.combat.hp == 86, "standing in reach takes one hit")
	await frames(15)
	check(p.combat.hp == 86, "recovery prevents multi-hit")
	# Trigger a real player hit during enemy windup and verify interruption.
	check(await wait_for_state(e, Enemy.State.WINDUP, 100), "enemy starts third windup")
	Input.action_press("move_right")
	await frames(2)
	Input.action_release("move_right")
	Input.action_press("attack")
	await frames(5)
	Input.action_release("attack")
	check(e.hp < 51 and e.state == Enemy.State.RECOVER, "player strike interrupts windup")
	# Lethal hit must persist until retry.
	p.combat.hurt_left = 0.0
	check(p.receive_damage(100), "lethal damage applied")
	await frames(4)
	check(world.run_state == "defeat" and p.defeated and p.combat.hp == 0, "death stays until retry")
	var dead_position: Vector2 = p.position
	Input.action_press("move_right")
	await frames(8)
	Input.action_release("move_right")
	check(p.position.distance_to(dead_position) < 0.1, "defeated player cannot move")
	var retry := InputEventScreenTouch.new()
	retry.index = 0
	retry.position = world.hud.retry_rect().get_center()
	retry.pressed = true
	root.push_input(retry, true)
	await frames(8)
	check(world.run_state == "active" and p.combat.hp == 100 and not p.defeated, "touch retry restores player")
	check(world.attempt == 2 and world.alive_count == 3 and world.enemies[0].hp == 51, "retry restores enemy roster")
	# Use the same damage path as combat for all remaining targets.
	for enemy in world.enemies:
		enemy.receive_hit(100, 1.0, 0.0)
	await frames(3)
	check(world.run_state == "cleared" and world.alive_count == 0 and p.run_locked, "all enemies defeated clears encounter")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_R
	key.pressed = true
	root.push_input(key, true)
	await frames(4)
	check(world.run_state == "active" and world.attempt == 3 and world.alive_count == 3, "keyboard retry after victory")
	print("M03 failures: ", failures)
	quit(0 if failures == 0 else 1)
