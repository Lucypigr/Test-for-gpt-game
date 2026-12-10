extends SceneTree
const Side := preload("res://side_rooms.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, message: String) -> void:
	if ok:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
func frames(n: int) -> void:
	for i in range(n):
		await physics_frame
func tap(point: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 1
	e.position = point
	e.pressed = true
	root.push_input(e, true)
	e.pressed = false
	root.push_input(e, true)
func key(code: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	root.push_input(e)
	e.pressed = false
	root.push_input(e)
func clear_room(world) -> void:
	for enemy in world.enemies:
		enemy.receive_hit(999, 1, 0)
	await frames(4)
func _run() -> void:
	var a := Side.new()
	var b := Side.new()
	for seed_value in range(15):
		a.begin(seed_value)
		b.begin(seed_value)
		check(a.kinds == b.kinds and a.kinds.has("shop") and a.kinds.has("chest") and a.kinds.has("event"), "seeded optional rooms %d" % seed_value)
	var world = load("res://main.tscn").instantiate()
	world.seed_override = 24
	root.add_child(world)
	await frames(8)
	var font: Font = world.hud.zh_font
	for ch in "神秘商人寶箱房金幣探索自由購買生命交換免費不足已選擇":
		check(font.has_char(ch.unicode_at(0)), "glyph " + ch)
	var c = world.player.combat
	check(world.gold == 0 and not world.enter_side_room(), "new run has no gold or open side room")
	for depth in range(1,4):
		var expected: int = world.room_gold(world.current_room)
		var before: int = world.gold
		await clear_room(world)
		check(world.gold == before + expected and world.run_state == "reward", "combat awards gold once")
		world._complete_room()
		check(world.gold == before + expected, "duplicate clear rejected")
		world.select_reward(1)
		var routes: Array = world.route_options.duplicate(true)
		var hp: int = c.hp
		var old_weapon: String = c.weapon
		var kind: String = world.side_available
		if depth == 1:
			key(KEY_3)
		else:
			tap(world.hud.side_entry_rect().get_center())
		await frames(4)
		check(world.run_state == "side" and world.enemies.is_empty() and world.player.run_locked, "optional safe room entered")
		check(world.room_depth == depth and c.hp == hp and c.weapon == old_weapon and world.route_options == routes, "side preserves combat progression")
		check(not world.enter_side_room() and not world.select_route(0), "transition guards")
		if kind == "shop":
			c.hp = c.max_hp
			check(not world.select_side(0), "full health cannot purchase")
			c.hp = 40
			world.gold = 14
			check(not world.select_side(0) and world.gold == 14 and c.hp == 40, "unaffordable purchase rejected")
			world.gold = 100
			tap(world.hud.side_card(0).get_center())
			check(world.gold == 85 and c.hp == 70, "touch purchase heals and charges exact price")
			check(not world.select_side(0) and world.gold == 85, "stock cannot be bought twice")
			for i in range(world.side_options.size()):
				if world.side_options[i].act == "weapon":
					var rank: int = c.weapon_rank
					check(world.select_side(i) and c.weapon_rank == rank + 1 and world.gold == 65, "weapon upgrade")
			for i in range(world.side_options.size()):
				if world.side_options[i].act == "skill":
					var rank: int = c.skill_rank
					check(world.select_side(i) and c.skill_rank == rank + 1 and world.gold == 45, "skill upgrade")
				elif world.side_options[i].act == "relic":
					var item: String = world.side_options[i].item
					var stacks: int = c.relics.get(item, 0)
					var money: int = world.gold
					check(world.select_side(i) and c.relics[item] == stacks + 1 and world.gold == money - 25, "relic purchase")
		elif kind == "chest":
			var original_gold: int = world.gold
			key(KEY_2)
			check(world.gold == original_gold + 18 and not world.select_side(0), "chest grants only one reward")
		else:
			c.hp = 1
			var blood_index := 0 if world.side_options[0].act == "blood" else 1
			check(not world.select_side(blood_index) and c.hp == 1, "event cannot kill player")
			c.hp = 40
			var fee: int = world.side_options[blood_index].amount
			check(world.select_side(blood_index) and c.hp == 40-fee and not world.select_side(1-blood_index), "event choice resolves exactly once")
		for i in range(world.side_options.size()):
			check(Rect2(Vector2.ZERO, world.hud.size).encloses(world.hud.side_card(i)), "touch option fits viewport")
		tap(world.hud.side_exit_rect().get_center())
		check(world.run_state == "route" and world.route_options == routes and not world.enter_side_room(), "exit restores original routes, no repeat")
		world.select_route(0)
		await frames(4)
	check(world.side_history.size() == 3 and world.route_history.size() == 4, "side history separate from main path")
	await clear_room(world)
	var carry: int = world.gold
	check(world.continue_chapter() and world.gold == carry, "gold carries to chapter two")
	await frames(4)
	await clear_room(world)
	world.select_reward(1)
	check(world.side_available != "" and world.select_route(0) and world.side_available == "", "optional rooms can be skipped")
	world.run_state = "defeat"
	world.restart_run()
	check(world.gold == 0 and world.side_history.is_empty() and world.chapter == 1, "restart resets local economy")
	world.queue_free()
	await frames(2)
	quit(1 if failures else 0)
