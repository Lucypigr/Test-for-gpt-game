extends RefCounted
## Original high-resolution, fourteen-frame transparent elemental sprite sheets.
const FRAME_COUNT := 14
const FRAME_WIDTH := 224
const FRAME_HEIGHT := 144
const DURATION := 0.42
const SHEETS := {
	"flame": preload("res://assets/ashbound/flame.svg"),
	"nova": preload("res://assets/ashbound/nova.svg"),
	"frost": preload("res://assets/ashbound/frost.svg"),
	"thunder": preload("res://assets/ashbound/thunder.svg"),
	"brand": preload("res://assets/ashbound/brand.svg"),
}

static func texture_for(effect: String) -> Texture2D:
	return SHEETS.get(effect) as Texture2D

static func frame_at(remaining: float, duration: float = DURATION) -> int:
	return clampi(int((1.0 - remaining / duration) * FRAME_COUNT), 0, FRAME_COUNT - 1)

static func draw_effect(node: Node2D, effect: String, remaining: float, origin: Vector2, facing: float, duration: float = DURATION) -> void:
	var texture := texture_for(effect)
	if texture == null or remaining <= 0:
		return
	var region := Rect2(frame_at(remaining, duration) * FRAME_WIDTH, 0, FRAME_WIDTH, FRAME_HEIGHT)
	var dest := Rect2(-18, -48, 168, 96)
	var radial := effect in ["nova", "frost"]
	match effect:
		"nova", "frost":
			dest = Rect2(-104, -55, 208, 100)
		"thunder":
			dest = Rect2(-9, -45, 183, 78)
		"brand":
			dest = Rect2(-4, -52, 124, 84)
	node.draw_set_transform(origin, 0.0, Vector2(1.0 if radial else facing, 1.0))
	node.draw_texture_rect_region(texture, dest, region, Color.WHITE, false, true)
	node.draw_set_transform(Vector2.ZERO)
