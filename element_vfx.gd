extends RefCounted
## Preserve the elemental skill durations and cast origins; use original sprite sheets.
const DURATION := 0.56
const VFX := preload("res://skill_vfx.gd")

static func supports(skill: String) -> bool:
	return skill in ["frost", "thunder", "brand"]

static func draw_effect(node: Node2D, skill: String, left: float, origin: Vector2, direction: float) -> void:
	if supports(skill):
		VFX.draw_effect(node, skill, left, origin, direction, DURATION)
