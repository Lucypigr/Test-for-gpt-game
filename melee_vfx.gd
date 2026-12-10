extends RefCounted
## Authored alpha-gradient crescent, thrust and radial impact atlas.
const ATLAS := preload("res://assets/ashbound/melee.svg")
const FRAME := Vector2(448, 384)
const PALETTES := {
	"spear": Color("#91f9e4"),
	"dagger": Color("#8af9dc"),
	"scythe": Color("#c091ff"),
	"hammer": Color("#ffad69"),
	"rapier": Color("#a5ecff"),
	"cleaver": Color("#ff8c94"),
}

static func region_for(weapon: String, radial: bool) -> Rect2:
	var frame := 2 if radial else (1 if weapon in ["spear", "dagger", "rapier"] else 0)
	return Rect2(Vector2(frame * FRAME.x, 0), FRAME)

static func draw_attack(node: Node2D, combat) -> void:
	if combat.stage <= 0 or not combat.struck:
		return
	var stage: int = combat.stage - 1
	var progress := clampf(combat.elapsed / combat.attack_duration(stage), 0.0, 1.0)
	var impact: float = combat.attack_windup_fraction(stage)
	var recovery := clampf((progress - impact) / maxf(0.001, 1.0 - impact), 0, 1)
	var fade := 1.0 - recovery
	var reach: float = combat.attack_reach(stage)
	var radial: bool = combat.attack_radial(stage)
	var tint: Color = PALETTES.get(combat.weapon, Color("#ffdfa6"))
	tint.a = fade
	var dest: Rect2
	var angle := 0.0
	if radial:
		dest = Rect2(-reach - 7, -29, (reach + 7) * 2, 58)
	elif combat.weapon in ["spear", "dagger", "rapier"]:
		dest = Rect2(3, -24, reach + 1, 42)
	else:
		var size := reach * 2.05
		dest = Rect2(-size * 0.49, -size * 0.49, size, size)
		angle = lerpf(-0.55, 0.40, recovery) * (-1.0 if stage == 1 else 1.0)
	node.draw_set_transform(Vector2(0, -3), angle * combat.attack_dir, Vector2(combat.attack_dir, 1))
	node.draw_texture_rect_region(ATLAS, dest, region_for(combat.weapon, radial), tint, false, true)
	node.draw_set_transform(Vector2.ZERO)
