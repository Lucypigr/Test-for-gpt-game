extends RefCounted

const Upgrades := preload("res://upgrades.gd")
const TITLES := {"shop": "神秘商人", "chest": "寶箱房", "event": "神秘事件"}
var rng := RandomNumberGenerator.new()
var kinds: Array[String] = []

func begin(seed_value: int) -> void:
	rng.seed = seed_value ^ 0xA513
	kinds = ["shop", "chest", "event"]
	for i in range(2, 0, -1):
		var j := rng.randi_range(0, i)
		var temp := kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = temp

func kind_at(depth: int) -> String:
	return kinds[depth - 1] if depth >= 1 and depth <= kinds.size() else ""

func room(kind: String, depth: int) -> Dictionary:
	return {"kind": kind, "title": TITLES[kind], "depth": depth, "width": 880, "layout": -2, "points": [], "hp": 0, "embers": 0, "heal": 0}

func relic(skill: String) -> String:
	var items: Array[String] = ["fang", "feather", "heart", "edge", "ward"]
	if skill != "":
		items.append_array(["spirit", "echo"])
	if skill in ["frost", "thunder", "brand"]:
		items.append("element")
	return items[rng.randi_range(0, items.size() - 1)]

func options(kind: String, combat) -> Array[Dictionary]:
	var item := relic(combat.skill)
	var name: String = Upgrades.ITEMS[item].name
	var result: Array[Dictionary] = []
	match kind:
		"shop":
			result.append({"act": "heal", "title": "生命回復", "desc": "回復 30 生命", "cost": 15, "amount": 30})
			if combat.weapon_rank < 3:
				result.append({"act": "weapon", "title": "武器強化", "desc": "武器等級 +1", "cost": 20})
			if combat.skill != "" and combat.skill_rank < 3:
				result.append({"act": "skill", "title": "技能強化", "desc": "技能等級 +1", "cost": 20})
			result.append({"act": "relic", "title": name, "desc": String(Upgrades.ITEMS[item].desc).split("|")[0], "cost": 25, "item": item})
		"chest":
			result = [{"act": "relic", "title": name, "desc": String(Upgrades.ITEMS[item].desc).split("|")[0], "cost": 0, "item": item}, {"act": "gold", "title": "金幣", "desc": "金幣 +18", "cost": 0, "amount": 18}]
		"event":
			if rng.randi_range(0, 1) == 0:
				result = [{"act": "blood", "title": name, "desc": "生命 -12，獲得遺物", "cost": 0, "item": item, "amount": 12}, {"act": "heal", "title": "休息", "desc": "回復 8 生命", "cost": 0, "amount": 8}]
			else:
				result = [{"act": "heal", "title": "幽魂之力", "desc": "回復 35 生命", "cost": 10, "amount": 35}, {"act": "trade", "title": "生命交換", "desc": "生命 -8，金幣 +10", "cost": 0, "amount": 8}]
	return result

static func draw_prop(canvas: Node2D, kind: String) -> void:
	var p := Vector2(320, 300)
	var gold := Color("#e9bc77")
	var dark := Color("#302539")
	match kind:
		"shop":
			canvas.draw_rect(Rect2(p + Vector2(-48, -23), Vector2(96, 23)), Color("#594039"))
			canvas.draw_rect(Rect2(p + Vector2(-54, -26), Vector2(108, 6)), gold)
			canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(-23,-26),p+Vector2(-18,-67),p+Vector2(0,-84),p+Vector2(18,-67),p+Vector2(23,-26)]), dark)
			canvas.draw_rect(Rect2(p+Vector2(-9,-65),Vector2(18,19)), Color("#15121c"))
			for x in [-6, 4]:
				canvas.draw_rect(Rect2(p+Vector2(x,-59),Vector2(3,2)), gold)
		"chest":
			canvas.draw_rect(Rect2(p+Vector2(-28,-34),Vector2(56,34)), Color("#684233"))
			canvas.draw_rect(Rect2(p+Vector2(-30,-25),Vector2(60,5)), gold)
			canvas.draw_rect(Rect2(p+Vector2(-5,-25),Vector2(10,12)), gold)
		"event":
			canvas.draw_rect(Rect2(p+Vector2(-32,-10),Vector2(64,10)), dark)
			canvas.draw_rect(Rect2(p+Vector2(-15,-48),Vector2(30,38)), Color("#64516c"))
			canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-96),p+Vector2(14,-74),p+Vector2(0,-52),p+Vector2(-14,-74)]), Color("#d090e7"))
