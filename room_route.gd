extends RefCounted

const ROOM_COUNT := 4
const CHAPTER_COUNT := 3
var rng := RandomNumberGenerator.new()
var chapter := 1

func begin(run_seed: int, act: int = 1) -> Dictionary:
	chapter = clampi(act, 1, CHAPTER_COUNT)
	rng.seed = run_seed
	if chapter == 3:
		return {"title": "熔爐入口", "kind": "entrance", "depth": 1, "width": 1120, "layout": 6, "points": [240, 490, 770], "hp": 94, "embers": 9, "heal": 18}
	if chapter == 2:
		return {"title": "封印殿入口", "kind": "entrance", "depth": 1, "width": 1120, "layout": 3, "points": [230, 490, 760], "hp": 72, "embers": 6, "heal": 12}
	return {"title": "墓園入口", "kind": "entrance", "depth": 1, "width": 1600, "layout": -1, "points": [190, 590, 880], "hp": 51, "embers": 3, "heal": 0}

func next_options(depth: int) -> Array[Dictionary]:
	if depth >= ROOM_COUNT:
		return []
	var next_depth := depth + 1
	if next_depth == ROOM_COUNT:
		return [_boss_room(false), _boss_room(true)]
	return [_make_room(next_depth, false), _make_room(next_depth, true)]

func _boss_room(elite: bool) -> Dictionary:
	if chapter == 3:
		return {"title": "熔岩王座" if elite else "熔爐之心", "kind": "boss_elite" if elite else "boss", "depth": ROOM_COUNT, "width": 1040, "layout": -2, "points": [620], "hp": 560 if elite else 470, "embers": 50 if elite else 38, "heal": 0}
	if chapter == 2:
		return {"title": "深淵王座" if elite else "封印之門", "kind": "boss_elite" if elite else "boss", "depth": ROOM_COUNT, "width": 960, "layout": -2, "points": [590], "hp": 430 if elite else 350, "embers": 36 if elite else 24, "heal": 0}
	return {"title": "詛咒王座" if elite else "守衛之門", "kind": "boss_elite" if elite else "boss", "depth": ROOM_COUNT, "width": 880, "layout": -2, "points": [550], "hp": 290 if elite else 230, "embers": 20 if elite else 12, "heal": 0}

func _make_room(depth: int, elite: bool) -> Dictionary:
	var widths := [960, 1120, 1280]
	var normal_names := ["遺忘墓地", "破敗教堂", "寂靜庭院"]
	var elite_names := ["血色墓穴", "灰燼地窖", "月下骨堂"]
	var variant := rng.randi_range(0, 2)
	var width: int = widths[rng.randi_range(0, widths.size() - 1)]
	var count := (3 if elite else 2) + rng.randi_range(0, 1) + (1 if depth >= 3 else 0)
	var points: Array[int] = []
	for i in range(count):
		var center := int(220.0 + float(width - 380) * i / maxf(float(count - 1), 1.0))
		points.append(center + rng.randi_range(-24, 24))
	if chapter == 2:
		normal_names = ["幽暗長廊", "封印之室", "沉寂石殿"]
		elite_names = ["深淵祭壇", "血色石殿", "幽冥王座"]
	elif chapter == 3:
		normal_names = ["熔岩長廊", "灰燼工坊", "火焰之室"]
		elite_names = ["燃燒王座", "熔爐祭壇", "烈焰深淵"]
	return {
		"title": elite_names[variant] if elite else normal_names[variant],
		"kind": "elite" if elite else "combat",
		"depth": depth,
		"width": width,
		"layout": variant + (chapter - 1) * 3,
		"points": points,
		"hp": (60 if elite else 51) + (depth - 2) * 5 + 22 * (chapter - 1),
		"embers": (6 if elite else 3) + depth - 2 + 4 * (chapter - 1),
		"heal": 20 if elite else 12
	}

func terrain(room: Dictionary) -> Array[Rect2]:
	var width: float = float(room["width"])
	var result: Array[Rect2] = [Rect2(0, 300, width, 60), Rect2(0, 0, 16, 300), Rect2(width - 16, 0, 16, 300)]
	if int(room["layout"]) == -2:
		return result
	var fractions: Array[float]
	var heights: Array[float]
	match int(room["layout"]):
		0:
			fractions = [0.29, 0.43, 0.73]
			heights = [247.0, 209.0, 235.0]
		1:
			fractions = [0.25, 0.52, 0.64, 0.83]
			heights = [235.0, 250.0, 211.0, 242.0]
		2:
			fractions = [0.30, 0.44, 0.61, 0.78]
			heights = [245.0, 207.0, 216.0, 246.0]
		3:
			fractions = [0.27, 0.50, 0.74]
			heights = [250.0, 214.0, 250.0]
		4:
			fractions = [0.22, 0.40, 0.63, 0.82]
			heights = [258.0, 225.0, 225.0, 258.0]
		6:
			fractions = [0.24, 0.42, 0.68, 0.84]
			heights = [255.0, 216.0, 230.0, 255.0]
		7:
			fractions = [0.23, 0.49, 0.76]
			heights = [236.0, 198.0, 236.0]
		8:
			fractions = [0.29, 0.48, 0.69, 0.82]
			heights = [254.0, 210.0, 226.0, 254.0]
		_:
			fractions = [0.31, 0.48, 0.66]
			heights = [240.0, 202.0, 240.0]
	for i in range(fractions.size()):
		result.append(Rect2(roundf(width * fractions[i]) - 40, heights[i], 80, 12))
	return result
