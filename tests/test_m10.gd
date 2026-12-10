extends SceneTree
const Route := preload("res://room_route.gd")
const Priest := preload("res://seal_boss.gd")
const Bolt := preload("res://hex_bolt.gd")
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
func go_next(world, choice: int) -> void:
	await clear_room(world)
	world.select_reward(1)
	world.select_route(choice)
	await frames(6)
func _wait_state(enemy, wanted: int, limit: int) -> bool:
	for i in range(limit):
		if enemy.state == wanted:
			return true
		await physics_frame
	return false
func place(p, x: float, y: float = 287) -> void:
	p.position = Vector2(x,y)
	p.velocity = Vector2.ZERO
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
	var original := route.begin(24)
	var new_room := route.begin(24,2)
	check(new_room.title != original.title and new_room.hp > original.hp and new_room.layout == 3, "chapter two has new entrance and tougher enemies")
	var branches := route.next_options(1)
	check(branches.size()==2 and branches[0].layout >= 3 and branches[1].hp > branches[0].hp, "chapter two seeded branches retain risk-reward")
	var final_routes := route.next_options(3)
	check(final_routes[0].hp==350 and final_routes[1].hp==430, "two new boss arena variants")
	check(route.terrain(final_routes[0]).size()==3, "clear boss arena")
	var world = load("res://main.tscn").instantiate()
	world.seed_override = 24
	root.add_child(world)
	await frames(8)
	check(not world.can_continue() and not world.continue_chapter(), "cannot skip directly to chapter two")
	var p = world.player
	for i in range(3):
		await go_next(world,0)
	await clear_room(world)
	check(world.can_continue() and world.run_state=="cleared", "warden victory opens second chapter")
	var c = p.combat
	c.weapon = "rapier"
	c.weapon_rank = 2
	c.skill = "nova"
	c.skill_rank = 3
	c.relics = {"spirit":1}
	c.hp = 68
	var previous_embers: int = world.embers
	tap(world.hud.continue_rect().get_center())
	await frames(8)
	check(world.chapter==2 and world.room_depth==1 and world.run_state=="active", "touch continuation enters second chapter")
	check(c.hp==68 and c.weapon=="rapier" and c.weapon_rank==2 and c.skill=="nova" and c.skill_rank==3 and c.relics.get("spirit")==1, "continuation preserves complete build and health")
	check(world.embers==previous_embers and world.route_history.size()==5 and world.attempt==1, "history embers and attempt persist")
	check(world.room_width==1120 and world.terrain_bodies.size()==world.room_rects.size(), "temple terrain collision constructed")
	check(not world.continue_chapter(), "duplicate transition refused")
	for i in range(3):
		await go_next(world,0)
	check(world.chapter==2 and world.room_depth==4 and world.boss is Priest and world.boss.hp==350, "second chapter spawns unique final priest")
	var boss = world.boss
	place(boss,400)
	place(p,260)
	c.hp = 100
	c.hurt_left = 0
	check(await _wait_state(boss,Priest.State.WINDUP,60) and boss.attack_kind=="rune", "priest telegraphs targeted rune")
	await frames(25)
	check(c.hp==100 and absf(boss.rune_x-260)<1, "rune locks location and waits")
	await frames(50)
	check(c.hp==78 and boss.state==Priest.State.RECOVER, "rune impacts stationary player once")
	await frames(10)
	check(c.hp==78, "rune does not hit repeatedly")
	boss.attack_count=0
	boss.state=Priest.State.IDLE
	c.hurt_left=0
	place(p,260)
	check(await _wait_state(boss,Priest.State.WINDUP,20), "second rune prepares")
	place(p,315)
	await frames(75)
	check(c.hp==78, "moving out of marked zone avoids rune")
	boss.state=Priest.State.IDLE
	boss.attack_count=0
	place(p,260)
	check(await _wait_state(boss,Priest.State.WINDUP,20), "third rune prepares")
	while boss.state_left>0.22:
		await frames(1)
	Input.action_press("jump")
	await frames(20)
	Input.action_release("jump")
	check(c.hp==78, "jump avoids ground rune")
	await frames(40)
	boss.state=Priest.State.IDLE
	boss.attack_count=1
	place(p,260)
	check(await _wait_state(boss,Priest.State.WINDUP,30) and boss.attack_kind=="volley", "priest prepares ranged bolts")
	await frames(52)
	var bolts := 0
	for child in boss.get_children():
		if child is Bolt:
			bolts += 1
	check(bolts==2,"phase one casts two opposing bolts")
	await frames(60)
	check(c.hp==61,"actual projectile deals damage")
	boss.receive_hit(200,1,100)
	check(boss.hp==150 and boss.phase==2,"half health activates phase two")
	boss.state=Priest.State.IDLE
	boss.attack_count=0
	place(p,260)
	check(await _wait_state(boss,Priest.State.WINDUP,30) and boss.rune_positions.size()==3, "second phase creates three telegraphed columns")
	# Move into the gap between the locked columns, while the new pattern resolves.
	place(p,301)
	await frames(70)
	check(c.hp==61,"phase two gaps are safe")
	boss.state=Priest.State.IDLE
	boss.attack_count=2
	place(p,boss.position.x-32)
	c.hurt_left=0
	check(await _wait_state(boss,Priest.State.WINDUP,30) and boss.attack_kind=="sweep","close-range sweep telegraphs")
	await frames(43)
	check(c.hp==41,"sweep applies actual melee damage")
	boss.state=Priest.State.IDLE
	boss.attack_count=1
	place(p,boss.position.x-140)
	check(await _wait_state(boss,Priest.State.WINDUP,30) and boss.attack_kind=="volley","second phase prepares stronger volley")
	await frames(44)
	bolts=0
	for child in boss.get_children():
		if child is Bolt:
			bolts+=1
	check(bolts==4,"phase two fires two heights in both directions")
	boss.state=Priest.State.IDLE
	boss.attack_count=0
	check(await _wait_state(boss,Priest.State.WINDUP,30),"priest prepares final pattern")
	var before: int=boss.hp
	boss.receive_hit(5,1,1000)
	check(boss.hp==before-5 and boss.state==Priest.State.WINDUP, "priest is damageable but resists stun lock")
	boss.receive_hit(999,1,0)
	await frames(5)
	check(world.run_state=="cleared" and world.chapter==2 and world.can_continue(), "priest victory opens chapter three")
	check(world.route_history.size()==8,"eight rooms recorded")
	check(world.continue_chapter() and world.chapter==3,"third chapter opens after priest victory")
	var font=world.hud.zh_font
	var missing:=""
	var labels:="第 2 章封印祭司封印殿入口深淵王座封印之門幽暗長廊封印之室沉寂石殿深淵祭壇血色石殿幽冥王座第一章通關保留裝備與生命，前往封印殿第二章／C"
	for ch in labels:
		if not font.has_char(ch.unicode_at(0)):
			missing+=ch
	check(missing.is_empty(),"all new Traditional Chinese labels render: "+missing)
	world.player.receive_damage(999)
	await frames(4)
	world.restart_run()
	await frames(6)
	check(world.chapter==1 and world.room_depth==1 and world.embers==0 and c.relics.is_empty() and c.weapon_rank==1, "retry fully resets chapter and run build")
	print("M10 failures: ",failures)
	quit(0 if failures==0 else 1)
