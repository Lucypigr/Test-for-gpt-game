extends Control

const Upgrades := preload("res://upgrades.gd")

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
	if is_instance_valid(world) and is_instance_valid(world.boss):
		queue_redraw()
	if is_instance_valid(player) and player.combat.skill != "":
		queue_redraw()
	if is_instance_valid(player) and displayed_hp != player.combat.hp:
		displayed_hp = player.combat.hp
		queue_redraw()
	if is_instance_valid(world) and (displayed_count != world.alive_count or displayed_state != world.run_state):
		displayed_count = world.alive_count
		displayed_state = world.run_state
		queue_redraw()

func centers() -> Array[Vector2]:
	return [Vector2(42, size.y - 39), Vector2(98, size.y - 39), Vector2(size.x - 44, size.y - 39), Vector2(size.x - 105, size.y - 39), Vector2(size.x - 44, size.y - 104), Vector2(size.x - 105, size.y - 104)]

func retry_rect() -> Rect2:
	return Rect2(size * 0.5 + Vector2(-82, 30), Vector2(164, 40))

func reset_controls() -> void:
	fingers.clear()
	mouse_down = false
	_update_controls()

func route_rect(index: int) -> Rect2:
	return Rect2(size * 0.5 + Vector2(-245 + index * 252, -35), Vector2(238, 132))

func reward_rect(index: int) -> Rect2:
	return Rect2(size * 0.5 + Vector2(-279 + index * 186, -57), Vector2(174, 154))

func _input(event: InputEvent) -> void:
	if is_instance_valid(world) and world.run_state != "active":
		var point := Vector2(-100, -100)
		var pressed := false
		var key := 0
		if event is InputEventKey:
			pressed = event.pressed and not event.echo
			key = event.physical_keycode
		elif event is InputEventScreenTouch:
			pressed = event.pressed and not event.canceled
			point = event.position
		elif event is InputEventMouseButton:
			pressed = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
			point = event.position
		if pressed:
			if world.run_state == "reward":
				for i in range(3):
					if key == [KEY_1, KEY_2, KEY_3][i] or reward_rect(i).has_point(point):
						world.select_reward(i)
						get_viewport().set_input_as_handled()
						break
			elif world.run_state == "route":
				for i in range(2):
					if key == [KEY_1, KEY_2][i] or route_rect(i).has_point(point):
						world.select_route(i)
						get_viewport().set_input_as_handled()
						break
			elif key == KEY_R or retry_rect().has_point(point):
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
	var active := [false, false, false, false, false, false]
	var points := fingers.values()
	if mouse_down:
		points.append(mouse_pos)
	var c := centers()
	for point in points:
		for i in range(6):
			if point.distance_to(c[i]) <= RADIUS + 4.0:
				active[i] = true
	player.touch_left = active[0]
	player.touch_right = active[1]
	player.touch_jump = active[2]
	player.touch_attack = active[3]
	player.touch_dash = active[4]
	player.touch_skill = active[5]
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(15, 22), "ASHBOUND", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#e6c6ac"))
	draw_string(font, Vector2(15, 36), "%s  /  M06" % String(world.current_room.get("title", "Cemetery")).to_upper() if is_instance_valid(world) else "CEMETERY", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#9b93a2"))
	draw_string(font, Vector2(15, 49), "A/D move   SPACE jump   J strike   K dash   L skill", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#9b93a2"))
	if is_instance_valid(world):
		draw_string(font, Vector2(size.x - 170, 22), "FOES  %d / %d" % [world.alive_count, world.enemies.size()], HORIZONTAL_ALIGNMENT_RIGHT, 154, 14, Color("#e6c6ac"))
		draw_string(font, Vector2(size.x - 170, 39), "ROOM %d/4  |  EMBERS %d" % [world.room_depth, world.embers], HORIZONTAL_ALIGNMENT_RIGHT, 154, 10, Color("#b2a2b6"))
	if is_instance_valid(world):
		for i in range(3):
			draw_line(Vector2(size.x * 0.5 - 39 + i * 26, 23), Vector2(size.x * 0.5 - 13 + i * 26, 23), Color("#655365"), 2.0)
		for i in range(4):
			var marker := Vector2(size.x * 0.5 - 39 + i * 26, 23)
			draw_circle(marker, 5.0, Color("#e6c6ac") if i < world.room_depth else Color("#382a3b"))
			draw_arc(marker, 5.0, 0, TAU, 12, Color("#b99379"), 1.0)
	if is_instance_valid(world) and is_instance_valid(world.boss) and world.run_state == "active":
		var boss = world.boss
		var bar := Rect2(size.x * 0.5 - 105, 105, 210, 7)
		var accent := Color("#f17b76") if boss.phase == 2 else Color("#c9a2ba")
		draw_string(font, bar.position + Vector2(0, -5), "GRAVE WARDEN  /  PHASE %d" % boss.phase, HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 11, accent)
		draw_rect(bar, Color("#2e202d"))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(boss.hp) / boss.max_hp, bar.size.y)), accent)
		draw_rect(bar, Color("#8c685f"), false, 1)
	var c := centers()
	var active := [false, false, false, false, false, false]
	if is_instance_valid(player):
		active = [player.touch_left, player.touch_right, player.touch_jump, player.touch_attack, player.touch_dash, player.touch_skill]
		draw_rect(Rect2(15, 55, 100, 5), Color("#332631"))
		draw_rect(Rect2(15, 55, player.combat.hp, 5), Color("#c96962"))
		var weapon_name: String = Upgrades.ITEMS[player.combat.weapon]["name"]
		var skill_name: String = "No skill" if player.combat.skill == "" else Upgrades.ITEMS[player.combat.skill]["name"]
		draw_string(font, Vector2(15, 73), "%s  |  %s" % [weapon_name, skill_name], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#e6c6ac"))
		var relic_text := ""
		for item in player.combat.relics:
			relic_text += "%s x%d  " % [Upgrades.ITEMS[item]["name"], player.combat.relics[item]]
		draw_string(font, Vector2(15, 86), relic_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#b8d5b0"))
	for i in range(6):
		draw_circle(c[i], RADIUS, Color(0.2, 0.19, 0.25, 0.88 if active[i] else 0.56))
		draw_arc(c[i], RADIUS, 0, TAU, 32, Color("#9b93a2"), 1.0, true)
		if i >= 3:
			var label: String = ["STRIKE", "DASH", "SKILL"][i - 3]
			var color := Color("#e6c6ac")
			if i == 5 and is_instance_valid(player):
				if player.combat.skill == "":
					label = "LOCKED"
					color = Color("#8b8393")
				elif player.combat.skill_cooldown > 0.0:
					label = "%.1fs" % player.combat.skill_cooldown
					draw_arc(c[i], RADIUS - 3, -PI / 2, -PI / 2 + TAU * (1.0 - player.combat.skill_cooldown / player.combat.skill_interval()), 32, Color("#c9a6fa"), 2.5, true)
				else:
					color = Color("#c9a6fa")
			draw_string(font, c[i] + Vector2(-19, 4), label, HORIZONTAL_ALIGNMENT_CENTER, 38, 10, color)
			continue
		var dir: Vector2 = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP][i]
		var tip := c[i] + dir * 9.0
		var back := c[i] - dir * 6.0
		var side := dir.orthogonal() * 8.0
		draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), Color("#e6c6ac"))


	if is_instance_valid(world) and world.run_state != "active":
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.025, 0.07, 0.91))
		var center := size * 0.5
		if world.run_state == "reward":
			draw_string(font, center + Vector2(-280, -110), "CHOOSE A BOON", HORIZONTAL_ALIGNMENT_CENTER, 560, 25, Color("#ffd293"))
			draw_string(font, center + Vector2(-280, -83), "Choose one reward before your next room", HORIZONTAL_ALIGNMENT_CENTER, 560, 12, Color("#e6c6ac"))
			for i in range(world.reward_options.size()):
				var item: Dictionary = Upgrades.ITEMS[world.reward_options[i]]
				var rect := reward_rect(i)
				var accent: Color = [Color("#edb984"), Color("#c9a6fa"), Color("#b8d5b0")][i]
				draw_rect(rect, Color("#302537"))
				draw_rect(rect, accent, false, 1.5)
				draw_string(font, rect.position + Vector2(10, 22), "%d / %s" % [i + 1, item.kind], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, accent)
				var symbol := rect.position + Vector2(rect.size.x * 0.5, 43)
				draw_colored_polygon(PackedVector2Array([symbol + Vector2(0, -11), symbol + Vector2(9, 0), symbol + Vector2(0, 11), symbol + Vector2(-9, 0)]), accent)
				draw_string(font, rect.position + Vector2(0, 72), item.name, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 15, Color("#fff0dc"))
				var lines: PackedStringArray = String(item.desc).split("|")
				for line in range(lines.size()):
					draw_string(font, rect.position + Vector2(0, 91 + line * 14), lines[line], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 10, Color("#e6c6ac"))
				draw_string(font, rect.position + Vector2(0, 143), "TAP / KEY %d" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 10, accent)
			return
		if world.run_state == "route":
			draw_string(font, center + Vector2(-240, -104), "CHOOSE YOUR PATH", HORIZONTAL_ALIGNMENT_CENTER, 480, 25, Color("#ffd293"))
			draw_string(font, center + Vector2(-240, -79), "Room %d cleared  |  HP %d / 100  |  Embers %d" % [world.room_depth, player.combat.hp, world.embers], HORIZONTAL_ALIGNMENT_CENTER, 480, 12, Color("#e6c6ac"))
			for i in range(world.route_options.size()):
				var option: Dictionary = world.route_options[i]
				var rect := route_rect(i)
				var elite: bool = option["kind"] in ["elite", "boss_elite"]
				var is_boss: bool = String(option["kind"]).begins_with("boss")
				var accent := Color("#ed8274") if elite else Color("#b8d5b0")
				draw_rect(rect, Color("#322333") if elite else Color("#26332f"))
				draw_rect(rect, accent, false, 1.5)
				draw_string(font, rect.position + Vector2(12, 23), "%d  /  %s" % [i + 1, ("ELITE BOSS" if elite else "BOSS") if is_boss else ("ELITE" if elite else "COMBAT")], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, accent)
				draw_string(font, rect.position + Vector2(12, 49), String(option["title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#fff0dc"))
				draw_string(font, rect.position + Vector2(12, 76), "Warden  |  %d HP" % option["hp"] if is_boss else "%d foes  |  %d HP each" % [option["points"].size(), option["hp"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#e6c6ac"))
				draw_string(font, rect.position + Vector2(12, 98), "Clear: +%d embers, +%d HP" % [option["embers"], option["heal"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, accent)
				draw_string(font, rect.position + Vector2(12, 119), "TAP / KEY %d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#b2a2b6"))
			return
		var win: bool = world.run_state == "cleared"
		draw_string(font, center + Vector2(-160, -40), "RUN CLEARED" if win else "YOU FELL", HORIZONTAL_ALIGNMENT_CENTER, 320, 25, Color("#ffd293") if win else Color("#f07b76"))
		draw_string(font, center + Vector2(-210, -12), "Room %d/4  |  Embers %d  |  Attempt %d" % [world.room_depth, world.embers, world.attempt], HORIZONTAL_ALIGNMENT_CENTER, 420, 13, Color("#e6c6ac"))
		draw_string(font, center + Vector2(-210, 9), "Begin a new route" if win else "The cemetery awaits your return.", HORIZONTAL_ALIGNMENT_CENTER, 420, 12, Color("#b2a2b6"))
		draw_rect(retry_rect(), Color("#513245"))
		draw_rect(retry_rect(), Color("#d7a77e"), false, 1.5)
		draw_string(font, retry_rect().position + Vector2(0, 25), "RETRY / R", HORIZONTAL_ALIGNMENT_CENTER, retry_rect().size.x, 15, Color("#fff0dc"))
