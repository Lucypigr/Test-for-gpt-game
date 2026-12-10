extends SceneTree
const Status := preload("res://element_status.gd")
const Upgrades := preload("res://upgrades.gd")
const ElementVFX := preload("res://element_vfx.gd")
const Warden := preload("res://boss.gd")
const Priest := preload("res://seal_boss.gd")
const Eye := preload("res://flying_eye.gd")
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

func place(e, x: float, y: float) -> void:
	e.position=Vector2(x,y)
	e.velocity=Vector2.ZERO
	e.hp=100
	e.elements.clear()

func cast() -> void:
	Input.action_press("skill")
	await frames(3)
	Input.action_release("skill")
	await frames(2)

func tap_skill(world) -> void:
	var e := InputEventScreenTouch.new()
	e.index=6
	e.position=world.hud.centers()[5]
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func _run() -> void:
	var status := Status.new()
	status.apply("burn",1,0)
	check(status.tick(0.5)==0 and status.tick(0.5)==6,"burn waits a full second before damage")
	check(status.tick(2.0)==12 and status.burn_ticks==0,"burn produces three ticks total")
	status.apply("burn",3,2)
	check(status.burn_ticks==5 and status.burn_damage==9,"rank and relic scale burning")
	status.tick(1.0)
	status.apply("burn",1,0)
	check(status.burn_ticks==3 and status.burn_damage==6,"reapplication refreshes rather than stacking damage")
	status.apply("chill",1,2)
	status.apply("shock",1,1)
	check(is_equal_approx(status.chill_left,4.4) and is_equal_approx(status.shock_left,4.0),"element relic extends both timed debuffs")
	check(is_equal_approx(status.movement_scale(false),0.55) and is_equal_approx(status.movement_scale(true),0.8),"chill distinguishes ordinary enemy from boss")
	check(is_equal_approx(status.melee_multiplier(),1.25),"shock benefits melee")
	status.tick(4.5)
	check(status.movement_scale(false)==1 and status.melee_multiplier()==1,"timed debuffs expire")
	var gen := Upgrades.new()
	gen.begin(412)
	var skills := {}
	var relics := {}
	for i in range(160):
		var offer := gen.offer("blade","")
		skills[offer[1]]=true
		relics[gen.offer("blade","frost")[2]]=true
	check(skills.size()==5 and skills.has("frost") and skills.has("thunder") and skills.has("brand"),"all five skills appear in seeded offer")
	check(relics.has("element") and relics.size()==8,"elemental relic offered only for elemental build")
	check(gen.offer("blade","thunder",1,2)[1]=="thunder","new skill supports rank upgrades")
	var world=load("res://main.tscn").instantiate()
	world.training_mode=true
	root.add_child(world)
	await frames(12)
	var p=world.player
	var c=p.combat
	p.position=Vector2(240,287)
	p.velocity=Vector2.ZERO
	var front=world.enemies[0]
	var rear=world.enemies[1]
	var far=world.enemies[2]
	place(front,305,287)
	place(rear,175,287)
	place(far,380,287)
	await frames(3)
	c.equip_skill("frost")
	await cast()
	check(front.hp==74 and rear.hp==74 and far.hp==100,"frost actual cast hits both sides inside range")
	check(front.elements.chill_left>2.2 and rear.elements.chill_left>2.2 and far.elements.chill_left==0,"chill only applies to hit enemies")
	check(c.skill_effect=="frost" and c.skill_flash>0 and c.skill_cooldown>4.6,"frost animation and real cooldown")
	var after: int=front.hp
	await cast()
	check(front.hp==after,"cooldown prevents recast")
	front.ai_enabled=true
	front.freeze=0
	front.state=front.State.CHASE
	front.position=Vector2(350,287)
	front.velocity=Vector2.ZERO
	await frames(12)
	check(absf(front.velocity.x)>20 and absf(front.velocity.x)<40,"chill slows actual enemy movement")
	front.ai_enabled=false
	front.elements.clear()
	place(front,380,287)
	place(rear,175,287)
	place(far,420,287)
	await frames(3)
	c.equip_skill("thunder")
	tap_skill(world)
	await frames(5)
	check(front.hp==69 and rear.hp==100 and far.hp==100,"thunder hits long forward range through touch")
	check(front.elements.shock_left>2.8 and rear.elements.shock_left==0,"shock only on struck target")
	front.position=Vector2(270,287)
	front.velocity=Vector2.ZERO
	front.freeze=0
	c.stage=1
	c.attack_dir=1
	c._strike()
	check(front.hp==54,"shocked enemy takes 25 percent more melee damage")
	c.stage=0
	c.hitstop=0
	front.elements.clear()
	place(front,295,287)
	place(rear,175,287)
	place(far,420,287)
	await frames(3)
	c.equip_skill("brand")
	await cast()
	check(front.hp==72 and rear.hp==100 and far.hp==100,"brand actual directional initial damage")
	check(front.elements.burn_ticks==3,"brand applies three burn ticks")
	await frames(62)
	check(front.hp==66 and front.elements.burn_ticks==2,"burn ticks once with no extra cast")
	await frames(120)
	check(front.hp==54 and front.elements.burn_ticks==0,"burn completes exactly three ticks")
	c.equip_skill("brand")
	c.relics={"element":1,"spirit":1}
	check(c.skill_rank==2 and c.skill_damage()==35 and is_equal_approx(c.skill_interval(),4.0),"rank and cooldown relic integrate")
	c.skill_cooldown=0
	place(front,295,287)
	await frames(3)
	await cast()
	check(front.hp==65 and front.elements.burn_ticks==4 and front.elements.burn_damage==8,"element relic grants extra rank-scaled burn tick")
	front.hp=3
	await frames(62)
	check(front.hp==0 and front.state==front.State.DEAD and front.elements.burn_ticks==0,"lethal burn uses normal enemy death")
	var w:=Warden.new()
	w.hp=100
	w.ai_enabled=false
	w.target=p
	world.add_child(w)
	w.position=Vector2(520,270)
	var priest:=Priest.new()
	priest.hp=100
	priest.target=p
	priest.ai_enabled=false
	world.add_child(priest)
	priest.position=Vector2(620,270)
	var eye:=Eye.new()
	eye.hp=10
	eye.target=p
	world.add_child(eye)
	eye.position=Vector2(720,200)
	await frames(3)
	for boss in [w,priest]:
		boss.hp=55
		boss.apply_element("chill",1,0)
		boss.apply_element("burn",1,0)
		boss.state=boss.State.WINDUP
		boss.state_left=20.0
		check(is_equal_approx(boss.element_move_scale(),0.8),"boss has chill resistance")
	eye.apply_element("burn",1,0)
	await frames(62)
	check(w.hp==49 and w.phase==2 and w.state==w.State.WINDUP,"burn advances warden phase without interrupting")
	check(priest.hp==49 and priest.phase==2 and priest.state==priest.State.WINDUP,"burn advances priest phase without interrupting")
	await frames(62)
	check(eye.hp==0 and eye.elements.burn_ticks==0,"airborne enemy receives burn and dies cleanly")
	c.reset_build()
	c.reset()
	c.skill="flame"
	check(c.skill_damage()==42 and c.skill_interval()==5.0,"old flame numbers preserved")
	c.skill="nova"
	check(c.skill_damage()==32 and c.skill_interval()==4.0,"old nova numbers preserved")
	check(ElementVFX.supports("frost") and ElementVFX.supports("thunder") and ElementVFX.supports("brand") and not ElementVFX.supports("flame"),"new effects routed separately")
	world.free()
	for skill in ["frost","thunder","brand"]:
		var seed_value:=0
		for i in range(300):
			gen.begin(i)
			if gen.offer("blade","")[1]==skill:
				seed_value=i
				break
		var run=load("res://main.tscn").instantiate()
		run.seed_override=seed_value
		root.add_child(run)
		await frames(5)
		for e in run.enemies:
			e.receive_hit(999,1,0)
		await frames(4)
		check(run.reward_options[1]==skill and run.select_reward(1) and run.player.combat.skill==skill,skill+" obtainable from real reward")
		run.select_route(0)
		await frames(5)
		check(run.player.combat.skill==skill,skill+" carried into next room")
		run.free()
	print("M12 failures: ",failures)
	quit(0 if failures==0 else 1)
