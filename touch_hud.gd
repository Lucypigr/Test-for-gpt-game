extends Control

const ArsenalFont := preload("res://arsenal_font.gd")
const ForgeFont := preload("res://forge_font.gd")
const GearRoll := preload("res://gear_roll.gd")
const GearFont := preload("res://gear_font.gd")
const Upgrades := preload("res://upgrades.gd")
const ChineseFont := preload("res://ui_font_zh.gd")
const MetaFont := preload("res://meta_font.gd")
const BuildFont := preload("res://build_font.gd")
const ChapterFont := preload("res://chapter_font.gd")
const WeaponFont := preload("res://weapon_font.gd")
const ElementFont := preload("res://element_font.gd")
const SideFont := preload("res://side_font.gd")
const Meta := preload("res://meta_progress.gd")
var zh_font: FontFile

var player: CharacterBody2D
var world: Node2D
var fingers: Dictionary = {}
var mouse_down := false
var mouse_pos := Vector2.ZERO
const RADIUS := 32.0
const HIT_RADIUS := 37.0
var active_buttons: Array[bool] = [false, false, false, false, false, false]
var fps_label: Label
var fps_timer := 0.0
var display_signature: Array = []

func _ready() -> void:
	zh_font = ChineseFont.create_font()
	zh_font.fallbacks = [MetaFont.create_font(), BuildFont.create_font(), ChapterFont.create_font(), WeaponFont.create_font(), ElementFont.create_font(), SideFont.create_font(), GearFont.create_font(), ForgeFont.create_font(), ArsenalFont.create_font()]
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	fps_label = Label.new()
	fps_label.name = "FPS"
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_label.add_theme_font_size_override("font_size", 9)
	fps_label.add_theme_color_override("font_color", Color("#b2a2b6"))
	add_child(fps_label)
	fps_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	fps_label.position = Vector2(size.x - 72, 42)
	fps_label.text = "FPS --"
	resized.connect(func(): fps_label.position = Vector2(size.x - 72, 42))

func _process(dt: float) -> void:
	fps_timer += dt
	if fps_timer >= 0.5:
		fps_timer = 0.0
		fps_label.text = "FPS %d" % Engine.get_frames_per_second()
	if not is_instance_valid(world) or not is_instance_valid(player):
		return
	var combat = player.combat
	var boss_hp := -1
	var boss_phase := -1
	if is_instance_valid(world.boss):
		boss_hp = world.boss.hp
		boss_phase = world.boss.phase
	# Redraw only when visible values change; the cooldown is displayed in tenths.
	var signature: Array = [combat.hp, combat.max_hp, combat.weapon, combat.skill, combat.weapon_rank, combat.skill_rank, ceili(combat.skill_cooldown * 10.0), combat.relics.hash(), combat.weapon_roll.hash(), combat.skill_roll.hash(), world.alive_count, world.run_state, world.chapter, world.room_depth, world.embers, world.gold, world.side_available, boss_hp, boss_phase, world.meta_open, world.checkpoint_failed]
	if world.expedition != null and world.run_state == "active":
		var survey = world.expedition
		signature.append_array([survey.visited.hash(),survey.activated.hash(),survey.cache_claimed,int(player.position.x / 24),survey.near_cache(player.position),survey.near_exit(player.position),survey.near_stone(player.position),survey.near_elite_exit(player.position),survey.near_merchant(player.position),survey.merchant_used])
	if signature != display_signature:
		display_signature = signature
		queue_redraw()

func centers() -> Array[Vector2]:
	return [Vector2(44, size.y - 43), Vector2(122, size.y - 43), Vector2(size.x - 44, size.y - 43), Vector2(size.x - 122, size.y - 43), Vector2(size.x - 44, size.y - 121), Vector2(size.x - 122, size.y - 121)]

func button_at(point: Vector2) -> int:
	var closest := -1
	var best := HIT_RADIUS * HIT_RADIUS
	var c := centers()
	for i in range(c.size()):
		var d := point.distance_squared_to(c[i])
		if d <= best:
			best = d
			closest = i
	return closest

func continue_rect() -> Rect2:
	return Rect2(size * 0.5 + Vector2(-182, 30), Vector2(176, 40))

func retry_rect() -> Rect2:
	if is_instance_valid(world) and world.can_continue():
		return Rect2(size * 0.5 + Vector2(6, 30), Vector2(176, 40))
	return Rect2(size * 0.5 + Vector2(-82, 30), Vector2(164, 40))

func meta_button() -> Rect2:
	return Rect2(size * 0.5 + Vector2(-82, 79), Vector2(164, 34))

func meta_card(index: int) -> Rect2:
	return Rect2(size * 0.5 + Vector2(-276 + (index % 3) * 186, -80 + int(index / 3.0) * 102), Vector2(174, 92))

func meta_back() -> Rect2:
	return Rect2(size * 0.5 + Vector2(-82, 132), Vector2(164, 32))

func reset_controls() -> void:
	fingers.clear()
	mouse_down = false
	_update_controls()
	if is_instance_valid(player):
		player.clear_touch_edges()

func route_rect(index: int) -> Rect2:
	return Rect2(size * 0.5 + Vector2(-245 + index * 252, -35), Vector2(238, 132))

func side_entry_rect() -> Rect2:
	return Rect2(size * 0.5 + Vector2(-245, 108), Vector2(490, 42))

func side_card(index: int) -> Rect2:
	return Rect2(size * 0.5 + Vector2(-246 + (index % 2) * 250, -90 + int(index / 2.0) * 90), Vector2(242, 82))

func side_exit_rect() -> Rect2:
	return Rect2(size * 0.5 + Vector2(-100, 114), Vector2(200, 42))

func reward_rect(index: int) -> Rect2:
	return Rect2(size * 0.5 + Vector2(-279 + index * 186, -63), Vector2(174, 220))

func menu_rect() -> Rect2:
	return Rect2(size.x * 0.5 + 70, 8, 84, 38)

func _draw_menu() -> void:
	if not is_instance_valid(world) or not world.checkpoint_enabled:
		return
	var r := menu_rect()
	draw_rect(r, Color("#241e2b"))
	draw_rect(r, Color("#db8777") if world.checkpoint_failed else Color("#b99379"), false, 1)
	draw_string(zh_font,r.position+Vector2(0,15),"選單 / F10",HORIZONTAL_ALIGNMENT_CENTER,r.size.x,9,Color("#fff0dc"))
	draw_string(zh_font,r.position+Vector2(0,29),"存檔失敗" if world.checkpoint_failed else "自動保存",HORIZONTAL_ALIGNMENT_CENTER,r.size.x,8,Color("#db8777") if world.checkpoint_failed else Color("#c9b3b9"))

func expedition_map_rect() -> Rect2:
	return Rect2(size.x-211,65,196,46)

func expedition_action_rect() -> Rect2:
	return Rect2(size.x*0.5-65,size.y-56,130,40)

func expedition_stone_point(index: int) -> Vector2:
	var r := expedition_map_rect()
	var survey = world.expedition
	return r.position+Vector2(8+float(survey.waystones[index].x)/survey.width*(r.size.x-16),30)

func _expedition_input(event: InputEvent) -> bool:
	if not is_instance_valid(world) or world.expedition == null or world.run_state != "active":
		return false
	var point := Vector2(-100,-100)
	var key := 0
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.physical_keycode
	elif event is InputEventScreenTouch and event.pressed and not event.canceled:
		point = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		point = event.position
	else:
		return false
	var survey = world.expedition
	if key == KEY_E or expedition_action_rect().has_point(point):
		if world.expedition_interact():
			return true
	if (key == KEY_Q or expedition_action_rect().has_point(point)) and survey.near_stone(player.position) >= 0:
		var source: int = survey.near_stone(player.position)
		for offset in range(1,survey.waystones.size()):
			if world.expedition_travel((source+offset)%survey.waystones.size()):
				return true
	if expedition_map_rect().has_point(point):
		var nearest := -1
		var distance := 12.0
		for i in survey.activated:
			var d := expedition_stone_point(i).distance_to(point)
			if d < distance:
				nearest = i
				distance = d
		if nearest >= 0 and world.expedition_travel(nearest):
			return true
		return true
	return false

func _draw_expedition(font: Font) -> void:
	var survey = world.expedition
	var box := expedition_map_rect()
	draw_rect(box,Color("#191625"))
	draw_rect(box,Color("#907464"),false,1)
	draw_string(font,box.position+Vector2(6,11),"MAP %d/%d   LOOT %d/%d" % [survey.visited.size(),survey.chunks.size(),world.enemies.size()-world.alive_count,ceili(world.enemies.size()/2.0)],HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("#dfc5a8"))
	var unit: float = (box.size.x-16)/survey.chunks.size()
	for i in range(survey.chunks.size()):
		var rect := Rect2(box.position+Vector2(8+i*unit,22),Vector2(unit-2,14))
		draw_rect(rect,Color("#625167") if i in survey.visited else Color("#272331"))
		if i in survey.visited:
			draw_rect(Rect2(rect.position+Vector2(6,2),Vector2(maxf(1,unit-14),3)),Color("#a68b90"))
	for index in survey.activated:
		var stone := expedition_stone_point(index)
		draw_circle(stone,4,Color("#74e6ce"))
		draw_arc(stone,5,0,TAU,12,Color("#cffcf2"),1)
	var player_point := box.position+Vector2(8+clampf(player.position.x/survey.width,0.0,1.0)*(box.size.x-16),40)
	draw_circle(player_point,3,Color("#ffe1a2"))
	if survey.visited.has(survey.chunks.size()-1):
		draw_rect(Rect2(box.end-Vector2(13,20),Vector2(5,10)),Color("#e4ae72"))
	if int(survey.cache.x/480) in survey.visited and not survey.cache_claimed:
		var pos := box.position+Vector2(8+survey.cache.x/survey.width*(box.size.x-16),17)
		draw_circle(pos,3,Color("#edb955"))
	if survey.version >= 2:
		if int(survey.merchant.x/480) in survey.visited and not survey.merchant_used:
			draw_circle(box.position+Vector2(8+survey.merchant.x/survey.width*(box.size.x-16),17),3,Color("#8bd3b5"))
		if survey.visited.has(survey.chunks.size()-1):
			draw_circle(box.position+Vector2(8+survey.elite_exit.x/survey.width*(box.size.x-16),17),4,Color("#ff8275"))
	var label := ""
	if survey.near_cache(player.position):
		label = "E  /  +14 GOLD"
	elif survey.near_elite_exit(player.position):
		label = "E / ELITE EXIT"
	elif survey.near_merchant(player.position):
		label = "E / HEAL 10G" if world.gold >= 10 and player.combat.hp < player.combat.max_hp else "HEAL 10G"
	elif survey.near_exit(player.position):
		label = "E / NORMAL EXIT" if survey.version >= 2 else "E  /  EXIT"
	elif survey.near_stone(player.position) >= 0 and survey.activated.size() > 1:
		label = "Q  /  TRAVEL"
	if label != "":
		var button := expedition_action_rect()
		draw_rect(button,Color("#302537"))
		draw_rect(button,Color("#cfb08a"),false,1)
		draw_string(ThemeDB.fallback_font,button.position+Vector2(0,24),label,HORIZONTAL_ALIGNMENT_CENTER,button.size.x,12,Color("#ffe4b5"))

func _input(event: InputEvent) -> void:
	if is_instance_valid(world) and world.checkpoint_enabled and not world.meta_open:
		var menu_pressed := false
		if event is InputEventKey:
			menu_pressed = event.pressed and not event.echo and event.physical_keycode == KEY_F10
		elif event is InputEventScreenTouch:
			menu_pressed = event.pressed and not event.canceled and menu_rect().has_point(event.position)
		elif event is InputEventMouseButton:
			menu_pressed = event.pressed and event.button_index == MOUSE_BUTTON_LEFT and menu_rect().has_point(event.position)
		if menu_pressed:
			reset_controls()
			world.call_deferred("return_to_title")
			get_viewport().set_input_as_handled()
			return
	if _expedition_input(event):
		get_viewport().set_input_as_handled()
		return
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
			if world.meta_open:
				if key == KEY_ESCAPE or key == KEY_M or meta_back().has_point(point):
					world.toggle_meta()
				else:
					for i in range(6):
						if key == [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6][i] or meta_card(i).has_point(point):
							world.select_meta(i)
							break
				get_viewport().set_input_as_handled()
			elif world.run_state == "reward":
				for i in range(3):
					if key == [KEY_1, KEY_2, KEY_3][i] or reward_rect(i).has_point(point):
						world.select_reward(i)
						get_viewport().set_input_as_handled()
						break
			elif world.run_state == "side":
				if key == KEY_E or side_exit_rect().has_point(point):
					world.leave_side_room()
				else:
					for i in range(world.side_options.size()):
						if key == [KEY_1, KEY_2, KEY_3, KEY_4][i] or side_card(i).has_point(point):
							world.select_side(i)
							break
				get_viewport().set_input_as_handled()
			elif world.run_state == "route":
				if world.side_available != "" and (key == KEY_3 or side_entry_rect().has_point(point)):
					world.enter_side_room()
					get_viewport().set_input_as_handled()
					return
				for i in range(2):
					if key == [KEY_1, KEY_2][i] or route_rect(i).has_point(point):
						world.select_route(i)
						get_viewport().set_input_as_handled()
						break
			elif world.can_continue() and (key == KEY_C or continue_rect().has_point(point)):
				world.continue_chapter()
				get_viewport().set_input_as_handled()
			elif world.meta_enabled and (key == KEY_M or meta_button().has_point(point)):
				world.toggle_meta()
				get_viewport().set_input_as_handled()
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
		reset_controls()

func _update_controls() -> void:
	if not is_instance_valid(player):
		return
	var active: Array[bool] = [false, false, false, false, false, false]
	var points := fingers.values()
	if mouse_down:
		points.append(mouse_pos)
	for point in points:
		var index := button_at(point)
		if index >= 0:
			active[index] = true
	for i in range(2, 6):
		if active[i] and not active_buttons[i]:
			player.latch_touch(i)
	player.touch_left = active[0]
	player.touch_right = active[1]
	player.touch_jump = active[2]
	player.touch_attack = active[3]
	player.touch_dash = active[4]
	player.touch_skill = active[5]
	if active != active_buttons:
		active_buttons = active
		queue_redraw()

func _draw() -> void:
	var font := zh_font
	if font == null:
		return
	draw_string(font, Vector2(15, 22), "灰燼之誓", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#e6c6ac"))
	draw_string(font, Vector2(15, 36), ("第 %d 章  |  %s" % [world.chapter, world.current_room.get("title", "墓園")]) if is_instance_valid(world) else "墓園", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#9b93a2"))
	draw_string(font, Vector2(15, 49), "A/D 移動  空白鍵 跳躍  J 攻擊  K 衝刺  L 技能", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#9b93a2"))
	if is_instance_valid(world):
		draw_string(font, Vector2(size.x - 170, 22), "敵人  %d / %d" % [world.alive_count, world.enemies.size()], HORIZONTAL_ALIGNMENT_RIGHT, 154, 14, Color("#e6c6ac"))
		draw_string(font, Vector2(size.x - 170, 39), "房間 %d/4  |  餘燼 %d" % [world.room_depth, world.embers], HORIZONTAL_ALIGNMENT_RIGHT, 154, 10, Color("#b2a2b6"))
	if is_instance_valid(world):
		draw_string(font, Vector2(size.x * 0.5 - 55, 42), "金幣 %d" % world.gold, HORIZONTAL_ALIGNMENT_CENTER, 110, 12, Color("#e9bc77"))
		for i in range(3):
			draw_line(Vector2(size.x * 0.5 - 39 + i * 26, 23), Vector2(size.x * 0.5 - 13 + i * 26, 23), Color("#655365"), 2.0)
		for i in range(4):
			var marker := Vector2(size.x * 0.5 - 39 + i * 26, 23)
			draw_circle(marker, 5.0, Color("#e6c6ac") if i < world.room_depth else Color("#382a3b"))
			draw_arc(marker, 5.0, 0, TAU, 12, Color("#b99379"), 1.0)
	if is_instance_valid(world) and is_instance_valid(world.boss) and world.run_state == "active":
		var boss = world.boss
		var bar := Rect2(size.x * 0.5 - 105, 120, 210, 7)
		var accent := Color("#f17b76") if boss.phase == 2 else Color("#c9a2ba")
		draw_string(font, bar.position + Vector2(0, -5), ("%s  ／  第 %d 階段" % ["熔爐之王" if world.chapter == 3 else ("封印祭司" if world.chapter == 2 else "墓穴守衛"), boss.phase]), HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 11, accent)
		draw_rect(bar, Color("#2e202d"))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(boss.hp) / boss.max_hp, bar.size.y)), accent)
		draw_rect(bar, Color("#8c685f"), false, 1)
	var c := centers()
	var active := [false, false, false, false, false, false]
	if is_instance_valid(player):
		active = [player.touch_left, player.touch_right, player.touch_jump, player.touch_attack, player.touch_dash, player.touch_skill]
		draw_rect(Rect2(15, 55, 100, 5), Color("#332631"))
		draw_rect(Rect2(15, 55, 100.0 * player.combat.hp / player.combat.max_hp, 5), Color("#c96962"))
		var weapon_name: String = Upgrades.ITEMS[player.combat.weapon]["name"]
		var skill_name: String = "尚無技能" if player.combat.skill == "" else Upgrades.ITEMS[player.combat.skill]["name"]
		if player.combat.weapon_rank > 1:
			weapon_name += " +%d" % (player.combat.weapon_rank - 1)
		if player.combat.skill_rank > 1:
			skill_name += " +%d" % (player.combat.skill_rank - 1)
		var wr: Dictionary = player.combat.weapon_roll
		var sr: Dictionary = player.combat.skill_roll
		draw_string(font, Vector2(15, 73), "%s %s" % [GearRoll.NAMES[wr.grade], weapon_name], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GearRoll.COLORS[wr.grade])
		draw_string(font, Vector2(174, 73), "%s %s" % [GearRoll.NAMES[sr.grade], skill_name], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GearRoll.COLORS[sr.grade])
		draw_string(font, Vector2(15, 86), GearRoll.summary(wr), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, GearRoll.COLORS[wr.grade])
		draw_string(font, Vector2(174, 86), GearRoll.summary(sr), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, GearRoll.COLORS[sr.grade])
		var relic_text := ""
		for item in player.combat.relics:
			relic_text += "%s ×%d  " % [Upgrades.ITEMS[item]["name"], player.combat.relics[item]]
		draw_string(font, Vector2(15, 99), relic_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#b8d5b0"))
	for i in range(6):
		draw_circle(c[i], RADIUS, Color(0.34 if active[i] else 0.16, 0.24 if active[i] else 0.15, 0.31 if active[i] else 0.22, 0.94 if active[i] else 0.68))
		draw_arc(c[i], RADIUS, 0, TAU, 32, Color("#ffd293") if active[i] else Color("#bca8b8"), 2.0 if active[i] else 1.4, true)
		if i >= 2:
			var label: String = ["跳躍", "攻擊", "衝刺", "技能"][i - 2]
			var color := Color("#e6c6ac")
			if i == 5 and is_instance_valid(player):
				if player.combat.skill == "":
					label = "未解鎖"
					color = Color("#8b8393")
				elif player.combat.skill_cooldown > 0.0:
					label = "%.1f 秒" % player.combat.skill_cooldown
					draw_arc(c[i], RADIUS - 3, -PI / 2, -PI / 2 + TAU * (1.0 - player.combat.skill_cooldown / player.combat.skill_interval()), 32, Color("#c9a6fa"), 2.5, true)
				else:
					color = Color("#c9a6fa")
			draw_string(font, c[i] + Vector2(-30, 5), label, HORIZONTAL_ALIGNMENT_CENTER, 60, 14, color)
			continue
		var dir: Vector2 = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP][i]
		var tip := c[i] + dir * 12.0
		var back := c[i] - dir * 8.0
		var side := dir.orthogonal() * 10.0
		draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), Color("#e6c6ac"))


	if is_instance_valid(world) and world.run_state == "active":
		_draw_menu()
		if world.expedition != null:
			_draw_expedition(font)
	if is_instance_valid(world) and world.run_state != "active":
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.025, 0.07, 0.76 if world.run_state == "side" else 0.91))
		var center := size * 0.5
		if not world.meta_open:
			_draw_menu()
		if world.meta_open:
			_draw_meta(font)
			return
		if world.run_state == "reward":
			draw_string(font, center + Vector2(-280, -120), "選擇強化", HORIZONTAL_ALIGNMENT_CENTER, 560, 25, Color("#ffd293"))
			draw_string(font, center + Vector2(-280, -96), "選擇一項獎勵，再前往下一個房間", HORIZONTAL_ALIGNMENT_CENTER, 560, 12, Color("#e6c6ac"))
			var wr: Dictionary = player.combat.weapon_roll
			var sr: Dictionary = player.combat.skill_roll
			draw_string(font, center + Vector2(-280, -75), "武器：%s %s   |   技能：%s %s" % [GearRoll.NAMES[wr.grade], GearRoll.summary(wr), GearRoll.NAMES[sr.grade] if player.combat.skill != "" else "尚無技能", GearRoll.summary(sr)], HORIZONTAL_ALIGNMENT_CENTER, 560, 10, Color("#b2a2b6"))
			for i in range(world.reward_options.size()):
				var item: Dictionary = Upgrades.ITEMS[world.reward_options[i]]
				var rect := reward_rect(i)
				var data: Dictionary = world.reward_rolls[i] if i < world.reward_rolls.size() else {}
				var accent: Color = GearRoll.COLORS[data.grade] if not data.is_empty() else Color("#b8d5b0")
				draw_rect(rect, Color("#302537"))
				draw_rect(rect, accent, false, 1.5)
				draw_string(font, rect.position + Vector2(10, 21), "%d / %s" % [i + 1, {"WEAPON": "武器", "SKILL": "技能", "RELIC": "遺物"}[item.kind]], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, accent)
				draw_string(font, rect.position + Vector2(0, 44), item.name, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 15, Color("#fff0dc"))
				draw_string(font, rect.position + Vector2(0, 65), GearRoll.NAMES[data.grade] if not data.is_empty() else "遺物", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 14, accent)
				var lines: PackedStringArray = Upgrades.reward_description(world.reward_options[i], player.combat).split("|")
				for line in range(lines.size()):
					draw_string(font, rect.position + Vector2(0, 86 + line * 14), lines[line], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 10, Color("#e6c6ac"))
				draw_line(rect.position + Vector2(9, 120), rect.position + Vector2(rect.size.x - 9, 120), accent.darkened(0.45))
				if not data.is_empty():
					var previous: Dictionary = player.combat.weapon_roll if item.kind == "WEAPON" else player.combat.skill_roll
					draw_string(font, rect.position + Vector2(0, 135), "替換詞綴" if previous.grade > 0 else "裝備詞綴", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 10, accent)
					if data.affixes.is_empty():
						draw_string(font, rect.position + Vector2(0, 157), "無額外詞綴", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 10, Color("#b2a2b6"))
					for j in range(data.affixes.size()):
						draw_string(font, rect.position + Vector2(0, 154 + j * 15), GearRoll.DETAILS[data.affixes[j]], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 10, accent)
				draw_string(font, rect.position + Vector2(0, 207), "點選／按 %d" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 11, accent)
			return
		if world.run_state == "side":
			_draw_side(font)
			return
		if world.run_state == "route":
			draw_string(font, center + Vector2(-240, -104), "選擇前進路線", HORIZONTAL_ALIGNMENT_CENTER, 480, 25, Color("#ffd293"))
			draw_string(font, center + Vector2(-240, -79), "第 %d 房清除  |  生命 %d / %d  |  金幣 %d" % [world.room_depth, player.combat.hp, player.combat.max_hp, world.gold], HORIZONTAL_ALIGNMENT_CENTER, 480, 12, Color("#e6c6ac"))
			for i in range(world.route_options.size()):
				if world.chosen_exit >= 0 and i != world.chosen_exit:
					continue
				var option: Dictionary = world.route_options[i]
				var rect := route_rect(i)
				var elite: bool = option["kind"] in ["elite", "boss_elite"]
				var is_boss: bool = String(option["kind"]).begins_with("boss")
				var shown_enemies: int = option["points"].size()
				var shown_gold: int = world.room_gold(option)
				if world.expedition_enabled and world.expedition_version >= 2 and not is_boss:
					shown_enemies = 6+int(option.depth)
					if elite or int(option.depth) >= 3:
						shown_enemies += int(shown_enemies/2)
					shown_gold = 5+shown_enemies*3
				var accent := Color("#ed8274") if elite else Color("#b8d5b0")
				draw_rect(rect, Color("#322333") if elite else Color("#26332f"))
				draw_rect(rect, accent, false, 1.5)
				draw_string(font, rect.position + Vector2(12, 23), "%d  /  %s" % [i + 1, ("精英首領" if elite else "首領") if is_boss else ("精英房" if elite else "戰鬥房")], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, accent)
				draw_string(font, rect.position + Vector2(12, 49), String(option["title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#fff0dc"))
				draw_string(font, rect.position + Vector2(12, 76), ("%s  |  生命 %d" % ["熔爐之王" if world.chapter == 3 else ("封印祭司" if world.chapter == 2 else "墓穴守衛"), option["hp"]]) if is_boss else "%d 名敵人  |  每名生命 %d" % [shown_enemies, option["hp"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#e6c6ac"))
				draw_string(font, rect.position + Vector2(12, 98), "金幣 +%d  餘燼 +%d  生命 +%d" % [shown_gold, option["embers"], option["heal"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, accent)
				draw_string(font, rect.position + Vector2(12, 119), "點選／按 %d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#b2a2b6"))
			if world.side_available != "":
				var rect := side_entry_rect()
				draw_rect(rect, Color("#46352e"))
				draw_rect(rect, Color("#e9bc77"), false, 1.5)
				draw_string(font, rect.position + Vector2(0, 26), "探索：%s ／ 3" % world.side_generator.TITLES[world.side_available], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 15, Color("#ffe4aa"))
			return
		var win: bool = world.run_state == "cleared"
		draw_string(font, center + Vector2(-160, -40), (("第一章通關" if world.chapter == 1 else "第二章通關") if world.can_continue() else "冒險通關") if win else "你已陣亡", HORIZONTAL_ALIGNMENT_CENTER, 320, 25, Color("#ffd293") if win else Color("#f07b76"))
		draw_string(font, center + Vector2(-210, -12), "房間 %d/4  |  餘燼 %d  |  第 %d 次冒險" % [world.room_depth, world.embers, world.attempt], HORIZONTAL_ALIGNMENT_CENTER, 420, 13, Color("#e6c6ac"))
		draw_string(font, center + Vector2(-210, 9), (("保留裝備與生命，前往封印殿" if world.chapter == 1 else "保留裝備與生命，前往熔爐") if world.can_continue() else "開始新的冒險") if win else "墓園等待你的歸來。", HORIZONTAL_ALIGNMENT_CENTER, 420, 12, Color("#b2a2b6"))
		if world.can_continue():
			draw_rect(continue_rect(), Color("#2c4a46"))
			draw_rect(continue_rect(), Color("#8bd2b7"), false, 1.5)
			draw_string(font, continue_rect().position + Vector2(0, 25), "第二章／C" if world.chapter == 1 else "第三章／C", HORIZONTAL_ALIGNMENT_CENTER, continue_rect().size.x, 15, Color("#d4f5e8"))
		draw_rect(retry_rect(), Color("#513245"))
		draw_rect(retry_rect(), Color("#d7a77e"), false, 1.5)
		draw_string(font, retry_rect().position + Vector2(0, 25), "再戰／R", HORIZONTAL_ALIGNMENT_CENTER, retry_rect().size.x, 15, Color("#fff0dc"))

		if world.meta_enabled:
			draw_rect(meta_button(), Color("#322739"))
			draw_rect(meta_button(), Color("#b99379"), false, 1.5)
			draw_string(font, meta_button().position + Vector2(0, 21), "永久強化／M", HORIZONTAL_ALIGNMENT_CENTER, meta_button().size.x, 13, Color("#ffd293"))
			draw_string(font, center + Vector2(-160, 123), ("存檔失敗，請勿關閉遊戲" if world.meta.save_failed else "持有餘燼 %d" % world.meta.bank), HORIZONTAL_ALIGNMENT_CENTER, 320, 12, Color("#e6c6ac"))

func _draw_meta(font: Font) -> void:
	var center := size * 0.5
	var meta = world.meta
	draw_string(font, center + Vector2(-280, -143), "永久強化", HORIZONTAL_ALIGNMENT_CENTER, 560, 24, Color("#ffd293"))
	draw_string(font, center + Vector2(-280, -112), "持有餘燼 %d  |  清除房間自動保存" % meta.bank, HORIZONTAL_ALIGNMENT_CENTER, 560, 13, Color("#e6c6ac"))
	draw_string(font, center + Vector2(-280, -93), "下輪生效  |  已解鎖武器與技能可免費切換", HORIZONTAL_ALIGNMENT_CENTER, 560, 11, Color("#b2a2b6"))
	for i in range(6):
		var item: String = Meta.OPTIONS[i]
		var rect := meta_card(i)
		var price: int = meta.cost(item)
		var equipped: bool = item == meta.weapon or item == meta.skill
		var can_buy: bool = price >= 0 and meta.bank >= price and not meta.write_blocked
		var title: String = "生命強化" if i == 0 else ("傷害強化" if i == 1 else Upgrades.ITEMS[item]["name"])
		var detail: String = "生命 +10／級" if i == 0 else ("近戰傷害 +10%／級" if i == 1 else ("起始武器" if i < 4 else "起始技能"))
		var level: String = "%d/3" % (meta.vitality if i == 0 else meta.power) if i < 2 else ("已選擇" if equipped else ("已解鎖" if price == 0 else "未解鎖"))
		var action: String = "已滿級" if price < 0 else ("回復預設" if equipped else ("點選裝備" if price == 0 else "餘燼 %d" % price))
		var accent := Color("#d9bf91") if can_buy or equipped else Color("#6e6274")
		draw_rect(rect, Color("#3a2c39") if equipped else Color("#282230"))
		draw_rect(rect, accent, false, 1.5)
		draw_string(font, rect.position + Vector2(8, 18), "%d  |  %s" % [i + 1, level], HORIZONTAL_ALIGNMENT_LEFT, 158, 10, accent)
		draw_string(font, rect.position + Vector2(0, 40), title, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 15, Color("#fff0dc"))
		draw_string(font, rect.position + Vector2(0, 59), detail, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 10, Color("#e6c6ac"))
		draw_string(font, rect.position + Vector2(0, 80), action, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 12, accent)
	draw_rect(meta_back(), Color("#513245"))
	draw_rect(meta_back(), Color("#d7a77e"), false, 1.5)
	draw_string(font, meta_back().position + Vector2(0, 21), "返回／M", HORIZONTAL_ALIGNMENT_CENTER, meta_back().size.x, 13, Color("#fff0dc"))
	if meta.save_failed:
		draw_string(font, center + Vector2(-280, 121), "存檔失敗，請勿關閉遊戲", HORIZONTAL_ALIGNMENT_CENTER, 560, 11, Color("#f07b76"))


func _draw_side(font: Font) -> void:
	var center := size * 0.5
	var accent := Color("#e9bc77")
	draw_string(font, center + Vector2(-245, -140), world.current_room.title, HORIZONTAL_ALIGNMENT_CENTER, 490, 25, accent)
	draw_string(font, center + Vector2(-245, -114), "金幣 %d  |  生命 %d/%d  |  %s" % [world.gold, player.combat.hp, player.combat.max_hp, "自由購買" if world.current_room.kind == "shop" else "選擇一項"], HORIZONTAL_ALIGNMENT_CENTER, 490, 13, Color("#e6c6ac"))
	for i in range(world.side_options.size()):
		var option: Dictionary = world.side_options[i]
		var rect := side_card(i)
		var block: String = world.side_block(i)
		var tint := accent if block == "" else Color("#938697")
		draw_rect(rect, Color("#372b3b") if block == "" else Color("#29232d"))
		draw_rect(rect, tint, false, 1.5)
		draw_string(font, rect.position + Vector2(12, 23), "%d / %s" % [i + 1, option.title], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, tint)
		draw_string(font, rect.position + Vector2(12, 45), option.desc, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#e6c6ac"))
		draw_string(font, rect.position + Vector2(12, 67), block if block != "" else ("金幣 %d" % option.cost if option.cost > 0 else "免費"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tint)
	draw_string(font, center + Vector2(-245, 105), world.side_notice, HORIZONTAL_ALIGNMENT_CENTER, 490, 12, accent)
	var exit_rect := side_exit_rect()
	draw_rect(exit_rect, Color("#393041"))
	draw_rect(exit_rect, accent, false, 1.5)
	draw_string(font, exit_rect.position + Vector2(0, 26), "返回路線／E", HORIZONTAL_ALIGNMENT_CENTER, exit_rect.size.x, 15, accent)
