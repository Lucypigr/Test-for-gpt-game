extends SceneTree

const Upgrades := preload("res://upgrades.gd")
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

func touch(point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 7
	event.position = point
	event.pressed = pressed
	root.push_input(event, true)

func key(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)

func _run() -> void:
	var a := Upgrades.new()
	var b := Upgrades.new()
	a.begin(4321)
	b.begin(4321)
	check(a.offer("blade", "") == b.offer("blade", ""), "seeded reward offers")
	var world = load("res://main.tscn").instantiate()
	world.seed_override = 4321
	root.add_child(world)
	await frames(15)
	var p = world.player
	var c = p.combat
	check(c.weapon == "blade" and c.skill == "" and c.relics.is_empty(), "starts with basic blade and empty build")
	check(not world.select_reward(0), "cannot claim before clear")
	await clear_room(world)
	check(world.run_state == "reward" and world.reward_options.size() == 3 and p.run_locked, "clear opens locked three-choice reward")
	check(not world.select_route(0) and not world.select_reward(-1) and not world.select_reward(3), "cannot skip or claim invalid reward")
	var skill: String = world.reward_options[1]
	var offered_skill: Dictionary = Upgrades.ITEMS[skill]
	check(offered_skill.kind == "SKILL", "skill category offered")
	touch(world.hud.reward_rect(1).get_center(), true)
	touch(world.hud.reward_rect(1).get_center(), false)
	check(world.run_state == "route" and c.skill == skill and world.reward_options.is_empty(), "touch equips one skill")
	check(not world.select_reward(0), "duplicate reward refused")
	check(world.select_route(0), "route opens after reward")
	await frames(12)
	check(c.skill == skill and world.room_depth == 2, "skill persists across rooms")
	for enemy in world.enemies:
		enemy.ai_enabled = false
		enemy.position.x = 800.0
	var target = world.enemies[0]
	target.position = Vector2(p.position.x + 68, p.position.y)
	target.hp = 100
	await frames(3)
	touch(world.hud.centers()[5], true)
	await frames(3)
	touch(world.hud.centers()[5], false)
	check(target.hp == (58 if skill == "flame" else 68) and c.skill_cooldown > 0.0, "touch skill deals advertised damage")
	var after: int = target.hp
	await frames(3)
	Input.action_press("skill")
	await frames(3)
	Input.action_release("skill")
	check(target.hp == after, "cooldown prevents repeated skill damage")
	# Exercise both directional and area abilities in a controlled room.
	c.skill = "nova"
	c.skill_cooldown = 0.0
	p.position.x = 180
	target.position = Vector2(225, p.position.y)
	target.velocity = Vector2.ZERO
	target.hp = 100
	var other = world.enemies[1]
	other.position = Vector2(135, p.position.y)
	other.hp = 100
	await frames(4)
	Input.action_press("skill")
	await frames(3)
	Input.action_release("skill")
	check(target.hp == 68 and other.hp == 68, "nova hits both sides via keyboard")
	c.skill = "flame"
	c.skill_cooldown = 0.0
	target.position = Vector2(225, p.position.y)
	target.velocity = Vector2.ZERO
	other.position = Vector2(135, p.position.y)
	other.velocity = Vector2.ZERO
	target.hp = 100
	other.hp = 100
	await frames(4)
	Input.action_press("skill")
	await frames(3)
	Input.action_release("skill")
	check(target.hp == 58 and other.hp == 100, "cinder wave hits forward only")
	await clear_room(world)
	var weapon: String = world.reward_options[0]
	key(KEY_1)
	check(c.weapon == weapon and world.run_state == "route", "keyboard equips new weapon")
	check(world.select_route(1), "elite route after weapon")
	await frames(12)
	check(c.weapon == weapon and c.skill == "flame", "weapon and skill survive room change")
	for enemy in world.enemies:
		enemy.ai_enabled = false
		enemy.position.x = 800.0
	target = world.enemies[0]
	target.position = Vector2(p.position.x + minf(44.0, c.attack_reach(0) - 4.0), p.position.y)
	target.facing = -1.0
	target.hp = 100
	await frames(3)
	var damage: int = c.attack_damage(0)
	Input.action_press("attack")
	await frames(3)
	Input.action_release("attack")
	await frames(12)
	check(target.hp == 100 - damage and not is_equal_approx(c.attack_reach(0), 43.0), "weapon modifies actual melee hit and reach")
	check(c.attack_duration(0) != 0.24, "weapon changes timing")
	await clear_room(world)
	var relic: String = world.reward_options[2]
	key(KEY_3)
	check(c.relics.get(relic, 0) == 1, "relic acquired")
	check(world.select_route(0), "final room after relic")
	await frames(10)
	check(c.relics.get(relic, 0) == 1 and c.weapon == weapon, "entire build persists")
	c.relics = {"fang": 2, "feather": 2, "heart": 2}
	check(c.attack_damage(0) > damage and c.dash_interval() < 0.28 and c.clear_heal_bonus() == 20, "all relics have stacking gameplay effects")
	p.combat.hp = 30
	var expected: int = mini(100, 30 + int(world.current_room.heal) + 20)
	await clear_room(world)
	check(world.run_state == "cleared" and world.reward_options.is_empty(), "final room concludes without redundant reward")
	check(c.hp == expected, "healing relic applies on actual room clear")
	world.restart_run()
	await frames(8)
	check(c.weapon == "blade" and c.skill == "" and c.relics.is_empty() and c.hp == 100 and c.skill_cooldown == 0.0, "restart clears entire build")
	print("M05 failures: ", failures)
	quit(0 if failures == 0 else 1)
