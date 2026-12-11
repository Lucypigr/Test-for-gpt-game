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
		push_error("FAIL: " + label)
func _run() -> void:
	var layouts := {}
	var valid := true
	for ch in range(1,4):
		for seed_value in range(40):
			var room := {"depth":1+seed_value%3,"layout":seed_value%9,"kind":"combat"}
			var a := Expedition.new()
			var b := Expedition.new()
			a.generate(seed_value,ch,room)
			b.generate(seed_value,ch,room)
			layouts[str(a.chunks)] = true
			valid = valid and a.rects==b.rects and a.enemies==b.enemies and a.cache==b.cache
			valid = valid and a.rects[0]==Rect2(0,300,a.width,60) and a.waystones.size()==3 and a.visited==[0] and a.activated==[0]
			valid = valid and a.cache.y<220 and a.cache.x>480 and a.cache.x<a.width-480
			for j in range(a.chunks.size()):
				var terrain: Array = Expedition.DESIGNS[a.chunks[j]]
				valid = valid and 300-int(terrain[0][1])<=48
				for k in range(1,3):
					valid = valid and int(terrain[k-1][1])-int(terrain[k][1])<=42
					valid = valid and int(terrain[k][0])-int(terrain[k-1][0])-int(terrain[k-1][2])<=22
	check(valid and layouts.size()>40,"120 seeded maps: deterministic, varied, continuous and reachable by platform height/gap constraints")
	var w = Main.instantiate()
	w.expedition_enabled = true
	w.seed_override = 31
	w.training_mode = true
	w.meta_enabled = false
	root.add_child(w)
	await physics_frame
	var e = w.expedition
	check(e!=null and w.room_width==1920 and w.enemies.size()==4,"new game builds expanded terrain and enemies")
	check(w.camera.limit_right==e.width and w.terrain_bodies.size()==e.rects.size(),"camera and collision geometry match expanded map")
	var first_ledge: Rect2 = e.rects[3]
	w.player.position=Vector2(first_ledge.get_center().x,287)
	for i in range(6):
		await physics_frame
	Input.action_press("jump")
	for i in range(45):
		await physics_frame
	Input.action_release("jump")
	check(absf(w.player.position.y-(first_ledge.position.y-13))<2 and w.player.is_on_floor(),"real physics jump passes through ledge and lands on it")
	w.player.position=e.waystones[0]
	check(not w.expedition_interact() and not w.expedition_travel(1),"remote interaction and unvisited travel rejected")
	w.player.position=e.waystones[1]
	e.visit(w.player.position)
	w.player.combat.hp=63
	w.player.combat.skill_cooldown=2.5
	var old_weapon: String = w.player.combat.weapon
	check(w.expedition_travel(0) and w.player.position==e.waystones[0] and w.player.combat.hp==63 and w.player.combat.skill_cooldown==2.5 and w.player.combat.weapon==old_weapon,"discovered waystone travel preserves combat build and HP")
	w.player.position=e.cache
	e.visit(w.player.position)
	check(w.expedition_interact() and w.gold==14 and e.cache_claimed and not w.expedition_interact(),"physical cache grants once")
	w.player.position=e.exit
	check(w.expedition_interact() and w.run_state=="route" and w.gold==19 and w.player.combat.hp==63,"empty exit gives no equipment or healing, route remains open")
	check(w._snapshot().expedition,"checkpoint records expedition mode")
	check(w.select_route(0) and w.expedition!=null and not w.expedition.cache_claimed,"next route creates a fresh expansion")
	for enemy in w.enemies:
		enemy.hp=0
	w.training_mode=false
	w._process(0)
	check(w.run_state=="active","clearing enemies does not auto-exit")
	w.player.position=w.expedition.exit
	check(w.expedition_interact() and w.run_state=="reward" and not w.reward_options.is_empty(),"physical exit after combat grants equipment choice")
	w.free()
	print("M19 failures: ", failures)
	quit(1 if failures else 0)
