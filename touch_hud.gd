extends Control

var player: CharacterBody2D
var world: Node2D
var fingers: Dictionary = {}
var mouse_down := false
var mouse_pos := Vector2.ZERO
const RADIUS := 24.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

var displayed_hp := -1
var displayed_count := -1
var displayed_state := ""

func _process(_dt: float) -> void:
	if is_instance_valid(player) and displayed_hp != player.combat.hp:
		displayed_hp = player.combat.hp
		queue_redraw()
	if is_instance_valid(world) and (displayed_count != world.alive_count or displayed_state != world.run_state):
		displayed_count = world.alive_count
		displayed_state = world.run_state
		queue_redraw()

func centers() -> Array[Vector2]:
	return [Vector2(42, size.y - 39), Vector2(98, size.y - 39), Vector2(size.x - 44, size.y - 39), Vector2(size.x - 105, size.y - 39), Vector2(size.x - 44, size.y - 104)]

func retry_rect() -> Rect2:
	return Rect2(size * 0.5 + Vector2(-82, 30), Vector2(164, 40))

func reset_controls() -> void:
	fingers.clear()
	mouse_down = false
	_update_controls()

func _input(event: InputEvent) -> void:
	if is_instance_valid(world) and world.run_state != "active":
		var retry := false
		if event is InputEventKey:
			retry = event.pressed and not event.echo and event.physical_keycode == KEY_R
		elif event is InputEventScreenTouch:
			retry = event.pressed and not event.canceled and retry_rect().has_point(event.position)
		elif event is InputEventMouseButton:
			retry = event.pressed and event.button_index == MOUSE_BUTTON_LEFT and retry_rect().has_point(event.position)
		if retry:
			world.restart_run()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			fingers[event.index] = event.position
		else:
			fingers.erase(event.index)
	elif event is InputEventScreenDrag:
		if fingers.has(event.index):
			fingers[event.index] = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		mouse_down = event.pressed
		mouse_pos = event.position
	elif event is InputEventMouseMotion and mouse_down:
		mouse_pos = event.position
	else:
		return
	_update_controls()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		fingers.clear()
		mouse_down = false
		_update_controls()

func _update_controls() -> void:
	if not is_instance_valid(player):
		return
	var active := [false, false, false, false, false]
	var points := fingers.values()
	if mouse_down:
		points.append(mouse_pos)
	var c := centers()
	for point in points:
		for i in range(5):
			if point.distance_to(c[i]) <= RADIUS + 4.0:
				active[i] = true
	player.touch_left = active[0]
	player.touch_right = active[1]
	player.touch_jump = active[2]
	player.touch_attack = active[3]
	player.touch_dash = active[4]
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(15, 22), "ASHBOUND", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#e6c6ac"))
	draw_string(font, Vector2(15, 36), "HOLLOW CEMETERY  /  M03", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#9b93a2"))
	draw_string(font, Vector2(15, 49), "A/D move   SPACE jump   J strike   K dash", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#9b93a2"))
	if is_instance_valid(world):
		draw_string(font, Vector2(size.x - 170, 22), "FOES  %d / %d" % [world.alive_count, world.enemies.size()], HORIZONTAL_ALIGNMENT_RIGHT, 154, 14, Color("#e6c6ac"))
		draw_string(font, Vector2(size.x - 170, 39), "ATTEMPT  %d" % world.attempt, HORIZONTAL_ALIGNMENT_RIGHT, 154, 10, Color("#b2a2b6"))
	var c := centers()
	var active := [false, false, false, false, false]
	if is_instance_valid(player):
		active = [player.touch_left, player.touch_right, player.touch_jump, player.touch_attack, player.touch_dash]
		draw_rect(Rect2(15, 55, 100, 5), Color("#332631"))
		draw_rect(Rect2(15, 55, player.combat.hp, 5), Color("#c96962"))
	for i in range(5):
		draw_circle(c[i], RADIUS, Color(0.2, 0.19, 0.25, 0.88 if active[i] else 0.56))
		draw_arc(c[i], RADIUS, 0, TAU, 32, Color("#9b93a2"), 1.0, true)
		if i >= 3:
			draw_string(font, c[i] + Vector2(-19, 4), "STRIKE" if i == 3 else "DASH", HORIZONTAL_ALIGNMENT_CENTER, 38, 10, Color("#e6c6ac"))
			continue
		var dir: Vector2 = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP][i]
		var tip := c[i] + dir * 9.0
		var back := c[i] - dir * 6.0
		var side := dir.orthogonal() * 8.0
		draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), Color("#e6c6ac"))


	if is_instance_valid(world) and world.run_state != "active":
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.025, 0.07, 0.82))
		var center := size * 0.5
		var win: bool = world.run_state == "cleared"
		draw_string(font, center + Vector2(-160, -26), "AREA CLEARED" if win else "YOU FELL", HORIZONTAL_ALIGNMENT_CENTER, 320, 25, Color("#ffd293") if win else Color("#f07b76"))
		draw_string(font, center + Vector2(-160, -1), "All foes defeated.  Run again?" if win else "The cemetery awaits your return.", HORIZONTAL_ALIGNMENT_CENTER, 320, 12, Color("#e6c6ac"))
		draw_rect(retry_rect(), Color("#513245"))
		draw_rect(retry_rect(), Color("#d7a77e"), false, 1.5)
		draw_string(font, retry_rect().position + Vector2(0, 25), "RETRY / R", HORIZONTAL_ALIGNMENT_CENTER, retry_rect().size.x, 15, Color("#fff0dc"))
