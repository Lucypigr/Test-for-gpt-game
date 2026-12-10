extends SceneTree
const Upgrades := preload("res://upgrades.gd")
const Player := preload("res://player.gd")
const WeaponArt := preload("res://weapon_art.gd")
const Art := preload("res://sprite_anim.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS: ",label)
	else:
		failures += 1
		push_error("FAIL: "+label)

func frames(n: int) -> void:
	for i in range(n):
		await physics_frame

func wait_stage(c, wanted: int, limit: int) -> bool:
	for i in range(limit):
		if c.stage == wanted:
			return true
		await physics_frame
	return false

func key_attack() -> void:
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	await frames(2)

func tap_attack(world) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 3
	event.position = world.hud.centers()[3]
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func place(enemy, x: float, y: float) -> void:
	enemy.position = Vector2(x,y)
	enemy.velocity = Vector2.ZERO
	enemy.hp = 100

func _run() -> void:
	var gen := Upgrades.new()
	gen.begin(472)
	var seen := {}
	for i in range(120):
		var offer := gen.offer("blade","")
		seen[offer[0]] = true
	check(seen.size()==4 and seen.has("spear") and seen.has("scythe"), "both new weapons appear in normal rewards")
	check(gen.offer("spear","",2)[0]=="spear" and gen.offer("scythe","",2)[0]=="scythe","both can upgrade")
	check(gen.offer("spear","",3)[0]!="spear","max rank can switch")
	var world = load("res://main.tscn").instantiate()
	world.training_mode = true
	root.add_child(world)
	await frames(12)
	var p = world.player
	var c = p.combat
	p.position = Vector2(240,287)
	p.velocity = Vector2.ZERO
	var front = world.enemies[0]
	var rear = world.enemies[1]
	var far = world.enemies[2]
	place(front,330,287)
	place(rear,150,287)
	place(far,360,287)
	await frames(3)
	c.equip_weapon("spear")
	check(c.attack_reach(0)==67.0 and c.attack_reach(2)==102.0 and c.attack_damage(2)==29,"spear has unique reach and damage")
	check(c.attack_duration(2)>c.attack_duration(0) and not c.attack_radial(2),"thrust finisher remains directional")
	check(WeaponArt.stripped.size()==8,"all custom body sheets cached at startup")
	var spear_body := WeaponArt.body(Player.RUN)
	var scythe_body := WeaponArt.body(Player.ATTACK)
	check(spear_body != Player.RUN and scythe_body != Player.ATTACK and Art.count(spear_body)==8 and Art.count(scythe_body)==6,"distinct weapon body art has valid frame counts")
	check(WeaponArt.body(Player.RUN)==spear_body,"body texture is reused")
	var img := scythe_body.get_image()
	var has_white := false
	var has_body := false
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var pix := img.get_pixel(x,y)
			if pix.a>0.9:
				has_body=true
				if pix.r8==252 and pix.g8==252 and pix.b8==252:
					has_white=true
	check(has_body and not has_white,"sword-only pixels removed from derived attack")
	await key_attack()
	check(c.stage==1 and p.animation_sample()[0]==spear_body,"keyboard starts spear lunge animation")
	await key_attack()
	check(await wait_stage(c,2,36),"second thrust is queued")
	await key_attack()
	check(await wait_stage(c,3,40),"third thrust is queued")
	await frames(14)
	check(front.hp==71 and rear.hp==100 and far.hp==100,"spear finisher hits distant front target only")
	await frames(35)
	check(front.hp==71 and c.stage==0,"finisher damage applied once")
	c.equip_weapon("spear")
	check(c.weapon_rank==2 and c.attack_damage(2)==35,"spear follows weapon upgrade scaling")
	c.equip_weapon("scythe")
	check(c.weapon_rank==1 and c.attack_radial(2) and not c.attack_radial(1),"scythe resets rank and only last hit is radial")
	check(c.attack_reach(2)==76.0 and c.attack_damage(2)==32,"scythe finisher profile")
	place(front,305,287)
	place(rear,175,287)
	place(far,340,287)
	await frames(3)
	tap_attack(world)
	await frames(3)
	check(c.stage==1 and p.animation_sample()[0]==scythe_body,"mobile tap starts scythe animation")
	tap_attack(world)
	check(await wait_stage(c,2,45),"mobile queues second sweep")
	tap_attack(world)
	check(await wait_stage(c,3,45),"mobile queues radial finisher")
	await frames(16)
	check(front.hp==68 and rear.hp==68 and far.hp==100,"scythe third hit attacks both sides within range")
	await frames(40)
	check(front.hp==68 and rear.hp==68 and c.stage==0,"radial hit applies only once")
	# A wall blocks the radial attack the same way it blocks other melee attacks.
	place(front,300,287)
	place(rear,180,287)
	place(far,350,287)
	var wall := StaticBody2D.new()
	wall.collision_layer=1
	wall.position=Vector2(275,280)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size=Vector2(8,50)
	collision.shape=shape
	wall.add_child(collision)
	world.add_child(wall)
	await frames(2)
	c.stage=3
	c.attack_dir=1.0
	c._strike()
	check(front.hp==100 and rear.hp==68,"wall occludes radial weapon skill")
	c.relics={"edge":1,"fang":1}
	check(c.attack_damage(2)==54,"combo and melee relics scale new finisher")
	c.skill="flame"
	check(c.skill_damage()==42 and is_equal_approx(c.skill_interval(),5.0),"separate equipped skill is unchanged")
	c.reset_build()
	check(c.weapon=="blade" and c.weapon_rank==1 and not c.attack_radial(2),"reset restores original weapon")
	world.free()
	for weapon in ["spear","scythe"]:
		var seed_value := 0
		for i in range(200):
			gen.begin(i)
			if gen.offer("blade","")[0]==weapon:
				seed_value=i
				break
		var run = load("res://main.tscn").instantiate()
		run.seed_override=seed_value
		root.add_child(run)
		await frames(5)
		for enemy in run.enemies:
			enemy.receive_hit(999,1,0)
		await frames(4)
		check(run.run_state=="reward" and run.reward_options[0]==weapon,weapon+" appears in actual reward screen")
		check(run.select_reward(0) and run.player.combat.weapon==weapon,weapon+" actual reward equips weapon")
		run.select_route(0)
		await frames(5)
		check(run.player.combat.weapon==weapon,weapon+" carries into next room")
		run.free()
	print("M11 failures: ",failures)
	quit(0 if failures==0 else 1)
