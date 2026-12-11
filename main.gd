extends Node2D

const Dummy := preload("res://dummy.gd")
const HexEnemy := preload("res://hex_enemy.gd")
const FlyingEye := preload("res://flying_eye.gd")
const Boss := preload("res://boss.gd")
const SealBoss := preload("res://seal_boss.gd")
const ForgeBoss := preload("res://forge_boss.gd")
const ShieldGuard := preload("res://shield_guard.gd")
const ForgeArt := preload("res://forge_art.gd")
const TempleArt := preload("res://temple_art.gd")
const Player := preload("res://player.gd")
const TouchHUD := preload("res://touch_hud.gd")
const Route := preload("res://room_route.gd")
const Expedition := preload("res://expedition.gd")
const GearRoll := preload("res://gear_roll.gd")
const Upgrades := preload("res://upgrades.gd")
const SideRooms := preload("res://side_rooms.gd")
const Meta := preload("res://meta_progress.gd")
const Checkpoint := preload("res://run_checkpoint.gd")
const THINGS := [
	Rect2(0, 300, 1600, 60),
	Rect2(0, 0, 16, 300),
	Rect2(1584, 0, 16, 300),
	Rect2(340, 258, 106, 12),
	Rect2(460, 218, 92, 12),
	Rect2(650, 266, 145, 12),
	Rect2(970, 250, 116, 12),
	Rect2(1110, 210, 110, 12),
	Rect2(1350, 265, 100, 12)
]

var player: CharacterBody2D
var camera: Camera2D
var hud: Control
# Tests exercise the original passive target fixture without altering production combat.
var training_mode := false
var single_room_mode := false
var upgrades_enabled := true
var reward_generator := Upgrades.new()
var reward_options: Array[String] = []
var reward_rolls: Array[Dictionary] = []
var gear_generator := GearRoll.new()
var seed_override := -1
var route_seed := 0
var route_generator := Route.new()
var current_room: Dictionary = {}
var route_options: Array[Dictionary] = []
var route_history: Array[String] = []
var room_depth := 1
var chapter := 1
var embers := 0
var gold := 0
var side_generator := SideRooms.new()
var side_available := ""
var side_options: Array[Dictionary] = []
var side_history: Array[String] = []
var side_notice := ""
var room_width := 1600
# New runs launched from the title use survey maps; old checkpoints retain their original layout.
var expedition_enabled := false
var expedition_version := 1
var chosen_exit := -1
var expedition: Expedition
var room_rects: Array[Rect2] = []
var terrain_bodies: Array[StaticBody2D] = []
var enemies: Array[CharacterBody2D] = []
var boss: CharacterBody2D
var run_state := "active"
var alive_count := 0
var attempt := 1
# Headless test fixtures remain isolated; tests can explicitly opt in with a private path.
var meta_enabled := DisplayServer.get_name() != "headless"
var meta_path := "user://ashbound_progress"
var meta: Meta
var meta_open := false
var checkpoint_enabled := false
var checkpoint: Checkpoint
var resume_data: Dictionary = {}
var checkpoint_failed := false
var sky_layer: Node2D
var mountain_layer: Node2D
var grave_layer: Node2D
# Useful for deterministic regression tests; static room art is rebuilt only on room changes.
var terrain_draw_count := 0
const ENEMY_POINTS := [190, 590, 880]
const SPAWN := Vector2(96, 270)

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	meta = Meta.new(meta_path, meta_enabled)
	meta.load_profile()
	_begin_route()
	_create_parallax()
	_build_terrain()
	player = Player.new()
	player.name = "Player"
	player.position = SPAWN
	add_child(player)
	if meta_enabled:
		meta.apply_to(player.combat)
	camera = Camera2D.new()
	camera.name = "Camera"
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = room_width
	camera.limit_bottom = 360
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	player.add_child(camera)
	camera.make_current()
	_spawn_enemies()
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = TouchHUD.new()
	hud.name = "HUD"
	hud.player = player
	hud.world = self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if checkpoint_enabled:
		if not resume_data.is_empty():
			_restore_run(resume_data)
		else:
			_save_checkpoint()

const SKY := preload("res://assets/cemetery/background.png")
const MOUNTAINS := preload("res://assets/cemetery/mountains.png")
const GRAVEYARD := preload("res://assets/cemetery/graveyard.png")
const TILES := preload("res://assets/cemetery/tileset.png")
const TREE_A := preload("res://assets/cemetery/tree-1.png")
const TREE_B := preload("res://assets/cemetery/tree-2.png")
const STATUE := preload("res://assets/cemetery/statue.png")
const BUSH := preload("res://assets/cemetery/bush-small.png")
const STONE := preload("res://assets/cemetery/stone-1.png")

func _begin_route() -> void:
	chapter = 1
	route_seed = seed_override if seed_override >= 0 else int(randi())
	current_room = route_generator.begin(route_seed)
	reward_generator.begin(route_seed)
	gear_generator.begin(route_seed)
	reward_rolls.clear()
	side_generator.begin(route_seed)
	gold = 0
	side_available = ""
	side_options.clear()
	side_history.clear()
	side_notice = ""
	reward_options.clear()
	room_depth = 1
	embers = 0
	route_history = [String(current_room["title"])]
	route_options.clear()

func _build_terrain() -> void:
	for body in terrain_bodies:
		remove_child(body)
		body.queue_free()
	terrain_bodies.clear()
	room_width = int(current_room["width"])
	room_rects.clear()
	expedition = null
	if expedition_enabled and current_room.kind in ["entrance", "combat", "elite"]:
		expedition = Expedition.new()
		expedition.generate(route_seed, chapter, current_room, expedition_version)
		room_width = expedition.width
		room_rects.assign(expedition.rects)
	elif int(current_room["layout"]) == -1:
		room_rects.assign(THINGS)
	else:
		room_rects = route_generator.terrain(current_room)
	for rect in room_rects:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = rect.get_center()
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		collider.shape = shape
		# Survey ledges allow jumping up through their underside.
		if expedition != null and rect.size.y == 12:
			collider.one_way_collision = true
		body.add_child(collider)
		add_child(body)
		terrain_bodies.append(body)
	queue_redraw()
	if is_instance_valid(sky_layer):
		sky_layer.queue_redraw()
		mountain_layer.queue_redraw()
		grave_layer.queue_redraw()
		_update_parallax()

func _spawn_enemies() -> void:
	var kind: String = current_room["kind"]
	var points: Array = expedition.enemies if expedition != null else current_room["points"]
	for i in range(points.size()):
		var enemy: CharacterBody2D
		if kind.begins_with("boss"):
			enemy = ForgeBoss.new() if chapter == 3 else (SealBoss.new() if chapter == 2 else Boss.new())
			enemy.elite = kind == "boss_elite"
			boss = enemy
		elif not training_mode and chapter == 3 and i == 0:
			enemy = ShieldGuard.new()
		elif not training_mode and (room_depth >= 2 or chapter >= 2) and i == points.size() - 1:
			enemy = HexEnemy.new()
		elif not training_mode and (room_depth == 3 or chapter >= 2) and i == 1:
			enemy = FlyingEye.new()
		else:
			enemy = Dummy.new()
			if not training_mode and (room_depth == 2 or (chapter == 2 and room_depth == 1)) and i == 0:
				enemy.visual_type = "goblin"
			elif not training_mode and room_depth >= 3 and i == 0:
				enemy.visual_type = "mushroom"
		var x: int = points[i]
		enemy.position = Vector2(x, 190 if enemy is FlyingEye else 270)
		enemy.ai_enabled = not training_mode
		enemy.hp = 90 if training_mode else int(current_room["hp"])
		enemy.target = player
		enemies.append(enemy)
		add_child(enemy)
	alive_count = enemies.size()

func _remove_enemies() -> void:
	boss = null
	for enemy in enemies:
		remove_child(enemy)
		enemy.queue_free()
	enemies.clear()

func _enter_room(room: Dictionary, carry_hp: int) -> void:
	_remove_enemies()
	current_room = room
	chosen_exit = -1
	room_depth = int(room["depth"])
	route_options.clear()
	_build_terrain()
	player.reset_for_run(SPAWN)
	player.combat.hp = clampi(carry_hp, 1, player.combat.max_hp)
	_spawn_enemies()
	camera.limit_right = room_width
	camera.reset_smoothing()
	run_state = "active"
	hud.reset_controls()
	hud.queue_redraw()
	queue_redraw()

func select_route(index: int) -> bool:
	if run_state != "route" or index < 0 or index >= route_options.size():
		return false
	if chosen_exit >= 0 and index != chosen_exit:
		return false
	var room: Dictionary = route_options[index]
	var remaining_hp: int = player.combat.hp
	side_available = ""
	side_options.clear()
	route_history.append(String(room["title"]))
	_enter_room(room, remaining_hp)
	_save_checkpoint()
	return true

func can_continue() -> bool:
	return run_state == "cleared" and chapter < Route.CHAPTER_COUNT and room_depth == Route.ROOM_COUNT and not single_room_mode and not meta_open

func continue_chapter() -> bool:
	if not can_continue():
		return false
	chapter += 1
	var chapter_seed := route_seed ^ (0x6E5102 if chapter == 2 else 0xF031CE)
	side_generator.begin(chapter_seed)
	side_available = ""
	var next_room := route_generator.begin(chapter_seed, chapter)
	route_history.append(String(next_room["title"]))
	_enter_room(next_room, player.combat.hp)
	_save_checkpoint()
	return true

func restart_run() -> void:
	if run_state != "defeat" and run_state != "cleared":
		return
	attempt += 1
	player.combat.reset_build()
	meta_open = false
	if meta_enabled:
		if meta.save_failed and not meta.write_blocked:
			meta.save_profile()
		meta.apply_to(player.combat)
	_begin_route()
	_enter_room(current_room, player.combat.max_hp)
	_save_checkpoint()

func toggle_meta() -> void:
	if not meta_enabled or run_state not in ["defeat", "cleared"]:
		return
	meta_open = not meta_open
	hud.reset_controls()
	hud.queue_redraw()

func select_meta(index: int) -> bool:
	if not meta_open or run_state not in ["defeat", "cleared"] or index < 0 or index >= Meta.OPTIONS.size():
		return false
	var changed := meta.activate(Meta.OPTIONS[index])
	hud.queue_redraw()
	return changed

func _lock_player() -> void:
	player.run_locked = true
	player.combat.stage = 0
	player.combat.dash_left = 0.0
	hud.reset_controls()

func _complete_room() -> void:
	if run_state != "active":
		return
	_lock_player()
	if single_room_mode:
		run_state = "cleared"
		return
	var earned_gold := room_gold(current_room)
	var earned_embers := int(current_room["embers"])
	var earned_heal: int = int(current_room["heal"]) + player.combat.clear_heal_bonus()
	var earned_upgrade := true
	if expedition != null:
		var defeated_count := 0
		for enemy in enemies:
			if is_instance_valid(enemy) and enemy.hp <= 0:
				defeated_count += 1
		earned_gold = 5 + defeated_count * 3
		earned_embers = int(float(earned_embers) * defeated_count / maxi(1,enemies.size()))
		earned_heal = int(float(earned_heal) * defeated_count / maxi(1,enemies.size()))
		earned_upgrade = defeated_count * 2 >= enemies.size()
	gold += earned_gold
	embers += earned_embers
	if meta_enabled:
		meta.award(earned_embers)
	player.combat.hp = mini(player.combat.max_hp, player.combat.hp + earned_heal)
	if room_depth >= Route.ROOM_COUNT:
		run_state = "cleared"
	else:
		side_available = side_generator.kind_at(room_depth)
		route_options = route_generator.next_options(room_depth)
		if upgrades_enabled and earned_upgrade:
			reward_options = reward_generator.offer(player.combat.weapon, player.combat.skill, player.combat.weapon_rank, player.combat.skill_rank)
			var combat = player.combat
			var elite: bool = current_room.kind == "elite"
			reward_rolls.clear()
			for item in reward_options:
				var kind: String = Upgrades.ITEMS[item].kind
				var minimum: int = combat.weapon_roll.grade if item == combat.weapon else (combat.skill_roll.grade if item == combat.skill else 0)
				reward_rolls.append(gear_generator.roll(kind, elite, chapter, minimum))
			run_state = "reward"
		else:
			run_state = "route"
	_save_checkpoint()

func select_reward(index: int) -> bool:
	if run_state != "reward" or index < 0 or index >= reward_options.size():
		return false
	var item: String = reward_options[index]
	var data: Dictionary = reward_rolls[index] if index < reward_rolls.size() else {}
	match Upgrades.ITEMS[item]["kind"]:
		"WEAPON":
			player.combat.equip_weapon(item, data)
		"SKILL":
			player.combat.equip_skill(item, data)
		"RELIC":
			player.combat.relics[item] = int(player.combat.relics.get(item, 0)) + 1
	reward_options.clear()
	reward_rolls.clear()
	run_state = "route"
	_save_checkpoint()
	hud.reset_controls()
	hud.queue_redraw()
	return true

static func room_gold(room: Dictionary) -> int:
	return 10 + 3 * room["points"].size() + (6 if room["kind"] in ["elite", "boss_elite"] else 0)

func enter_side_room() -> bool:
	if run_state != "route" or side_available == "":
		return false
	var kind := side_available
	side_available = ""
	var saved := route_options.duplicate()
	var saved_exit := chosen_exit
	side_options = side_generator.options(kind, player.combat)
	side_notice = ""
	side_history.append(kind)
	_enter_room(side_generator.room(kind, room_depth), player.combat.hp)
	route_options.assign(saved)
	chosen_exit = saved_exit
	run_state = "side"
	_lock_player()
	_save_checkpoint()
	hud.queue_redraw()
	return true

func side_block(index: int) -> String:
	if run_state != "side" or index < 0 or index >= side_options.size():
		return "無法使用"
	var option := side_options[index]
	if option.get("used", false):
		return "已選擇"
	if gold < int(option.cost):
		return "金幣不足"
	var combat = player.combat
	if option.act == "heal" and combat.hp >= combat.max_hp:
		return "生命已滿"
	if option.act in ["blood", "trade"] and combat.hp <= int(option.amount):
		return "生命不足"
	if option.act == "weapon" and combat.weapon_rank >= 3:
		return "已達上限"
	if option.act == "skill" and (combat.skill == "" or combat.skill_rank >= 3):
		return "無法強化"
	return ""

func select_side(index: int) -> bool:
	if run_state != "side":
		return false
	side_notice = side_block(index)
	if side_notice != "":
		hud.queue_redraw()
		return false
	var option := side_options[index]
	var combat = player.combat
	gold -= int(option.cost)
	match String(option.act):
		"heal":
			combat.hp = mini(combat.max_hp, combat.hp + int(option.amount))
		"weapon":
			combat.equip_weapon(combat.weapon)
		"skill":
			combat.equip_skill(combat.skill)
		"relic", "blood":
			if option.act == "blood":
				combat.hp -= int(option.amount)
			var item: String = option.item
			combat.relics[item] = int(combat.relics.get(item, 0)) + 1
		"gold":
			gold += int(option.amount)
		"trade":
			combat.hp -= int(option.amount)
			gold += 10
	option["used"] = true
	if current_room.kind != "shop":
		for other in side_options:
			other["used"] = true
	side_notice = "完成"
	_save_checkpoint()
	hud.queue_redraw()
	return true

func leave_side_room() -> bool:
	if run_state != "side":
		return false
	run_state = "route"
	side_options.clear()
	side_notice = ""
	_save_checkpoint()
	hud.reset_controls()
	hud.queue_redraw()
	return true

func _process(_delta: float) -> void:
	alive_count = 0
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.hp > 0:
			alive_count += 1
	if run_state == "active" and not training_mode:
		if player.defeated:
			run_state = "defeat"
			_lock_player()
			_save_checkpoint()
		elif alive_count == 0 and expedition == null:
			_complete_room()
		if expedition != null and expedition.visit(player.position):
			queue_redraw()
			hud.queue_redraw()
	_update_parallax()

func expedition_interact() -> bool:
	if run_state != "active" or expedition == null or player.defeated:
		return false
	if expedition.near_cache(player.position):
		expedition.cache_claimed = true
		gold += 14
		queue_redraw()
		hud.queue_redraw()
		return true
	if expedition.near_merchant(player.position):
		if gold < 10 or player.combat.hp >= player.combat.max_hp:
			return false
		gold -= 10
		player.combat.hp = mini(player.combat.max_hp,player.combat.hp+25)
		expedition.merchant_used = true
		queue_redraw()
		hud.queue_redraw()
		return true
	if expedition.near_elite_exit(player.position):
		chosen_exit = 1
		_complete_room()
		return true
	if expedition.near_exit(player.position):
		if expedition.version >= 2:
			chosen_exit = 0
		# A gate is a real point of departure: fighting every enemy is optional.
		_complete_room()
		return true
	return false

func expedition_travel(target: int) -> bool:
	if run_state != "active" or expedition == null or player.defeated or not expedition.can_travel(player.position,target):
		return false
	# Travel does not reset gear, HP, skill cooldowns or opponents.
	player.position = expedition.waystones[target]
	player.velocity = Vector2.ZERO
	camera.reset_smoothing()
	expedition.visit(player.position)
	hud.reset_controls()
	hud.queue_redraw()
	return true

func _new_layer(label: String, depth: int) -> Node2D:
	var layer := Node2D.new()
	layer.name = label
	layer.z_index = depth
	add_child(layer)
	return layer

func _create_parallax() -> void:
	sky_layer = _new_layer("Sky", -3)
	mountain_layer = _new_layer("Mountains", -2)
	grave_layer = _new_layer("Graveyard", -1)
	sky_layer.draw.connect(_draw_sky)
	mountain_layer.draw.connect(_draw_mountains)
	grave_layer.draw.connect(_draw_graveyard)
	sky_layer.queue_redraw()
	mountain_layer.queue_redraw()
	grave_layer.queue_redraw()

func _update_parallax() -> void:
	if not is_instance_valid(sky_layer):
		return
	var view_left := clampf(camera.get_screen_center_position().x - 320.0, 0.0, float(room_width - 640)) if is_instance_valid(camera) else 0.0
	sky_layer.position.x = view_left
	mountain_layer.position.x = view_left * 0.74
	grave_layer.position.x = view_left * 0.37

func _draw_sky() -> void:
	if chapter == 3:
		ForgeArt.sky(sky_layer)
		return
	if chapter == 2:
		TempleArt.sky(sky_layer)
		return
	sky_layer.draw_rect(Rect2(-2, 0, 644, 360), Color("#18101f"))
	sky_layer.draw_texture_rect(SKY, Rect2(0, -14, 640, 374), false, Color(0.95, 0.65, 0.68) if current_room.get("kind") in ["elite", "boss_elite", "boss"] else Color(0.82, 0.82, 0.90))

func _draw_mountains() -> void:
	if chapter == 3:
		ForgeArt.depth(mountain_layer)
		return
	if chapter == 2:
		TempleArt.depth(mountain_layer)
		return
	for i in range(-1, 7):
		mountain_layer.draw_texture_rect(MOUNTAINS, Rect2(i * 300, 38, 300, 280), false, Color(0.76, 0.76, 0.88))

func _draw_graveyard() -> void:
	if chapter == 3:
		ForgeArt.columns(grave_layer)
		return
	if chapter == 2:
		TempleArt.columns(grave_layer)
		return
	for i in range(-1, 7):
		grave_layer.draw_texture_rect(GRAVEYARD, Rect2(i * 576, 132, 576, 184.5), false, Color(0.85, 0.84, 0.96))

func _draw() -> void:
	terrain_draw_count += 1
	if chapter == 3:
		ForgeArt.floor_art(self, room_rects, room_width)
		SideRooms.draw_prop(self, String(current_room.get("kind", "")))
		if expedition != null:
			expedition.draw_props(self)
		return
	if chapter == 2:
		TempleArt.floor_art(self, room_rects, room_width)
		SideRooms.draw_prop(self, String(current_room.get("kind", "")))
		if expedition != null:
			expedition.draw_props(self)
		return
	for x in range(60, room_width, 320):
		var tex: Texture2D = TREE_A if int(x) % 3 == 0 else TREE_B
		draw_texture_rect(tex, Rect2(x - 66, 192, 132, 108), false, Color(0.72, 0.68, 0.83))
	for x in range(250, room_width, 390):
		draw_texture_rect(STATUE, Rect2(x - 25, 240, 50, 60), false, Color(0.78, 0.72, 0.87))
	for x in range(120, room_width, 350):
		draw_texture_rect(BUSH, Rect2(x, 280, 28, 20), false)
	for rect in room_rects:
		draw_rect(rect, Color("#201725"))
		if rect.size.y > 100:
			continue
		var x: float = rect.position.x
		while x < rect.end.x:
			var width := minf(32.0, rect.end.x - x)
			var height := minf(rect.size.y, 16.0)
			draw_texture_rect_region(TILES, Rect2(x, rect.position.y, width, height), Rect2(64, 64, width * 2, height * 2))
			x += 32.0
		if rect.size.y > 16:
			for row in range(1, int(ceil(rect.size.y / 16.0))):
				for column in range(int(ceil(rect.size.x / 16.0))):
					var w := minf(16.0, rect.size.x - column * 16.0)
					var h := minf(16.0, rect.size.y - row * 16.0)
					draw_texture_rect_region(TILES, Rect2(rect.position.x + column * 16, rect.position.y + row * 16, w, h), Rect2(80, 80, w * 2, h * 2), Color(0.55, 0.47, 0.66))
	for x in [190, 590, 880, 1280, 1510]:
		draw_texture_rect(STONE, Rect2(x - 10, 270, 20, 30), false, Color(0.75, 0.7, 0.82))

	SideRooms.draw_prop(self, String(current_room.get("kind", "")))
	if expedition != null:
		expedition.draw_props(self)

func _snapshot() -> Dictionary:
	var c = player.combat
	return {"state":run_state,"expedition":expedition_enabled,"expedition_version":expedition_version,"chosen_exit":chosen_exit,"chapter":chapter,"room_depth":room_depth,"room":current_room,
		"route_seed":route_seed,"route_rng":route_generator.rng.state,"reward_rng":reward_generator.rng.state,
		"gear_rng":gear_generator.rng.state,"side_rng":side_generator.rng.state,"side_kinds":side_generator.kinds,
		"routes":route_options,"history":route_history,"side_available":side_available,
		"side_options":side_options,"side_history":side_history,"side_notice":side_notice,
		"reward_options":reward_options,"reward_rolls":reward_rolls,"gold":gold,"embers":embers,"attempt":attempt,
		"hp":c.hp,"max_hp":c.max_hp,"power":c.permanent_damage_level,"weapon":c.weapon,"skill":c.skill,
		"weapon_rank":c.weapon_rank,"skill_rank":c.skill_rank,"relics":c.relics,
		"weapon_roll":c.weapon_roll,"skill_roll":c.skill_roll}.duplicate(true)

func _save_checkpoint() -> bool:
	if not checkpoint_enabled:
		return true
	var finished := run_state == "defeat" or (run_state == "cleared" and chapter == Route.CHAPTER_COUNT)
	checkpoint_failed = not checkpoint.save_run({} if finished else _snapshot())
	# A finished run leaves a tombstone in both slots so a damaged newest slot cannot resurrect it.
	if finished and not checkpoint_failed:
		checkpoint_failed = not checkpoint.save_run({})
	return not checkpoint_failed

func _restore_run(d: Dictionary) -> void:
	expedition_enabled = d.get("expedition",false)
	expedition_version = d.get("expedition_version",1)
	chapter = d.chapter
	route_seed = d.route_seed
	route_generator.begin(route_seed,chapter)
	route_generator.rng.state = d.route_rng
	reward_generator.rng.state = d.reward_rng
	gear_generator.rng.state = d.gear_rng
	side_generator.rng.state = d.side_rng
	side_generator.kinds.assign(d.side_kinds)
	route_history.assign(d.history)
	side_history.assign(d.side_history)
	side_available = d.side_available
	side_notice = d.side_notice
	side_options.assign(d.side_options)
	reward_options.assign(d.reward_options)
	reward_rolls.assign(d.reward_rolls)
	gold = d.gold
	embers = d.embers
	attempt = d.attempt
	var c = player.combat
	c.max_hp = d.max_hp
	c.permanent_damage_level = d.power
	c.weapon = d.weapon
	c.skill = d.skill
	c.weapon_rank = d.weapon_rank
	c.skill_rank = d.skill_rank
	c.relics = d.relics.duplicate(true)
	c.weapon_roll = d.weapon_roll.duplicate(true)
	c.skill_roll = d.skill_roll.duplicate(true)
	_enter_room(d.room.duplicate(true), d.hp)
	chosen_exit = d.get("chosen_exit",-1)
	route_options.assign(d.routes)
	run_state = d.state
	if run_state != "active":
		_remove_enemies()
		alive_count = 0
		_lock_player()
	hud.queue_redraw()

func return_to_title() -> bool:
	if not checkpoint_enabled:
		return false
	# Active combat resumes at its entrance checkpoint; never overwrite it with partial combat.
	if checkpoint_failed:
		if run_state == "active":
			return false
		if not _save_checkpoint():
			return false
	get_tree().change_scene_to_file("res://title.tscn")
	return true
