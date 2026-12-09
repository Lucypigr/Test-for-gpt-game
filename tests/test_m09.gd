extends SceneTree

const Upgrades := preload("res://upgrades.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS: ", label)
	else:
		failures += 1
		push_error("FAIL: " + label)

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func clear_room(world) -> void:
	for enemy in world.enemies:
		enemy.receive_hit(999, 1.0, 0.0)
	await frames(4)

func _run() -> void:
	var world = load("res://main.tscn").instantiate()
	world.seed_override = 9876
	root.add_child(world)
	await frames(8)
	var c = world.player.combat
	var gen := Upgrades.new()
	gen.begin(9876)
	var seen := {}
	var valid := true
	for i in range(100):
		var items := gen.offer("blade", "")
		valid = valid and items.size() == 3 and items[0] != "blade" and items[2] not in ["spirit", "echo"]
		seen[items[2]] = true
	check(valid and seen.size() == 5, "unlearned skills do not generate useless skill relics")
	seen.clear()
	for i in range(100):
		var items := gen.offer("rapier", "nova", 2, 2)
		valid = valid and items[0] == "rapier" and items[1] == "nova"
		seen[items[2]] = true
	check(valid and seen.size() == 7, "equipped gear can upgrade and all seven relics can appear")
	var capped := gen.offer("rapier", "nova", 3, 3)
	check(capped[0] != "rapier" and capped[1] != "nova", "max rank cannot waste a reward")
	check(c.attack_damage(0) == 12 and c.attack_damage(2) == 24, "baseline melee unchanged")
	c.skill = "flame"
	check(c.skill_damage() == 42 and is_equal_approx(c.skill_interval(), 5.0), "baseline flame unchanged")
	c.skill = "nova"
	check(c.skill_damage() == 32 and is_equal_approx(c.skill_interval(), 4.0), "baseline nova unchanged")
	c.equip_skill("nova")
	check(c.skill_rank == 2 and c.skill_damage() == 40, "same skill adds 25 percent base damage")
	c.equip_skill("nova")
	c.equip_skill("nova")
	check(c.skill_rank == 3 and c.skill_damage() == 48, "skill rank capped at three")
	c.equip_skill("flame")
	check(c.skill_rank == 1 and c.skill_damage() == 42, "switching skill resets rank")
	c.equip_weapon("rapier")
	var base: int = c.attack_damage(0)
	c.equip_weapon("rapier")
	check(c.weapon_rank == 2 and c.attack_damage(0) > base, "same weapon upgrades actual damage")
	c.equip_weapon("rapier")
	c.equip_weapon("rapier")
	check(c.weapon_rank == 3, "weapon rank capped")
	c.equip_weapon("cleaver")
	check(c.weapon_rank == 1, "new weapon resets rank")
	c.reset_build()
	c.relics = {"edge": 1}
	check(c.attack_damage(0) == 12 and c.attack_damage(1) == 15 and c.attack_damage(2) == 34, "finisher relic buffs only third strike")
	c.relics["edge"] = 2
	check(c.attack_damage(2) == 43, "finisher relic stacks")
	c.skill = "flame"
	c.relics["spirit"] = 2
	check(is_equal_approx(c.skill_interval(), 3.2), "skill cooldown relic stacks")
	c.relics["ward"] = 2
	c.hp = 100
	check(c.receive_damage(20) and c.hp == 86, "ward reduces actual incoming damage")
	check(not c.receive_damage(20) and c.hp == 86, "ward preserves invulnerability")
	c.hurt_left = 0.0
	c.dash_left = 0.1
	check(not c.receive_damage(20), "ward preserves dash protection")
	c.dash_left = 0.0
	c.relics["echo"] = 2
	for enemy in world.enemies:
		enemy.ai_enabled = false
		enemy.position.x = 1000
	await frames(3)
	var target = world.enemies[0]
	target.position = world.player.position + Vector2(30, 0)
	target.hp = 100
	c.attack_dir = 1
	c.stage = 1
	c.skill_cooldown = 3.0
	c._strike()
	check(target.hp == 88 and is_equal_approx(c.skill_cooldown, 2.4), "melee hit reduces skill cooldown once")
	target.position.x = 1000
	c._strike()
	check(is_equal_approx(c.skill_cooldown, 2.4), "miss never refunds cooldown")
	target.position = world.player.position + Vector2(30, 0)
	target.hp = 100
	c.skill_cooldown = 0.2
	c._strike()
	check(is_zero_approx(c.skill_cooldown), "refund clamps at zero")
	c.reset_build()
	c.reset()
	await clear_room(world)
	var weapon: String = world.reward_options[0]
	check(world.select_reward(0) and c.weapon == weapon and c.weapon_rank == 1, "actual reward equips initial weapon")
	check(world.select_route(0), "enter second room")
	await frames(5)
	await clear_room(world)
	check(world.reward_options[0] == weapon, "second room offers actual weapon upgrade")
	var desc := Upgrades.reward_description(weapon, c)
	check(desc.begins_with("武器強化 1 → 2") and desc.contains("+20%|"), "reward displays exact upgrade rank")
	check(world.select_reward(0) and c.weapon_rank == 2, "actual reward upgrades weapon")
	check(world.select_route(0), "enter third room")
	await frames(5)
	check(c.weapon_rank == 2, "rank persists between rooms")
	await clear_room(world)
	check(world.select_reward(0) and c.weapon_rank == 3, "third room can max weapon")
	check(world.select_route(0), "enter boss room")
	await frames(5)
	await clear_room(world)
	check(world.run_state == "cleared" and c.weapon_rank == 3, "upgraded build reaches ending")
	world.restart_run()
	await frames(5)
	check(c.weapon_rank == 1 and c.skill_rank == 1 and c.relics.is_empty(), "restart clears ranks and relics")
	await clear_room(world)
	var chosen_skill: String = world.reward_options[1]
	check(world.select_reward(1) and c.skill == chosen_skill and c.skill_rank == 1, "actual reward equips a skill")
	check(world.select_route(0), "skill build enters second room")
	await frames(5)
	await clear_room(world)
	check(world.reward_options[1] == chosen_skill, "same skill available as upgrade")
	check(Upgrades.reward_description(chosen_skill, c).contains("+25%|"), "skill upgrade description accurate")
	check(world.select_reward(1) and c.skill_rank == 2, "actual skill reward increases rank")
	check(world.select_route(0), "skill build enters third room")
	await frames(5)
	for enemy in world.enemies:
		enemy.ai_enabled = false
		enemy.position.x = 800
	var skill_target = world.enemies[0]
	skill_target.position = world.player.position + Vector2(30, 0)
	skill_target.hp = 100
	await frames(3)
	var upgraded_damage: int = c.skill_damage()
	Input.action_press("skill")
	await frames(3)
	Input.action_release("skill")
	check(skill_target.hp == 100 - upgraded_damage, "upgraded skill deals advertised damage to enemy")
	var font = world.hud.zh_font
	var all_fit := true
	for item in ["rapier", "flame"]:
		c.weapon = "rapier"
		c.skill = "flame"
		for line in Upgrades.reward_description(item, c).split("|"):
			all_fit = all_fit and font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x < 164
			for ch in line:
				all_fit = all_fit and font.has_char(ch.unicode_at(0))
	check(all_fit, "upgrade Chinese labels render and fit reward cards")
	print("M09 failures: ", failures)
	quit(0 if failures == 0 else 1)
