extends SceneTree

const Route := preload("res://room_route.gd")
const Hex := preload("res://hex_enemy.gd")
const Bolt := preload("res://hex_bolt.gd")
const Boss := preload("res://boss.gd")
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
		enemy.receive_hit(999, 1, 0)
	await frames(4)

func go_next(world, index: int) -> void:
	await clear_room(world)
	world.select_reward(1)
	world.select_route(index)
	await frames(12)

func _wait_state(enemy, wanted: int, limit: int) -> bool:
	for i in range(limit):
		if enemy.state == wanted:
			return true
		await physics_frame
	return false

func place(p, x: float, y: float = 287.0) -> void:
	p.position = Vector2(x, y)
	p.velocity = Vector2.ZERO

func bolt_at(world, p, x: float, y: float, direction: float):
	var bolt := Bolt.new()
	bolt.target = p
	bolt.direction = direction
	world.add_child(bolt)
	bolt.global_position = Vector2(x,y)
	return bolt

func _run() -> void:
	var route := Route.new()
	route.begin(963)
	var final_options := route.next_options(3)
	check(final_options[0].kind == "boss" and final_options[1].kind == "boss_elite", "two final boss routes")
	check(final_options[1].hp > final_options[0].hp and final_options[1].embers > final_options[0].embers, "elite boss tradeoff")
	check(route.terrain(final_options[0]).size() == 3, "unobstructed final arena")
	var world = load("res://main.tscn").instantiate()
	world.seed_override = 963
	root.add_child(world)
	await frames(12)
	var p = world.player
	await go_next(world, 0)
	check(world.room_depth == 2 and world.enemies[-1].get_script() == Hex, "actual second room has hex caster")
	var hex = world.enemies[-1]
	for enemy in world.enemies:
		enemy.ai_enabled = false
		place(enemy, 780)
	place(hex, 198)
	place(p, 90)
	hex.ai_enabled = true
	p.combat.hp = 100
	p.combat.hurt_left = 0
	check(await _wait_state(hex, Hex.State.WINDUP, 60), "caster telegraphs")
	await frames(25)
	check(p.combat.hp == 100, "caster windup deals no instant damage")
	await frames(25)
	check(hex.get_child_count() > 1, "caster fires actual projectile")
	check(p.combat.hp == 100, "travel time before impact")
	await frames(36)
	check(p.combat.hp == 88, "projectile applies 12 damage")
	hex.ai_enabled = false
	p.combat.hurt_left = 0
	place(p, 90)
	var b = bolt_at(world,p,130,287,-1)
	Input.action_press("dash")
	await frames(9)
	Input.action_release("dash")
	check(p.combat.hp == 88 and not is_instance_valid(b), "dash evades and consumes projectile")
	await frames(45)
	p.combat.hurt_left = 0
	place(p, 100)
	b = bolt_at(world,p,180,287,-1)
	Input.action_press("jump")
	await frames(28)
	Input.action_release("jump")
	check(p.combat.hp == 88, "jump avoids projectile")
	if is_instance_valid(b):
		b.queue_free()
	await frames(25)
	# Explicit solid wall fixture placed between a projectile and player.
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	wall.position = Vector2(140, 265)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(10,70)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	wall.add_child(collision)
	world.add_child(wall)
	place(p,100)
	await frames(2)
	b = bolt_at(world,p,185,287,-1)
	await frames(24)
	check(not is_instance_valid(b) and p.combat.hp == 88, "terrain stops projectile")
	wall.queue_free()
	await go_next(world, 1)
	await go_next(world, 1)
	check(world.room_depth == 4 and world.boss != null and world.enemies.size() == 1 and world.boss.elite, "elite boss spawned in final room")
	var boss = world.boss
	check(boss.hp == 290 and boss.phase == 1, "elite starts phase one with 290 HP")
	check(p.combat.skill != "", "upgrades survive into boss fight")
	place(boss,400)
	place(p,368)
	p.combat.hp = 100
	p.combat.hurt_left = 0
	check(await _wait_state(boss, Boss.State.WINDUP, 50) and boss.attack_kind == "slash", "warden first telegraphs slash")
	await frames(23)
	check(p.combat.hp == 100, "slash warning before damage")
	await frames(29)
	check(p.combat.hp == 78 and boss.state == Boss.State.RECOVER, "elite slash damage and recovery")
	await frames(60)
	p.combat.hurt_left = 0
	place(p, boss.position.x - 65)
	check(await _wait_state(boss, Boss.State.WINDUP, 80) and boss.attack_kind == "slam", "warden alternates to slam")
	# Move vertically out of impact range at the actual strike instant.
	while boss.state == Boss.State.WINDUP and boss.state_left > 0.24:
		await frames(1)
	Input.action_press("jump")
	await frames(20)
	Input.action_release("jump")
	check(p.combat.hp == 78, "jump avoids ground slam")
	await frames(65)
	# A player strike during a windup deals damage but does not stun-lock boss.
	place(p, boss.position.x - 24)
	check(await _wait_state(boss, Boss.State.WINDUP, 100), "warden prepares another attack")
	var before: int = boss.hp
	boss.receive_hit(30,1,800)
	check(boss.hp == before-30 and boss.state == Boss.State.WINDUP, "super armor does not negate damage or interrupt windup")
	boss.receive_hit(120,1,0)
	check(boss.phase == 2 and boss.hp == 140, "half health triggers phase two")
	# Exercise phase-two charge selection through normal AI state loop.
	boss.state = Boss.State.IDLE
	boss.attack_count = 3
	boss.charging_left = 0
	place(boss,400)
	place(p,260)
	p.combat.hp = 100
	p.combat.hurt_left = 0
	check(await _wait_state(boss, Boss.State.WINDUP, 50) and boss.attack_kind == "charge" and boss.windup_total < 1.0, "phase two uses faster charge windup")
	await frames(53)
	check(boss.charging_left > 0.0, "charge begins")
	var x: float = boss.position.x
	await frames(26)
	check(boss.position.x < x-70 and p.combat.hp == 74, "charge moves and hits once")
	await frames(12)
	check(p.combat.hp == 74, "charge cannot repeatedly damage")
	boss.receive_hit(999,1,0)
	await frames(5)
	check(world.run_state == "cleared" and world.alive_count == 0 and p.run_locked, "boss defeat clears the run")
	world.restart_run()
	await frames(10)
	check(world.boss == null and world.room_depth == 1 and world.enemies.size() == 3, "retry cleans up boss and projectiles")
	print("M06 failures: ", failures)
	quit(0 if failures == 0 else 1)
