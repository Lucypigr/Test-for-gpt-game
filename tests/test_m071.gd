extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS: ", label)
	else:
		failures += 1
		push_error("FAIL: " + label)

func frames(n: int) -> void:
	for i in range(n):
		await physics_frame

func touch(id: int, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = point
	event.pressed = pressed
	root.push_input(event, true)

func _run() -> void:
	var world = load("res://main.tscn").instantiate()
	world.training_mode = true
	root.add_child(world)
	await frames(20)
	var p = world.player
	var hud = world.hud
	var c: Array[Vector2] = hud.centers()
	var fits := true
	for i in range(c.size()):
		fits = fits and c[i].x >= hud.RADIUS and c[i].x <= hud.size.x - hud.RADIUS and c[i].y >= hud.RADIUS and c[i].y <= hud.size.y - hud.RADIUS
		for j in range(i+1,c.size()):
			fits = fits and c[i].distance_to(c[j]) > hud.HIT_RADIUS * 2.0
	check(fits and hud.RADIUS == 32, "larger touch controls fit without overlap")
	check(hud.button_at(c[3]+Vector2(34,0)) == 3, "expanded touch target accepts edge")
	check(hud.button_at((c[3]+c[2])*0.5) == -1, "gap does not trigger either control")
	touch(0,c[1],true)
	touch(1,c[3],true)
	check(p.touch_right and p.touch_attack and not p.touch_jump and not p.touch_dash, "two fingers select independent actions")
	await frames(3)
	check(p.combat.stage > 0 and p.velocity.x > 0, "movement and attack register together")
	touch(1,c[3],false)
	check(p.touch_right and not p.touch_attack, "release attack preserves movement")
	touch(0,c[1],false)
	await frames(40)
	touch(2,c[3],true)
	touch(2,c[3],false)
	check(not p.touch_attack, "quick tap released before physics")
	await frames(2)
	check(p.combat.stage > 0, "quick attack tap is captured")
	await frames(35)
	p.combat.dash_cooldown = 0
	touch(3,c[4],true)
	touch(3,c[4],false)
	await frames(2)
	check(p.combat.dash_left > 0, "quick dash tap is captured")
	await frames(45)
	touch(4,c[2],true)
	touch(4,c[2],false)
	await frames(2)
	check(p.velocity.y < 0, "quick jump tap is captured")
	await frames(50)
	touch(5,c[3],true)
	touch(5,c[3],false)
	hud.reset_controls()
	await frames(2)
	check(p.combat.stage == 0 and p.touch_edges == 0, "reset cancels queued taps")
	check(is_instance_valid(world.sky_layer) and world.sky_layer.z_index < world.grave_layer.z_index and world.grave_layer.z_index < 0, "parallax layers behind gameplay")
	var count: int = world.terrain_draw_count
	p.position.x = 600
	await frames(90)
	check(world.terrain_draw_count == count, "camera motion does not rebuild static terrain commands")
	check(world.sky_layer.position.x > 100 and is_equal_approx(world.mountain_layer.position.x, world.sky_layer.position.x * 0.74) and is_equal_approx(world.grave_layer.position.x, world.sky_layer.position.x * 0.37), "camera-relative parallax proportions maintained")
	check(hud.fps_label.text.begins_with("FPS "), "FPS diagnostic present")
	var old_width: int = world.room_width
	world.training_mode = false
	world.current_room = world.route_generator.next_options(1)[0]
	world._build_terrain()
	await frames(4)
	check(world.room_width != old_width and world.terrain_draw_count > count, "room rebuild invalidates static terrain")
	print("M07.1 failures: ", failures)
	quit(0 if failures == 0 else 1)
