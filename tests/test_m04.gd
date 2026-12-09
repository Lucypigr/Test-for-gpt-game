extends SceneTree

const Route := preload("res://room_route.gd")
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

func clear_room(world) -> void:
	for enemy in world.enemies:
		enemy.receive_hit(999, 1.0, 0.0)
	await frames(4)

func key(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event, true)

func _run() -> void:
	var g1 := Route.new()
	var g2 := Route.new()
	g1.begin(12345)
	g2.begin(12345)
	check(g1.next_options(1) == g2.next_options(1), "same seed produces same branch options")
	var layouts: Dictionary = {}
	for seed in range(24):
		g1.begin(seed)
		for option in g1.next_options(1):
			layouts[JSON.stringify(option)] = true
	check(layouts.size() > 8, "seeds produce varied room plans")
	var world = load("res://main.tscn").instantiate()
	world.seed_override = 12345
	world.upgrades_enabled = false # Isolate the original route-only fixture.
	root.add_child(world)
	await frames(10)
	var p = world.player
	check(world.room_depth == 1 and world.embers == 0 and world.alive_count == 3, "run starts in entrance")
	check(not world.select_route(0), "cannot skip combat")
	p.combat.hp = 61
	await clear_room(world)
	check(world.run_state == "route" and world.route_options.size() == 2, "clear offers two paths")
	check(world.embers == 3 and p.combat.hp == 61 and p.run_locked, "entrance rewards granted once and input locked")
	await frames(6)
	check(world.embers == 3, "clear reward not repeated")
	var normal: Dictionary = world.route_options[0].duplicate(true)
	var elite: Dictionary = world.route_options[1].duplicate(true)
	check(normal.kind == "combat" and elite.kind == "elite" and elite.hp > normal.hp and elite.embers > normal.embers, "elite path has higher risk and reward")
	check(not world.select_route(7), "invalid route refused")
	var press := InputEventScreenTouch.new()
	press.index = 1
	press.position = world.hud.route_rect(1).get_center()
	press.pressed = true
	root.push_input(press, true)
	await frames(8)
	check(world.run_state == "active" and world.room_depth == 2 and world.current_room == elite, "touch selects actual elite room")
	check(p.combat.hp == 61 and not p.run_locked, "health carries across room transition")
	check(world.enemies.size() == elite.points.size() and world.enemies[0].hp == elite.hp, "selected room spawns correct enemy roster")
	check(world.camera.limit_right == elite.width and world.room_rects[0].size.x == elite.width and world.terrain_bodies.size() == world.room_rects.size(), "room terrain and camera bounds rebuilt")
	check(world.route_history.size() == 2 and not world.select_route(0), "route history recorded; double select blocked")
	await clear_room(world)
	check(world.run_state == "route" and p.combat.hp == 81 and world.embers == 3 + elite.embers, "elite clear grants advertised rewards")
	var third: Dictionary = world.route_options[0].duplicate(true)
	key(KEY_1)
	await frames(6)
	check(world.current_room == third and world.room_depth == 3, "keyboard selects normal branch")
	await clear_room(world)
	check(world.run_state == "route" and world.room_depth == 3, "third room offers final branch")
	key(KEY_2)
	await frames(6)
	check(world.room_depth == 4 and world.run_state == "active", "fourth room starts")
	await clear_room(world)
	check(world.run_state == "cleared" and world.route_options.is_empty() and world.route_history.size() == 4, "run ends only after fourth room")
	key(KEY_R)
	await frames(6)
	check(world.run_state == "active" and world.room_depth == 1 and world.embers == 0 and p.combat.hp == 100, "retry resets entire run")
	check(world.attempt == 2 and world.route_history.size() == 1, "retry resets history and increments attempt")
	print("M04 failures: ", failures)
	quit(0 if failures == 0 else 1)
