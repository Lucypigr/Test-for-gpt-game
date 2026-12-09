extends SceneTree

const Meta := preload("res://meta_progress.gd")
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

func tap(point: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = point
	event.pressed = true
	root.push_input(event, true)

func cleanup(path: String) -> void:
	for i in range(2):
		var slot := path + ".%d.json" % i
		if FileAccess.file_exists(slot):
			DirAccess.remove_absolute(slot)

func _run() -> void:
	var path := "user://m07_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var profile := Meta.new(path)
	profile.load_profile()
	check(profile.bank == 0 and profile.weapon == "blade" and not profile.write_blocked, "new profile defaults")
	check(not profile.activate("power") and not profile.activate("unknown"), "reject unaffordable and invalid purchases")
	profile.award(100)
	check(profile.bank == 100 and profile.generation == 1, "room currency persisted")
	check(profile.activate("vitality") and profile.vitality == 1 and profile.bank == 92, "buy life talent")
	check(profile.activate("power") and profile.power == 1 and profile.bank == 84, "buy damage talent")
	check(profile.activate("rapier") and profile.weapon == "rapier" and profile.bank == 72, "unlock starter weapon")
	check(profile.activate("flame") and profile.skill == "flame" and profile.bank == 56, "unlock starter skill")
	var restored := Meta.new(path)
	restored.load_profile()
	check(restored.bank == 56 and restored.vitality == 1 and restored.power == 1, "reload currency and talents")
	check(restored.weapon == "rapier" and restored.skill == "flame", "reload selected loadout")
	check(restored.activate("rapier") and restored.weapon == "blade" and restored.bank == 56, "unequip without duplicate charge")
	check(restored.activate("rapier") and restored.weapon == "rapier" and restored.bank == 56, "reequip without duplicate charge")
	check(restored.activate("vitality") and restored.activate("vitality") and restored.vitality == 3, "talent reaches level three")
	check(not restored.activate("vitality") and restored.bank == 16, "maximum level rejects further payment")
	var current_slot := restored.path + ".%d.json" % (restored.generation % 2)
	var broken := FileAccess.open(current_slot, FileAccess.WRITE)
	broken.store_string("{broken")
	broken.close()
	var recovered := Meta.new(path)
	recovered.load_profile()
	check(recovered.generation == restored.generation - 1 and recovered.vitality == 2, "fallback to previous valid save")
	cleanup(path)
	var fail_path := path + "/unavailable/profile"
	var unavailable := Meta.new(fail_path)
	unavailable.bank = 20
	check(not unavailable.activate("power") and unavailable.bank == 20 and unavailable.power == 0 and unavailable.save_failed, "failed purchase rolls back")
	var future_path := path + "_future"
	var future := FileAccess.open(future_path + ".0.json", FileAccess.WRITE)
	future.store_string('{"version":2}')
	future.close()
	var unknown := Meta.new(future_path)
	unknown.load_profile()
	check(unknown.write_blocked and not unknown.save_profile(), "unknown save version protected")
	cleanup(future_path)
	var world = load("res://main.tscn").instantiate()
	world.meta_enabled = true
	world.meta_path = path
	root.add_child(world)
	await frames(5)
	var player = world.player
	check(not world.select_meta(0), "talents cannot be bought mid-combat")
	for enemy in world.enemies:
		enemy.receive_hit(999,1,0)
	await frames(5)
	check(world.run_state == "reward" and world.meta.bank == 3 and world.embers == 3, "room completion awards exactly once")
	await frames(10)
	check(world.meta.bank == 3, "no repeated award during reward menu")
	check(world.select_reward(1) and world.select_route(0), "route remains playable")
	world.meta.award(100)
	player.receive_damage(999)
	await frames(4)
	check(world.run_state == "defeat" and player.defeated, "defeat exposes talent screen")
	tap(world.hud.meta_button().get_center())
	await frames(2)
	check(world.meta_open, "touch opens permanent upgrade screen")
	tap(world.hud.meta_card(0).get_center())
	tap(world.hud.meta_card(1).get_center())
	tap(world.hud.meta_card(2).get_center())
	tap(world.hud.meta_card(4).get_center())
	await frames(3)
	check(world.meta.vitality == 1 and world.meta.power == 1 and world.meta.weapon == "rapier" and world.meta.skill == "flame", "touch purchases all upgrade types")
	check(player.combat.max_hp == 100, "talents only apply next run")
	tap(world.hud.meta_back().get_center())
	tap(world.hud.retry_rect().get_center())
	await frames(5)
	check(world.run_state == "active" and player.combat.max_hp == 110 and player.combat.hp == 110, "restart applies permanent max health")
	check(player.combat.weapon == "rapier" and player.combat.skill == "flame" and player.combat.attack_damage(0) == 10, "starter gear and permanent damage apply")
	for enemy in world.enemies:
		enemy.receive_hit(999,1,0)
	await frames(4)
	world.select_reward(2)
	world.select_route(0)
	await frames(4)
	check(player.combat.max_hp == 110 and player.combat.hp == 110, "extra health carries across rooms")
	var labels := "永久強化持有餘燼清除房間自動保存下輪生效已解鎖武器與技能可免費切換生命強化傷害強化級起始武器起始技能已選擇已滿級回復預設點選裝備返回存檔失敗請勿關閉遊戲"
	var missing := ""
	for c in labels:
		if not world.hud.zh_font.has_char(c.unicode_at(0)):
			missing += c
	check(missing.is_empty(), "all supplemental Chinese glyphs supported: " + missing)
	var saved_bank: int = world.meta.bank
	world.free()
	var reopened = load("res://main.tscn").instantiate()
	reopened.meta_enabled = true
	reopened.meta_path = path
	root.add_child(reopened)
	await frames(4)
	check(reopened.meta.bank == saved_bank and reopened.player.combat.max_hp == 110 and reopened.player.combat.skill == "flame", "new game instance restores profile")
	reopened.free()
	cleanup(path)
	print("M07 failures: ", failures)
	quit(0 if failures == 0 else 1)
