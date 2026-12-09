extends RefCounted
## Sheet layout: square frames placed horizontally, with a shared foot anchor.
static func count(tex: Texture2D) -> int:
	return maxi(1, int(float(tex.get_width()) / tex.get_height()))

static func loop(tex: Texture2D, time: float, fps: float) -> int:
	return posmod(int(time * fps), count(tex))

static func progress(tex: Texture2D, fraction: float) -> int:
	return clampi(int(fraction * count(tex)), 0, count(tex) - 1)

static func draw_frame(node: Node2D, tex: Texture2D, frame: int, face: float, anchor: Vector2, scale: float, tint: Color = Color.WHITE, offset: Vector2 = Vector2.ZERO) -> void:
	var side := float(tex.get_height())
	var src := Rect2(Vector2(clampi(frame, 0, count(tex)-1) * side, 0), Vector2(side, side))
	var dest := Rect2(Vector2(0, 13) - anchor * scale + offset, Vector2(side, side) * scale)
	node.draw_set_transform(Vector2.ZERO, 0, Vector2(face, 1))
	node.draw_texture_rect_region(tex, dest, src, tint)
	node.draw_set_transform(Vector2.ZERO)
