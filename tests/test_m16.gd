extends SceneTree
const Player := preload("res://player.gd")
const Art := preload("res://weapon_art.gd")
const Upgrades := preload("res://upgrades.gd")
const Guard := preload("res://shield_guard.gd")
const Forge := preload("res://forge_boss.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func frames(n: int) -> void:
	for i in range(n):
		await physics_frame
func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS: ", label)
	else:
		failures += 1
		push_error("FAIL: " + label)
func place(e, pos: Vector2, facing: float = -1.0) -> void:
	e.position = pos
	e.hp = 100
	e.facing = facing
	e.velocity = Vector2.ZERO
	e.state = Guard.State.IDLE
func _run() -> void:
	var world = load("res://main.tscn").instantiate()
	world.training_mode = true
	root.add_child(world)
	await frames(8)
	var p = world.player
	var c = p.combat
	p.position = Vector2(240,287)
	p.velocity = Vector2.ZERO
	for e in world.enemies:
		place(e,Vector2(800,287))
	await frames(3)
	var target = world.enemies[0]
	var rear = world.enemies[1]
	c.equip_weapon("dagger")
	check(c.attack_duration(0)==0.17 and c.attack_reach(0)==33.0 and c.attack_damage(0)==8, "dagger fast short-range profile")
	c.stage=1
	c.attack_dir=1
	place(target,p.position+Vector2(24,0))
	c._strike()
	check(target.hp==92,"dagger frontal hit")
	place(target,p.position+Vector2(24,0),1)
	c._strike()
	check(target.hp==87,"dagger backstab applies 60 percent bonus")
	place(target,p.position+Vector2(40,0),1)
	c._strike()
	check(target.hp==100,"dagger first strike misses outside range")
	check(Art.supports("dagger") and p.animation_sample()[0]==Art.body(Player.RUN),"dagger uses distinct lunge art")
	c.equip_weapon("hammer")
	check(c.attack_duration(0)==0.37 and c.attack_damage(2)==34 and c.attack_radial(2) and not c.attack_radial(0),"hammer slow radial finisher profile")
	place(target,p.position+Vector2(50,0))
	place(rear,p.position+Vector2(-40,0))
	c._strike()
	check(target.hp==81 and rear.hp==100,"hammer normal attack directional")
	place(target,p.position+Vector2(60,0))
	place(rear,p.position+Vector2(-60,0))
	c.stage=3
	c._strike()
	check(target.hp==66 and rear.hp==66 and c.hitstop==0.10,"hammer finisher hits both sides with heavy impact")
	check(Art.supports("hammer") and p.animation_sample()[0]==Art.body(Player.ATTACK),"hammer uses custom overhead art")
	place(target,Vector2(800,287))
	place(rear,Vector2(800,287))
	var guard := Guard.new()
	guard.target=p
	guard.ai_enabled=true
	world.add_child(guard)
	place(guard,p.position+Vector2(30,0))
	c.stage=1
	c._strike()
	check(guard.hp==94 and guard.blocked_left>0,"normal hammer strike is blocked")
	place(guard,p.position+Vector2(30,0))
	c.stage=3
	c._strike()
	check(guard.hp==66 and guard.blocked_left==0 and guard.state==Guard.State.RECOVER,"hammer finisher bypasses shield")
	guard.free()
	var boss := Forge.new()
	boss.target=p
	boss.ai_enabled=true
	world.add_child(boss)
	place(boss,p.position+Vector2(30,0))
	c.stage=1
	c._strike()
	check(boss.hp==89,"normal hammer strike respects boss armor")
	place(boss,p.position+Vector2(30,0))
	c.stage=3
	c._strike()
	check(boss.hp==66 and boss.state==Forge.State.IDLE,"hammer finisher bypasses armor without disrupting boss state")
	boss.free()
	c.equip_weapon("hammer",{"grade":1,"affixes":["fierce"]})
	check(c.weapon_rank==2 and c.attack_damage(2)==47,"new weapon integrates rank and affix bonuses")
	world.free()
	await frames(2)
	for weapon in ["dagger","hammer"]:
		var chosen_seed := -1
		for i in range(200):
			var gen := Upgrades.new()
			gen.begin(i)
			if gen.offer("blade","")[0]==weapon:
				chosen_seed=i
				break
		check(chosen_seed>=0,weapon+" appears in seeded rewards")
		world=load("res://main.tscn").instantiate()
		world.seed_override=chosen_seed
		root.add_child(world)
		await frames(6)
		for e in world.enemies:
			e.receive_hit(999,1,0)
		await frames(4)
		check(world.reward_options[0]==weapon and world.select_reward(0),weapon+" selectable in actual reward UI")
		check(world.select_route(0),weapon+" permits onward route")
		await frames(6)
		check(world.player.combat.weapon==weapon,weapon+" persists to next room")
		world.free()
		await frames(2)
	print("M16 failures: ",failures)
	quit(0 if failures==0 else 1)
