extends SceneTree
const Route := preload("res://room_route.gd")
const Guard := preload("res://shield_guard.gd")
const Forge := preload("res://forge_boss.gd")
const Eye := preload("res://flying_eye.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, message: String) -> void:
	if ok:
		print("PASS: ",message)
	else:
		failures += 1
		push_error("FAIL: "+message)
func frames(n: int) -> void:
	for i in range(n):
		await physics_frame
func clear_room(world) -> void:
	for enemy in world.enemies:
		enemy.receive_hit(999,1,0)
	await frames(4)
func tap(point: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 1
	e.position = point
	e.pressed = true
	root.push_input(e,true)
	e.pressed = false
	root.push_input(e,true)
func _run() -> void:
	var route := Route.new()
	var first := route.begin(889,3)
	check(first.layout==6 and first.hp==94 and first.title=="熔爐入口","third chapter uses forge terrain")
	var branches := route.next_options(1)
	check(branches.size()==2 and branches[0].layout>=6 and branches[0].layout<=8 and branches[1].hp>branches[0].hp,"forge route variants and elite risk")
	var arena := route.next_options(3)
	check(arena[0].hp==470 and arena[1].hp==560 and route.terrain(arena[0]).size()==3,"forge boss arena and elite variant")
	var world = load("res://main.tscn").instantiate()
	world.seed_override = 889
	root.add_child(world)
	await frames(8)
	var p = world.player
	var c = p.combat
	for act in range(1,3):
		for depth in range(1,4):
			await clear_room(world)
			check(world.run_state=="reward","prior combat reward %d/%d"%[act,depth])
			world.select_reward(1)
			world.select_route(0)
			await frames(4)
		await clear_room(world)
		check(world.can_continue(),"chapter %d completion permits next"%act)
		if act==2:
			c.equip_weapon("spear",{"grade":2,"affixes":["fierce","swift"]})
			c.equip_skill("brand",{"grade":1,"affixes":["quick"]})
			c.hp=72
		var gold: int=world.gold
		var hp: int=c.hp
		tap(world.hud.continue_rect().get_center())
		await frames(4)
		check(world.chapter==act+1 and world.gold==gold and c.hp==hp,"touch transition preserves health and gold")
	check(world.chapter==3 and world.route_history.size()==9 and c.weapon=="spear" and c.weapon_roll.grade==2 and c.skill=="brand" and c.skill_roll.grade==1,"third chapter preserves complete build")
	check(world.enemies[0] is Guard and world.enemies[1] is Eye,"third chapter spawns shield guard and flying enemy")
	var guard = world.enemies[0]
	guard.state=Guard.State.IDLE
	guard.facing=-1
	guard.hp=100
	check(guard.animation_sample()[0]==Guard.SHIELD,"existing shield animation is used")
	guard.receive_hit(20,1,30)
	check(guard.hp==94 and guard.blocked_left>0,"front guard blocks 70 percent")
	guard.receive_hit(20,-1,30)
	check(guard.hp==74,"rear attack bypasses shield")
	guard.state=Guard.State.RECOVER
	guard.receive_hit(20,1,30)
	check(guard.hp==54,"recovery opens vulnerable window")
	guard.state=Guard.State.IDLE
	guard.facing=-1
	guard.receive_hit(10,1,0)
	check(guard.hp==44,"damage over time bypasses guard")
	for depth in range(1,4):
		await clear_room(world)
		check(world.side_available!="","side room remains available in forge")
		world.select_reward(0)
		world.select_route(0)
		await frames(4)
	check(world.boss is Forge and world.room_depth==4 and world.boss.hp==470,"forge warden spawned at final depth")
	var boss = world.boss
	boss.ai_enabled=true
	boss.position=Vector2(430,287)
	boss.facing=-1
	boss.state=Forge.State.IDLE
	boss.receive_hit(20,1,30)
	check(boss.hp==458,"boss frontal armor reduces damage")
	boss.state=Forge.State.RECOVER
	boss.receive_hit(20,1,30)
	check(boss.hp==438,"boss recovery fully vulnerable")
	# Test actual release and hit geometry in the flat arena.
	p.position=Vector2(360,287)
	c.hp=100
	c.hurt_left=0
	boss._prepare("cleave")
	boss._release_attack()
	check(c.hp==76,"cleave hits forward")
	p.position=Vector2(490,287)
	c.hurt_left=0
	boss._release_attack()
	check(c.hp==76,"cleave misses behind boss")
	c.hp=100
	c.hurt_left=0
	p.position=Vector2(300,287)
	boss._prepare("wave")
	boss._release_attack()
	check(c.hp==74,"ground wave deals damage within marked radius")
	c.hurt_left=0
	p.position.y=225
	boss._release_attack()
	check(c.hp==74,"jump clears ground wave")
	p.position=Vector2(300,287)
	c.hurt_left=0
	boss._prepare("crush")
	p.position.x=350
	boss._release_attack()
	check(c.hp==74,"leaving locked crush marker avoids impact")
	p.position.x=300
	boss._release_attack()
	check(c.hp==44,"crush strikes only marked location")
	c.hurt_left=0
	c.dash_left=0.15
	boss._release_attack()
	check(c.hp==44,"dash remains invulnerable")
	c.dash_left=0
	boss._prepare("wave")
	var old_radius: float=boss.locked_radius
	boss.receive_hit(280,1,0)
	check(boss.phase==2 and boss.locked_radius==old_radius,"phase transition never enlarges existing telegraph")
	boss._prepare("wave")
	check(boss.locked_radius>old_radius and boss.windup_total<1.06,"phase two new attacks wider and faster")
	boss.receive_hit(999,1,0)
	await frames(4)
	check(world.run_state=="cleared" and not world.can_continue() and not world.continue_chapter() and world.route_history.size()==12,"final victory after twelve combat rooms")
	var font: Font=world.hud.zh_font
	var chars_ok:=true
	for ch in "熔爐入口熔岩王座熔爐之心熔岩長廊灰燼工坊火焰之室燃燒王座熔爐祭壇烈焰深淵第三章熔爐之王":
		chars_ok=chars_ok and font.has_char(ch.unicode_at(0))
	check(chars_ok,"all forge text uses embedded Traditional Chinese font")
	world.restart_run()
	check(world.chapter==1 and world.route_history.size()==1 and world.gold==0 and c.weapon_roll.grade==0,"restart resets all three chapters")
	world.queue_free()
	await frames(2)
	quit(1 if failures else 0)
