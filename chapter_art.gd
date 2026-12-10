extends RefCounted
## Shared atlas drawing for the original temple and forge art packs.
## Atlas uses logical pixels at 2x; terrain atlas at 4x. Geometry is unchanged.
static func sky(layer: Node2D, atlas: Texture2D) -> void:
	layer.draw_texture_rect_region(atlas, Rect2(0, 0, 640, 360), Rect2(0, 0, 1280, 720))

static func depth(layer: Node2D, atlas: Texture2D) -> void:
	for i in range(-1, 11):
		layer.draw_texture_rect_region(atlas, Rect2(i * 320, 0, 320, 300), Rect2(0, 720, 640, 600))

static func columns(layer: Node2D, atlas: Texture2D) -> void:
	for i in range(-1, 11):
		layer.draw_texture_rect_region(atlas, Rect2(i * 320, 0, 320, 300), Rect2(640, 720, 640, 600))

static func floor_art(layer: Node2D, tiles: Texture2D, rects: Array[Rect2]) -> void:
	for rect in rects:
		# The side walls use stone fill rather than a misleading walkable ledge.
		var vertical := rect.size.y > 100.0
		for row in range(int(ceil(rect.size.y / 16.0))):
			for col in range(int(ceil(rect.size.x / 32.0))):
				var x := rect.position.x + col * 32.0
				var y := rect.position.y + row * 16.0
				var w := minf(32.0, rect.end.x - x)
				var h := minf(16.0, rect.end.y - y)
				var tile := posmod(col * 7 + row * 3 + int(rect.position.x), 4)
				var src := Rect2(tile * 128, 0 if row == 0 and not vertical else 64, w * 4, h * 4)
				layer.draw_texture_rect_region(tiles, Rect2(x, y, w, h), src)
