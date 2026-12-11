extends SceneTree
const Expedition := preload("res://expedition.gd")
const Main := preload("res://main.tscn")
const Checkpoint := preload("res://run_checkpoint.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS: ", label)
	else:
		failures += 1
		push_error("FAIL: "+label)
func frames(n: int) -> void:
	for i in range(n):
		await physics_frame
func new_world():
	var w = Main.instantiate()
	w.expedition_enabled = true
	w.expedition_version = 2
	w.seed_override = 31
	w.training_mode = true
	w.meta_enabled = false
	root.add_child(w)
	return w
func move_to_x(w, target: float) -> void:
	Input.action_press("move_right")
	for i in range(100):
		if w.player.position.x >= target-6:
			break
		await physics_frame
	Input.action_release("move_right")
	await frames(6)
func _run() -> void:
	var ok := true
	var patterns := {}
	for chapter in range(1,4):
		for seed_value in range(60):
			var depth := 1+seed_value%3
			var room := {"depth":depth,"layout":seed_value%9,"kind":"elite" if seed_value%2==0 else "combat"}
			var a := Expedition.new()
			var b := Expedition.new()
			a.generate(seed_value,chapter,room,2)
			b.generate(seed_value,chapter,room,2)
			patterns[str(a.chunks)] = true
			ok = ok and a.width==(6+depth)*480 and a.chunks.size()==6+depth
			ok = ok and a.rects==b.rects and a.enemies==b.enemies and a.cache==b.cache and a.merchant==b.merchant and a.elite_exit==b.elite_exit
			ok = ok and a.waystones.size()==5 and a.activated==[0] and a.visited==[0]
			ok = ok and a.elite_exit.y==93 and a.cache.x<a.merchant.x and a.merchant.x<a.exit.x and a.elite_exit.distance_to(a.exit)>150
			for pattern in [Expedition.EXIT_LEDGE]+Expedition.EXPANDED:
				ok = ok and 300-int(pattern[0][1])<=45
				for i in range(1,pattern.size()):
					ok = ok and int(pattern[i-1][1])-int(pattern[i][1])<=43
					ok = ok and int(pattern[i][0])-int(pattern[i-1][0])-int(pattern[i-1][2])<=22
	check(ok and patterns.size()>120,"180 expanded maps deterministic, varied, reachable, seven to nine modules with five stones")
	var w = new_world()
	await frames(3)
	var e = w.expedition
	check(w.room_width==3360 and w.enemies.size()==7 and w.camera.limit_right==3360,"actual M20 new map built with expanded camera/enemies")
	check(not w.expedition_travel(4) and not w.expedition_interact(),"cannot use unseen travel or exit")
	w.player.position=e.cache
	check(w.expedition_interact() and w.gold==14,"optional treasure funds merchant")
	w.player.position=e.merchant
	check(not w.expedition_interact() and w.gold==14,"merchant does not charge at full health")
	w.player.combat.hp=50
	check(w.expedition_interact() and w.gold==4 and w.player.combat.hp==75 and not w.expedition_interact(),"merchant purchase heals once and uses real gold")
	w.player.position=e.waystones[3]
	e.visit(w.player.position)
	check(w.expedition_travel(0) and w.player.combat.hp==75 and w.gold==4,"backtrack through discovered stone")
	# Actual physics: ascend the final five ledges using only jump and movement.
	var origin: float = e.width-480
	w.player.position=Vector2(origin+85,287)
	w.player.velocity=Vector2.ZERO
	await frames(8)
	Input.action_press("jump")
	await frames(45)
	Input.action_release("jump")
	await frames(3)
	var climbed: bool = absf(w.player.position.y-245)<2 and w.player.is_on_floor()
	for i in range(1,Expedition.EXIT_LEDGE.size()):
		var prior: Array = Expedition.EXIT_LEDGE[i-1]
		var next: Array = Expedition.EXIT_LEDGE[i]
		await move_to_x(w,origin+int(prior[0])+int(prior[2])-12)
		Input.action_press("jump")
		Input.action_press("move_right")
		for f in range(32):
			if w.player.position.x >= origin+int(next[0])+28:
				break
			await physics_frame
		Input.action_release("move_right")
		await frames(45)
		Input.action_release("jump")
		await frames(3)
		climbed = climbed and absf(w.player.position.y-(int(next[1])-13))<2 and w.player.is_on_floor()
		print("LEDGE ",i," position ",w.player.position)
	check(climbed and e.near_elite_exit(w.player.position),"player climbs all five ledges through real movement and reaches elite gate")
	var tap := InputEventScreenTouch.new()
	tap.pressed=true
	tap.position=w.hud.expedition_action_rect().get_center()
	check(w.hud._expedition_input(tap) and w.chosen_exit==1 and w.run_state=="route","physical elite gate locks route choice")
	var d: Dictionary = w._snapshot()
	check(Checkpoint.valid(d) and d.chosen_exit==1 and d.expedition_version==2,"exit and map version included in valid checkpoint")
	var history_before: int = w.route_history.size()
	check(not w.select_route(0) and w.route_history.size()==history_before,"cannot switch to normal route after choosing elite gate")
	check(w.select_route(1) and w.current_room.kind=="elite" and w.room_width==3840 and w.chosen_exit==-1,"elite route reaches enlarged next map and resets selection")
	w.free()
	w = new_world()
	await frames(3)
	for enemy in w.enemies:
		enemy.ai_enabled=false
	w.training_mode=false
	Input.action_press("move_right")
	for i in range(1400):
		if w.expedition.near_exit(w.player.position):
			break
		await physics_frame
	Input.action_release("move_right")
	check(w.expedition.near_exit(w.player.position) and w.expedition.visited.size()==7 and w.expedition.activated.size()==5,"real ground traversal reveals all seven modules and activates five stones")
	for enemy in w.enemies:
		enemy.hp=0
	check(w.expedition_interact() and w.run_state=="reward" and w.chosen_exit==0,"ground gate selects normal route while retaining battle reward")
	var saved: Dictionary = w._snapshot()
	w.free()
	w=new_world()
	await frames(3)
	w._restore_run(saved)
	check(w.chosen_exit==0 and w.run_state=="reward" and w.select_reward(0),"resume keeps selected gate and earned reward")
	check(not w.select_route(1) and w.select_route(0) and w.current_room.kind=="combat","only selected exit remains after resume and reward")
	w.free()
	print("M20 failures: ",failures)
	quit(1 if failures else 0)
