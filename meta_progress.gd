extends RefCounted
## Two alternating save slots keep the preceding valid profile if a write is interrupted.
const MAX_BANK := 999999
const MAX_LEVEL := 3
const OPTIONS := ["vitality", "power", "rapier", "cleaver", "flame", "nova"]
const COSTS := {"rapier": 12, "cleaver": 18, "flame": 16, "nova": 22}
const START_WEAPONS := ["blade", "rapier", "cleaver"]
const START_SKILLS := ["", "flame", "nova"]
var path := "user://ashbound_progress"
var enabled := true
var bank := 0
var vitality := 0
var power := 0
var unlocked: Array[String] = []
var weapon := "blade"
var skill := ""
var generation := 0
var write_blocked := false
var save_failed := false

func _init(save_path: String = "user://ashbound_progress", persistence: bool = true) -> void:
	path = save_path
	enabled = persistence

func _slot(index: int) -> String:
	return path + ".%d.json" % index

func _integer(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and float(value) >= low and float(value) <= high and floorf(float(value)) == float(value)

func _read(index: int) -> Dictionary:
	var f := FileAccess.open(_slot(index), FileAccess.READ)
	if f == null or f.get_length() > 8192:
		return {}
	var parser := JSON.new()
	if parser.parse(f.get_as_text()) != OK:
		return {}
	var data: Variant = parser.data
	if not data is Dictionary:
		return {}
	if not _integer(data.get("version"), 1, 1):
		if _integer(data.get("version"), 2, 2147483647):
			write_blocked = true
		return {}
	if not _integer(data.get("generation"), 1, 2147483647) or not _integer(data.get("bank"), 0, MAX_BANK):
		return {}
	if not _integer(data.get("vitality"), 0, MAX_LEVEL) or not _integer(data.get("power"), 0, MAX_LEVEL):
		return {}
	if not data.get("unlocked") is Array or not data.get("weapon") is String or not data.get("skill") is String:
		return {}
	var seen: Array[String] = []
	for item in data.unlocked:
		if not item is String or not COSTS.has(item) or seen.has(item):
			return {}
		seen.append(item)
	if not START_WEAPONS.has(data.weapon) or not START_SKILLS.has(data.skill):
		return {}
	if (data.weapon != "blade" and not seen.has(data.weapon)) or (data.skill != "" and not seen.has(data.skill)):
		return {}
	return data

func load_profile() -> void:
	if not enabled:
		return
	var a := _read(0)
	var b := _read(1)
	var data := a
	if int(b.get("generation", 0)) > int(a.get("generation", 0)):
		data = b
	if data.is_empty():
		# Do not overwrite a profile if both existing copies are unreadable.
		write_blocked = write_blocked or FileAccess.file_exists(_slot(0)) or FileAccess.file_exists(_slot(1))
		save_failed = write_blocked
		return
	generation = int(data.generation)
	bank = int(data.bank)
	vitality = int(data.vitality)
	power = int(data.power)
	unlocked.assign(data.unlocked)
	weapon = data.weapon
	skill = data.skill
	save_failed = write_blocked

func save_profile() -> bool:
	if not enabled:
		return true
	if write_blocked or generation >= 2147483647:
		save_failed = true
		return false
	var next := generation + 1
	var f := FileAccess.open(_slot(next % 2), FileAccess.WRITE)
	if f == null:
		save_failed = true
		return false
	f.store_string(JSON.stringify({"version": 1, "generation": next, "bank": bank, "vitality": vitality, "power": power, "unlocked": unlocked, "weapon": weapon, "skill": skill}))
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok or int(_read(next % 2).get("generation", 0)) != next:
		save_failed = true
		return false
	generation = next
	save_failed = false
	return true

func award(amount: int) -> void:
	if not enabled or amount <= 0:
		return
	bank = mini(MAX_BANK, bank + amount)
	save_profile()

func cost(item: String) -> int:
	if item == "vitality" or item == "power":
		var level := vitality if item == "vitality" else power
		return -1 if level >= MAX_LEVEL else 8 + level * 8
	return 0 if unlocked.has(item) else int(COSTS.get(item, -1))

func activate(item: String) -> bool:
	if not enabled or write_blocked or not OPTIONS.has(item):
		return false
	var price := cost(item)
	if price < 0 or bank < price:
		return false
	var previous := [bank, vitality, power, unlocked.duplicate(), weapon, skill]
	bank -= price
	match item:
		"vitality": vitality += 1
		"power": power += 1
		_:
			if not unlocked.has(item):
				unlocked.append(item)
			if START_WEAPONS.has(item):
				weapon = "blade" if weapon == item else item
			else:
				skill = "" if skill == item else item
	if save_profile():
		return true
	bank = previous[0]
	vitality = previous[1]
	power = previous[2]
	unlocked.assign(previous[3])
	weapon = previous[4]
	skill = previous[5]
	return false

func apply_to(combat) -> void:
	combat.max_hp = 100 + vitality * 10
	combat.permanent_damage_level = power
	combat.hp = combat.max_hp
	combat.weapon = weapon
	combat.skill = skill
