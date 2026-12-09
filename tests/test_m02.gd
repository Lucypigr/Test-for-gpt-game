extends SceneTree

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

func press(action: String, count: int = 2) -> void:
	Input.action_press(action)
	await frames(count)
	Input.action_release(action)

func _run() -> void:
	var world = load("res://main.tscn").instantiate()
	world.training_mode = true
	root.add_child(world)
	await frames(20)
	var p = world.player
	var target = get_nodes_in_group("damageable")[0]
	p.position.x = 158
	await frames(3)
	await press("attack")
	await frames(7)
	check(target.hp == 78, "strike hits once for 12")
	await press("attack")
	await frames(20)
	check(p.combat.stage == 2, "queued second combo")
	await press("attack")
	await frames(22)
	check(p.combat.stage == 3, "queued third combo")
	await frames(28)
	check(p.combat.stage == 0, "combo ends")
	check(target.hp == 39, "all three combo hits deal damage once")
	var start: float = p.position.x
	await press("dash")
	check(p.combat.dash_left > 0.0, "dash starts")
	check(not p.receive_damage(20), "dash grants invulnerability")
	await frames(14)
	check(p.position.x > start + 50.0, "dash displaces player")
	check(p.receive_damage(20) and p.combat.hp == 80, "damage updates health outside dash")
	check(not p.receive_damage(20), "hurt immunity prevents repeated damage")
	print("M02 failures: ", failures)
	quit(0 if failures == 0 else 1)
