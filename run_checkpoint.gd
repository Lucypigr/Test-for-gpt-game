extends RefCounted
const Upgrades := preload("res://upgrades.gd")
const Gear := preload("res://gear_roll.gd")
const PATH := "user://ashbound_run"
var path: String
var generation := 0
var write_blocked := false
var data: Dictionary = {}

func _init(save_path: String = PATH) -> void:
	path = save_path
	load_run()

func _slot(i: int) -> String:
	return path + ".%d.save" % i

static func valid_room(room: Variant) -> bool:
	if not room is Dictionary:
		return false
	for key in ["depth", "width", "layout", "hp", "embers", "heal"]:
		if not room.get(key) is int:
			return false
	if room.depth < 1 or room.depth > 4 or room.width < 640 or room.width > 1600:
		return false
	if not room.get("title") is String or room.get("kind") not in ["entrance","combat","elite","boss","boss_elite","shop","chest","event"] or not room.get("points") is Array:
		return false
	for p in room.points:
		if not p is int or p < 16 or p >= room.width:
			return false
	return true

static func valid(d: Dictionary) -> bool:
	if d.has("expedition") and not d.expedition is bool:
		return false
	if d.has("expedition_version") and (not d.expedition_version is int or d.expedition_version not in [1,2]):
		return false
	if d.has("chosen_exit") and (not d.chosen_exit is int or d.chosen_exit not in [-1,0,1]):
		return false
	for key in ["chapter","room_depth","route_seed","route_rng","reward_rng","gear_rng","side_rng","gold","embers","attempt","hp","max_hp","power","weapon_rank","skill_rank"]:
		if not d.get(key) is int:
			return false
	if d.chapter < 1 or d.chapter > 3 or d.room_depth < 1 or d.room_depth > 4 or d.gold < 0 or d.embers < 0 or d.attempt < 1:
		return false
	if d.max_hp < 100 or d.max_hp > 130 or d.hp < 1 or d.hp > d.max_hp or d.power < 0 or d.power > 3:
		return false
	if d.weapon_rank < 1 or d.weapon_rank > 3 or d.skill_rank < 1 or d.skill_rank > 3:
		return false
	if d.get("state") not in ["active","reward","route","side","cleared"] or not valid_room(d.get("room")) or d.room.depth != d.room_depth:
		return false
	if not Upgrades.ITEMS.has(d.get("weapon")) or Upgrades.ITEMS[d.weapon].kind != "WEAPON":
		return false
	if d.get("skill") != "" and (not Upgrades.ITEMS.has(d.get("skill")) or Upgrades.ITEMS[d.skill].kind != "SKILL"):
		return false
	if not d.get("weapon_roll") is Dictionary or not d.get("skill_roll") is Dictionary or not Gear.valid(d.weapon_roll,"WEAPON") or not Gear.valid(d.skill_roll,"SKILL"):
		return false
	if not d.get("relics") is Dictionary:
		return false
	for key in d.relics:
		if not Upgrades.ITEMS.has(key) or Upgrades.ITEMS[key].kind != "RELIC" or not d.relics[key] is int or d.relics[key] < 1:
			return false
	for key in ["routes","history","reward_options","reward_rolls","side_kinds","side_options","side_history"]:
		if not d.get(key) is Array:
			return false
	for room in d.routes:
		if not valid_room(room):
			return false
	if d.state in ["route","reward","side"] and d.routes.size() != 2:
		return false
	if d.reward_options.size() != d.reward_rolls.size():
		return false
	for i in range(d.reward_options.size()):
		var item = d.reward_options[i]
		if not Upgrades.ITEMS.has(item) or not d.reward_rolls[i] is Dictionary:
			return false
		if Upgrades.ITEMS[item].kind != "RELIC" and not Gear.valid(d.reward_rolls[i],Upgrades.ITEMS[item].kind):
			return false
	if d.state == "reward" and d.reward_options.size() != 3:
		return false
	if d.side_kinds.size() != 3 or not d.get("side_available") is String or not d.get("side_notice") is String:
		return false
	if d.side_available != "" and d.side_available not in ["shop","chest","event"]:
		return false
	for kind in d.side_kinds:
		if kind not in ["shop","chest","event"]:
			return false
	for key in ["history","side_history"]:
		for item in d[key]:
			if not item is String:
				return false
	for option in d.side_options:
		if not option is Dictionary or option.get("act") not in ["heal","weapon","skill","relic","blood","gold","trade"] or not option.get("cost") is int or not option.get("title") is String or not option.get("desc") is String:
			return false
		if option.act in ["heal","blood","gold","trade"] and not option.get("amount") is int:
			return false
		if option.act in ["relic","blood"] and (not Upgrades.ITEMS.has(option.get("item")) or Upgrades.ITEMS[option.item].kind != "RELIC"):
			return false
	return true

func _read(i: int) -> Dictionary:
	var f := FileAccess.open(_slot(i),FileAccess.READ)
	if f == null or f.get_length() < 8 or f.get_length() > 65536:
		return {}
	var envelope = f.get_var(false)
	if not envelope is Dictionary or not envelope.get("version") is int:
		return {}
	if envelope.version != 1:
		write_blocked = true
		return {}
	if not envelope.get("generation") is int or envelope.generation < 1 or not envelope.get("data") is Dictionary:
		return {}
	if not envelope.data.is_empty() and not valid(envelope.data):
		return {}
	return envelope

func load_run() -> void:
	var a := _read(0)
	var b := _read(1)
	var latest := b if int(b.get("generation",0)) > int(a.get("generation",0)) else a
	if latest.is_empty():
		write_blocked = write_blocked or FileAccess.file_exists(_slot(0)) or FileAccess.file_exists(_slot(1))
		return
	generation = latest.generation
	data = latest.data.duplicate(true)

func save_run(snapshot: Dictionary) -> bool:
	if write_blocked or (not snapshot.is_empty() and not valid(snapshot)):
		return false
	var next := generation + 1
	var f := FileAccess.open(_slot(next % 2),FileAccess.WRITE)
	if f == null:
		return false
	f.store_var({"version":1,"generation":next,"data":snapshot},false)
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok or int(_read(next % 2).get("generation",0)) != next:
		return false
	generation = next
	data = snapshot.duplicate(true)
	return true
