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

func _run() -> void:
	var world = load("res://main.tscn").instantiate()
	world.training_mode = true
	root.add_child(world)
	await frames(20)
	var p = world.player
	check(p.is_on_floor(), "spawn settles on floor")
	check(world.camera.enabled and world.camera.position_smoothing_enabled, "camera smoothing enabled")
	var start: Vector2 = p.position
	Input.action_press("move_right")
	await frames(30)
	Input.action_release("move_right")
	await frames(12)
	check(p.position.x > start.x + 50.0, "keyboard moves right")
	check(absf(p.velocity.x) < 1.0, "release stops movement")
	var floor_y: float = p.position.y
	Input.action_press("jump")
	await frames(10)
	check(p.position.y < floor_y - 20.0, "jump rises")
	Input.action_release("jump")
	await frames(50)
	check(p.is_on_floor() and absf(p.position.y - floor_y) < 1.0, "jump lands")
	var x_before: float = p.position.x
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = world.hud.centers()[0]
	touch.pressed = true
	root.push_input(touch, true)
	await frames(28)
	check(p.position.x < x_before - 35.0, "touch moves left")
	touch = InputEventScreenTouch.new()
	touch.index = 0
	touch.position = world.hud.centers()[0]
	touch.pressed = false
	root.push_input(touch, true)
	await frames(12)
	check(not p.touch_left and absf(p.velocity.x) < 1.0, "touch release stops")
	Input.action_press("move_left")
	await frames(120)
	Input.action_release("move_left")
	await frames(5)
	check(p.position.x >= 24.0 and p.position.x <= 27.0, "world wall blocks player")
	print("M01 failures: ", failures)
	quit(0 if failures == 0 else 1)
