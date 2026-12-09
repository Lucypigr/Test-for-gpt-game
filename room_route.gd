extends RefCounted

const ROOM_COUNT := 4
var rng := RandomNumberGenerator.new()

func begin(run_seed: int) -> Dictionary:
	rng.seed = run_seed
	return {"title": "Cemetery Gate", "kind": "entrance", "depth": 1, "width": 1600, "layout": -1, "points": [190, 590, 880], "hp": 51, "embers": 3, "heal": 0}

func next_options(depth: int) -> Array[Dictionary]:
	if depth >= ROOM_COUNT:
		return []
	var next_depth := depth + 1
	if next_depth == ROOM_COUNT:
		return [_boss_room(false), _boss_room(true)]
	return [_make_room(next_depth, false), _make_room(next_depth, true)]

func _boss_room(elite: bool) -> Dictionary:
	return {"title": "Cursed Throne" if elite else "Warden's Gate", "kind": "boss_elite" if elite else "boss", "depth": ROOM_COUNT, "width": 880, "layout": -2, "points": [550], "hp": 290 if elite else 230, "embers": 20 if elite else 12, "heal": 0}

func _make_room(depth: int, elite: bool) -> Dictionary:
	var widths := [960, 1120, 1280]
	var normal_names := ["Forgotten Graves", "Broken Chapel", "Silent Courtyard"]
	var elite_names := ["Crimson Crypt", "Ashen Catacomb", "Moonlit Ossuary"]
	var variant := rng.randi_range(0, 2)
	var width: int = widths[rng.randi_range(0, widths.size() - 1)]
	var count := (3 if elite else 2) + rng.randi_range(0, 1)
	var points: Array[int] = []
	for i in range(count):
		var center := int(220.0 + float(width - 380) * i / maxf(float(count - 1), 1.0))
		points.append(center + rng.randi_range(-24, 24))
	return {
		"title": elite_names[variant] if elite else normal_names[variant],
		"kind": "elite" if elite else "combat",
		"depth": depth,
		"width": width,
		"layout": variant,
		"points": points,
		"hp": (60 if elite else 51) + (depth - 2) * 5,
		"embers": (6 if elite else 3) + depth - 2,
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
		_:
			fractions = [0.30, 0.44, 0.61, 0.78]
			heights = [245.0, 207.0, 216.0, 246.0]
	for i in range(fractions.size()):
		result.append(Rect2(roundf(width * fractions[i]) - 40, heights[i], 80, 12))
	return result
