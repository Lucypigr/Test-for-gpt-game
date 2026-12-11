extends RefCounted
## Seeded connected terrain modules. Each module has an open ground connection
## on both sides and alternate raised areas; no random geometry can block exit.
const CHUNK := 480
const DESIGNS := [
	[[72,258,64],[150,219,64],[228,180,112],[354,219,64],[424,258,48]],
	[[54,258,72],[140,219,100],[254,180,86],[354,219,72],[440,258,36]],
	[[32,258,80],[126,222,90],[230,183,104],[348,222,80],[442,258,34]],
	[[60,256,72],[146,216,80],[240,176,96],[350,216,76],[440,256,36]],
	[[40,258,88],[142,220,76],[232,182,124],[368,220,64],[446,258,30]],
	[[62,258,64],[140,220,104],[258,181,80],[352,220,76],[442,258,34]],
	[[40,256,80],[134,216,96],[244,176,100],[358,216,66],[438,256,38]],
	[[68,258,76],[158,218,74],[246,178,90],[350,218,70],[434,258,42]],
	[[30,258,84],[128,220,90],[232,181,122],[368,220,70],[452,258,24]],
]
# M20 keeps M19 seeds stable for saved runs while adding authored traversal patterns.
const EXPANDED := [
	[[35,258,116],[145,219,102],[246,181,90],[338,219,104],[435,258,41]],
	[[40,259,100],[130,220,95],[220,182,120],[325,143,95],[410,182,66]],
	[[30,258,160],[188,220,120],[305,181,150]],
	[[50,258,98],[139,218,90],[220,179,120],[325,218,130]],
	[[35,258,92],[115,220,105],[210,182,105],[305,220,80],[390,258,86]],
	[[40,258,94],[125,220,95],[210,181,104],[300,143,95],[385,104,90]],
]
const EXIT_LEDGE := [[45,258,85],[120,220,92],[205,182,92],[285,144,90],[365,106,92]]
var elite_exit := Vector2.ZERO
var merchant := Vector2.ZERO
var merchant_used := false
var version := 1
var rects: Array[Rect2] = []
var enemies: Array[int] = []
var chunks: Array[int] = []
var visited: Array[int] = []
var waystones: Array[Vector2] = []
var activated: Array[int] = []
var cache := Vector2.ZERO
var cache_claimed := false
var exit := Vector2.ZERO
var width := 0

func generate(seed_value: int, chapter: int, room: Dictionary, map_version: int = 1) -> void:
	version = map_version
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ (chapter * 104729) ^ (int(room.depth) * 73856093) ^ (int(room.layout) * 19349663) ^ (0x2B17 if room.kind == "elite" else 0)
	var count := 4 + (1 if int(room.depth) >= 3 else 0)
	if version >= 2:
		count = 7 + (1 if int(room.depth) >= 2 else 0) + (1 if int(room.depth) >= 3 else 0)
	width = count * CHUNK
	rects = [Rect2(0,300,width,60), Rect2(0,0,16,300), Rect2(width-16,0,16,300)]
	enemies.clear()
	chunks.clear()
	visited.clear()
	waystones.clear()
	activated.clear()
	cache_claimed = false
	elite_exit = Vector2.ZERO
	merchant = Vector2.ZERO
	merchant_used = false
	var treasure_chunk := rng.randi_range(1,count-2)
	if version >= 2:
		treasure_chunk = rng.randi_range(1,count/2-1)
		merchant = Vector2((count-2)*CHUNK+240,287)
	for i in range(count):
		var design := (chapter-1)*3 + rng.randi_range(0,2)
		chunks.append(design)
		var pattern: Array = DESIGNS[design]
		if version >= 2 and i > 0:
			var variant := rng.randi_range(0,EXPANDED.size()-1)
			if i > 1 and chunks[i-1] == 9+variant:
				variant = (variant+1+rng.randi_range(0,EXPANDED.size()-2))%EXPANDED.size()
			if i == count-1:
				pattern = EXIT_LEDGE
				chunks[i] = 100
			else:
				pattern = EXPANDED[variant]
				chunks[i] = 9+variant
		for platform in pattern:
			rects.append(Rect2(i*CHUNK+int(platform[0]),int(platform[1]),int(platform[2]),12))
		if i == treasure_chunk:
			var high: Array = pattern[2]
			if version >= 2:
				for candidate in pattern:
					if int(candidate[1]) < int(high[1]):
						high = candidate
			cache = Vector2(i*CHUNK+int(high[0])+int(high[2])/2.0,int(high[1])-13)
	waystones = [Vector2(80,287), Vector2(count/2*CHUNK+25,287), Vector2(width-130,287)]
	exit = Vector2(width-45,287)
	if version >= 2:
		waystones = [Vector2(80,287),Vector2(CHUNK*2+35,287),Vector2(CHUNK*(count/2)+35,287),Vector2(CHUNK*(count-2)+35,287),Vector2(width-130,287)]
		elite_exit = Vector2(width-CHUNK+410,93)
	enemies.append(rng.randi_range(355,395))
	for i in range(1,count):
		enemies.append(i*CHUNK+rng.randi_range(130,310))
		if (room.kind == "elite" or int(room.depth) >= 3) and (version == 1 or i % 2 == 1):
			enemies.append(i*CHUNK+rng.randi_range(360,415))
	visit(Vector2(96,270))

func visit(pos: Vector2) -> bool:
	var changed := false
	var index := clampi(int(pos.x/CHUNK),0,chunks.size()-1)
	if index not in visited:
		visited.append(index)
		changed = true
	for i in range(waystones.size()):
		if i not in activated and pos.distance_to(waystones[i]) < 40:
			activated.append(i)
			changed = true
	return changed

func near_stone(pos: Vector2) -> int:
	for i in activated:
		if pos.distance_to(waystones[i]) < 44:
			return i
	return -1

func can_travel(pos: Vector2, target: int) -> bool:
	return target in activated and near_stone(pos) >= 0 and near_stone(pos) != target

func near_cache(pos: Vector2) -> bool:
	return not cache_claimed and pos.distance_to(cache) < 28

func near_exit(pos: Vector2) -> bool:
	return pos.distance_to(exit) < 42

func near_elite_exit(pos: Vector2) -> bool:
	return version >= 2 and pos.distance_to(elite_exit) < 32

func near_merchant(pos: Vector2) -> bool:
	return version >= 2 and not merchant_used and pos.distance_to(merchant) < 40

func draw_props(node: Node2D) -> void:
	for i in range(waystones.size()):
		var p := waystones[i]
		var active := i in activated
		var color := Color("#74e6ce") if active else Color("#564959")
		node.draw_colored_polygon(PackedVector2Array([p+Vector2(-10,13),p+Vector2(-8,-16),p+Vector2(0,-32),p+Vector2(8,-16),p+Vector2(10,13)]),Color("#202431"))
		node.draw_colored_polygon(PackedVector2Array([p+Vector2(-5,-13),p+Vector2(0,-25),p+Vector2(5,-13),p+Vector2(0,-4)]),color)
		node.draw_rect(Rect2(p+Vector2(-13,8),Vector2(26,5)),color.darkened(0.5))
	var p := cache
	node.draw_rect(Rect2(p+Vector2(-12,1),Vector2(24,12)),Color("#4c3342"))
	node.draw_rect(Rect2(p+Vector2(-12,0),Vector2(24,3)),Color("#7b6870") if cache_claimed else Color("#e8b960"))
	node.draw_rect(Rect2(p+Vector2(-3,1),Vector2(6,7)),Color("#7b6870") if cache_claimed else Color("#ffda92"))
	p = exit
	node.draw_rect(Rect2(p+Vector2(-15,-42),Vector2(30,55)),Color("#422a35"))
	node.draw_rect(Rect2(p+Vector2(-10,-36),Vector2(20,49)),Color("#171422"))
	node.draw_arc(p+Vector2(0,-25),11,PI,TAU,12,Color("#e7b37c"),3)
	node.draw_colored_polygon(PackedVector2Array([p+Vector2(-6,-4),p+Vector2(7,-4),p+Vector2(0,-17)]),Color("#e7b37c"))

	if version >= 2:
		p = elite_exit
		node.draw_rect(Rect2(p+Vector2(-15,-42),Vector2(30,55)),Color("#702d45"))
		node.draw_rect(Rect2(p+Vector2(-10,-36),Vector2(20,49)),Color("#23151e"))
		node.draw_arc(p+Vector2(0,-25),11,PI,TAU,12,Color("#ff8275"),3)
		node.draw_colored_polygon(PackedVector2Array([p+Vector2(-7,-7),p+Vector2(0,-20),p+Vector2(7,-7),p+Vector2(0,0)]),Color("#ff8275"))
		p = merchant
		var tint := Color("#62535a") if merchant_used else Color("#8bd3b5")
		node.draw_rect(Rect2(p+Vector2(-21,0),Vector2(42,13)),Color("#594039"))
		node.draw_colored_polygon(PackedVector2Array([p+Vector2(-14,0),p+Vector2(-10,-29),p+Vector2(0,-42),p+Vector2(10,-29),p+Vector2(14,0)]),Color("#302539"))
		node.draw_rect(Rect2(p+Vector2(-7,-26),Vector2(14,12)),Color("#15121c"))
		node.draw_rect(Rect2(p+Vector2(-5,-22),Vector2(10,2)),tint)
		node.draw_circle(p+Vector2(0,-48),4,tint)
