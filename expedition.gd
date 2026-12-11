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

func generate(seed_value: int, chapter: int, room: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ (chapter * 104729) ^ (int(room.depth) * 73856093) ^ (int(room.layout) * 19349663) ^ (0x2B17 if room.kind == "elite" else 0)
	var count := 4 + (1 if int(room.depth) >= 3 else 0)
	width = count * CHUNK
	rects = [Rect2(0,300,width,60), Rect2(0,0,16,300), Rect2(width-16,0,16,300)]
	enemies.clear()
	chunks.clear()
	visited.clear()
	waystones.clear()
	activated.clear()
	cache_claimed = false
	var treasure_chunk := rng.randi_range(1,count-2)
	for i in range(count):
		var design := (chapter-1)*3 + rng.randi_range(0,2)
		chunks.append(design)
		for platform in DESIGNS[design]:
			rects.append(Rect2(i*CHUNK+int(platform[0]),int(platform[1]),int(platform[2]),12))
		if i == treasure_chunk:
			var high: Array = DESIGNS[design][2]
			cache = Vector2(i*CHUNK+int(high[0])+int(high[2])/2.0,int(high[1])-13)
	waystones = [Vector2(80,287), Vector2(count/2*CHUNK+25,287), Vector2(width-130,287)]
	exit = Vector2(width-45,287)
	enemies.append(rng.randi_range(355,395))
	for i in range(1,count):
		enemies.append(i*CHUNK+rng.randi_range(130,310))
		if room.kind == "elite" or int(room.depth) >= 3:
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
