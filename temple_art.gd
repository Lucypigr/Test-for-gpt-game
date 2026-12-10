extends RefCounted
# Static pixel-style stonework; all draw commands are cached by CanvasItem.
static func sky(layer: Node2D) -> void:
	layer.draw_rect(Rect2(-2, 0, 644, 360), Color("#111322"))
	for i in range(10):
		layer.draw_rect(Rect2(0, i * 36, 640, 36), Color("#121a29").lerp(Color("#302342"), float(i) / 10))
	for x in range(16, 640, 48):
		layer.draw_rect(Rect2(x, 15 + (x * 7) % 90, 2, 2), Color("#4a5364"))

static func depth(layer: Node2D) -> void:
	for x in range(-160, 3200, 160):
		layer.draw_rect(Rect2(x, 0, 154, 300), Color("#1c2032"))
		var center := Vector2(x + 77, 137)
		layer.draw_rect(Rect2(x + 26, 130, 102, 170), Color("#101520"))
		layer.draw_colored_polygon(PackedVector2Array([Vector2(x+26,132),Vector2(x+26,99),Vector2(x+54,66),Vector2(x+100,66),Vector2(x+128,99),Vector2(x+128,132)]), Color("#101520"))
		layer.draw_arc(center, 54, PI, TAU, 12, Color("#363850"), 7)
		layer.draw_rect(Rect2(x + 18, 133, 8, 167), Color("#363850"))
		layer.draw_rect(Rect2(x + 128, 133, 8, 167), Color("#363850"))
		for y in range(160, 300, 25):
			layer.draw_line(Vector2(x, y), Vector2(x + 18, y), Color("#131926"), 2)

static func columns(layer: Node2D) -> void:
	for i in range(-1, 14):
		var x := i * 190 + 52
		layer.draw_rect(Rect2(x-13, -4, 26, 304), Color("#24243a"))
		layer.draw_rect(Rect2(x-11, -4, 4, 304), Color("#45435c"))
		layer.draw_rect(Rect2(x+7, 0, 6, 300), Color("#171827"))
		for y in range(24, 300, 36):
			layer.draw_line(Vector2(x-13,y), Vector2(x+13,y), Color("#151727"), 2)
		layer.draw_rect(Rect2(x-24, 282, 48, 18), Color("#38354d"))
		layer.draw_rect(Rect2(x-24, 0, 48, 22), Color("#38354d"))
		var torch := Vector2(x+26, 172)
		for r in [32, 22, 12]:
			layer.draw_circle(torch, r, Color(0.32, 0.76, 0.82, 0.045))
		layer.draw_rect(Rect2(torch + Vector2(-5,4),Vector2(10,14)), Color("#51546a"))
		layer.draw_colored_polygon(PackedVector2Array([torch+Vector2(-6,4),torch+Vector2(-5,-4),torch+Vector2(1,-15),torch+Vector2(6,-3),torch+Vector2(5,4)]),Color("#59b4be"))
		layer.draw_rect(Rect2(torch+Vector2(-1,-5),Vector2(3,8)),Color("#dbf6dc"))

static func floor_art(layer: Node2D, rects: Array[Rect2], width: int) -> void:
	for rect in rects:
		layer.draw_rect(rect, Color("#242336"))
		for row in range(int(ceil(rect.size.y / 12.0))):
			var y := rect.position.y + row * 12
			for col in range(int(ceil(rect.size.x / 24.0))):
				var x := rect.position.x + col * 24
				var tile := Rect2(x, y, minf(24, rect.end.x-x), minf(12,rect.end.y-y))
				layer.draw_rect(tile.grow(-1), Color("#39384b") if (col+row)%3 == 0 else Color("#303044"))
		layer.draw_rect(Rect2(rect.position,Vector2(rect.size.x,minf(rect.size.y,3))),Color("#777089"))
		layer.draw_rect(Rect2(rect.position+Vector2(0,3),Vector2(rect.size.x,minf(rect.size.y-3,2))),Color("#46415c"))
	for x in range(104, width - 40, 180):
		layer.draw_rect(Rect2(x-9,291,18,8),Color("#454559"))
		layer.draw_colored_polygon(PackedVector2Array([Vector2(x-7,291),Vector2(x-5,278),Vector2(x+1,268),Vector2(x+6,279),Vector2(x+7,291)]),Color("#426d86"))
		layer.draw_line(Vector2(x+1,271),Vector2(x+1,289),Color("#83bdc1"),2)
