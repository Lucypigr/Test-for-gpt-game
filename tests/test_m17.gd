extends SceneTree
const Checkpoint := preload("res://run_checkpoint.gd")
const Main := preload("res://main.tscn")
const Title := preload("res://title.tscn")
var path := "user://m17_test_%d" % Time.get_ticks_usec()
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
func start(resume: bool = false):
	var w = Main.instantiate()
	w.seed_override = 17
	w.training_mode = true
	w.checkpoint_enabled = true
	w.meta_enabled = true
	w.meta_path = path + "_meta"
	w.checkpoint = Checkpoint.new(path)
	if resume:
		w.resume_data = w.checkpoint.data.duplicate(true)
	root.add_child(w)
	return w
func _run() -> void:
	var t = Title.instantiate()
	root.add_child(t)
	t.checkpoint = Checkpoint.new(path)
	check(t.checkpoint.data.is_empty(),"new profile has no continue checkpoint")
	t.launch(true)
	check(not t.launching,"continue without a save is rejected")
	t.free()
	var w = start()
	await frames(3)
	var initial = Checkpoint.new(path).data
	check(initial.state == "active" and initial.hp == 100 and initial.room_depth == 1,"new run saves entry checkpoint")
	w.player.combat.hp = 42
	w.free()
	w = start(true)
	await frames(3)
	check(w.player.combat.hp == 100 and w.enemies.size() == 3,"mid-fight reload restarts room at entrance")
	w.player.combat.hp = 77
	w._complete_room()
	var d = Checkpoint.new(path).data
	check(d.state == "reward" and d.gold > 0 and d.embers > 0,"completed room and pending reward saved")
	var options = w.reward_options.duplicate()
	var routes = w.route_options.duplicate(true)
	var gold = w.gold
	var bank = w.meta.bank
	check(bank == d.embers,"permanent embers awarded once")
	w.free()
	w = start(true)
	await frames(3)
	check(w.run_state=="reward" and w.player.run_locked and w.enemies.is_empty(),"restored reward is not replayed")
	check(w.reward_options == options and w.route_options == routes and w.gold == gold and w.player.combat.hp == 77,"exact pending reward route money and health restored")
	check(w.meta.bank == bank,"resuming reward does not duplicate permanent embers")
	check(w.select_reward(0),"restore permits reward selection")
	var weapon = w.player.combat.weapon
	check(Checkpoint.new(path).data.state=="route","reward selection checkpoint")
	w.free()
	w = start(true)
	await frames(2)
	check(w.run_state=="route" and w.player.combat.weapon==weapon,"weapon survives reload")
	check(w.enter_side_room(),"restored route allows side room")
	var side_data = Checkpoint.new(path).data
	check(side_data.state=="side" and side_data.side_options.size()>0,"side room checkpoint")
	w.free()
	w = start(true)
	await frames(2)
	check(w.run_state=="side" and w.side_options==side_data.side_options,"side choices restored")
	check(w.leave_side_room(),"leave restored side room")
	check(w.select_route(0),"select restored route")
	var now = Checkpoint.new(path).data
	check(now.room_depth==2 and now.state=="active" and now.weapon==weapon,"new room checkpoint keeps build")
	w.free()
	w = start(true)
	await frames(2)
	check(w.room_depth==2 and w.player.combat.weapon==weapon and w.route_history==now.history,"reopened next room restores history")
	var cp := Checkpoint.new(path)
	var bad := cp.data.duplicate(true)
	bad.weapon = "missing"
	check(not cp.save_run(bad),"invalid item cannot overwrite checkpoint")
	check(Checkpoint.new(path).data.weapon==weapon,"valid checkpoint survives invalid save")
	w.run_state = "defeat"
	check(w._save_checkpoint() and Checkpoint.new(path).data.is_empty(),"death invalidates continue")
	var dead := Checkpoint.new(path)
	var corrupt := FileAccess.open(dead._slot(dead.generation%2),FileAccess.WRITE)
	corrupt.store_string("broken")
	corrupt.close()
	check(Checkpoint.new(path).data.is_empty(),"corrupt tombstone does not resurrect defeated run")
	w.free()
	w = start()
	await frames(2)
	var backup := Checkpoint.new(path)
	check(backup.save_run(backup.data),"second valid save slot written")
	var f := FileAccess.open(backup._slot(backup.generation%2),FileAccess.WRITE)
	f.store_string("broken")
	f.close()
	check(not Checkpoint.new(path).data.is_empty(),"corrupt latest slot falls back to previous valid slot")
	w.free()
	t = Title.instantiate()
	root.add_child(t)
	current_scene = t
	t.checkpoint = Checkpoint.new(path)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_N
	key.pressed = true
	t._input(key)
	check(t.confirm_new and not t.launching,"new game requires confirmation when a checkpoint exists")
	var missing := ""
	for ch in "灰燼之誓開始新遊戲返回冒險無存檔第章房間生命重開冒險保留永久強化戰鬥房間：重新開始本房間自動保存存檔失敗再次選擇開始":
		if not t.font.has_char(ch.unicode_at(0)):
			missing += ch
	check(missing.is_empty(),"all title Chinese glyphs render: "+missing)
	key.physical_keycode = KEY_ESCAPE
	t._input(key)
	check(not t.confirm_new,"cancel preserves the previous run")
	key.physical_keycode = KEY_C
	t._input(key)
	await frames(6)
	w = current_scene
	check(w != null and w.has_method("return_to_title") and w.checkpoint_enabled,"title continue actually launches playable world")
	check(w.checkpoint.path == path and w.room_depth == 1,"title passes correct checkpoint into game")
	check(w.return_to_title(),"game returns to menu")
	await frames(6)
	check(current_scene != null and current_scene.has_method("launch"),"menu scene actually restored")
	if is_instance_valid(current_scene):
		current_scene.free()
	for i in range(2):
		DirAccess.remove_absolute(path+".%d.save" % i)
		DirAccess.remove_absolute(path+"_meta.%d.json" % i)
	print("M17 failures: ",failures)
	quit(0 if failures==0 else 1)
