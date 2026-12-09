extends SceneTree

const Enemy := preload("res://dummy.gd")
const Eye := preload("res://flying_eye.gd")
const Hex := preload("res://hex_enemy.gd")
const Boss := preload("res://boss.gd")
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

func wait_state(enemy, wanted: int, limit: int = 120) -> bool:
	for i in range(limit):
		if enemy.state == wanted:
			return true
		await physics_frame
	return false

func place(body, point: Vector2) -> void:
	body.position = point
	body.velocity = Vector2.ZERO

func _run() -> void:
	var world = load("res://main.tscn").instantiate()
	world.training_mode = true
	root.add_child(world)
	await frames(20)
	var p = world.player
	for e in world.enemies:
		place(e, Vector2(1100,287))
	var goblin := Enemy.new()
	goblin.visual_type = "goblin"
	goblin.target = p
	goblin.position = Vector2(205,270)
	world.add_child(goblin)
	check(goblin.melee_speed() > Enemy.WALK_SPEED and goblin.melee_windup() < Enemy.WINDUP_TIME, "goblin faster than skeleton")
	place(p,Vector2(164,287))
	await frames(20)
	goblin.ai_enabled = true
	check(await wait_state(goblin,Enemy.State.WINDUP), "goblin telegraphs attack")
	var gx := goblin.position.x
	await frames(16)
	check(goblin.position.x < gx - 3 and p.combat.hp == 100, "goblin lunges during windup without premature damage")
	await frames(7)
	check(p.combat.hp == 88, "goblin lunge deals 12")
	goblin.free()
	p.combat.hp = 100
	p.combat.hurt_left = 0
	var mush := Enemy.new()
	mush.visual_type = "mushroom"
	mush.target = p
	mush.position = Vector2(203,270)
	world.add_child(mush)
	check(mush.melee_speed() < Enemy.WALK_SPEED and mush.melee_reach() > Enemy.REACH and mush.melee_windup() > Enemy.WINDUP_TIME, "mushroom trades speed for wide delayed attack")
	place(p,Vector2(160,287))
	await frames(20)
	mush.ai_enabled = true
	check(await wait_state(mush,Enemy.State.WINDUP), "mushroom telegraphs")
	place(p,Vector2(244,287))
	await frames(20)
	check(p.combat.hp == 100, "mushroom attack not instant")
	await frames(30)
	check(p.combat.hp == 81, "mushroom hits behind its facing")
	mush.free()
	p.combat.hp = 100
	p.combat.hurt_left = 0
	var eye := Eye.new()
	eye.target = p
	eye.position = Vector2(700,190)
	eye.ai_enabled = true
	world.add_child(eye)
	await frames(45)
	check(eye.position.y < 210 and eye.animation_sample()[0] == Eye.FLIGHT, "eye stays airborne with flight animation")
	place(p,Vector2(160,287))
	place(eye,Vector2(210,252))
	check(await wait_state(eye,Enemy.State.WINDUP), "eye acquires player and telegraphs dive")
	var aim: Vector2 = eye.dive_target
	await frames(20)
	check(p.combat.hp == 100 and eye.dive_target == aim and eye.animation_sample()[0] == Eye.ATTACK, "eye telegraph locks aim and causes no damage")
	await frames(35)
	check(p.combat.hp == 84, "eye dive hits for 16")
	await frames(12)
	check(p.combat.hp == 84 and eye.state == Enemy.State.RECOVER, "eye deals damage only once during dive")
	p.combat.hp = 100
	p.combat.hurt_left = 0
	eye.state = Enemy.State.CHASE
	eye.dive_left = 0
	place(p,Vector2(160,287))
	place(eye,Vector2(210,252))
	check(await wait_state(eye,Enemy.State.WINDUP), "eye can telegraph again")
	place(p,Vector2(95,287))
	await frames(55)
	check(p.combat.hp == 100, "moving away from telegraphed point dodges eye")
	eye.state = Enemy.State.WINDUP
	eye.state_left = 0.1
	check(eye.receive_hit(12,1,40) and eye.state == Enemy.State.RECOVER and eye.dive_left == 0, "player hit interrupts eye attack")
	check(eye.receive_hit(999,1,0) and eye.hp == 0 and eye.animation_sample()[0] == Eye.DEATH, "eye can be killed and animates death")
	eye.free()
	# Exercise production room spawning (including the minimum-size normal variant).
	world.training_mode = false
	var choices: Array[Dictionary] = world.route_generator.next_options(2)
	world._enter_room(choices[0],100)
	await frames(5)
	check(world.room_depth == 3 and world.enemies.size() >= 3 and world.enemies[0].visual_type == "mushroom", "third room has mushroom and enough encounter slots")
	check(world.enemies[1] is Eye and world.enemies[-1] is Hex, "third room includes actual flying eye and mage")
	check(world.enemies[1].position.y < 220, "eye spawn is above platforms")
	for e in world.enemies:
		e.receive_hit(999,1,0)
	await frames(5)
	check(world.run_state == "reward", "airborne enemy death counts toward room clear")
	print("M08 failures: ",failures)
	quit(0 if failures == 0 else 1)
