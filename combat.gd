extends RefCounted

const DURATIONS := [0.24, 0.24, 0.34]
const WINDUP := [0.055, 0.055, 0.075]
const DAMAGE := [12, 15, 24]
const REACH := [43.0, 48.0, 57.0]
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.42
const DASH_SPEED := 460.0
const GearRoll := preload("res://gear_roll.gd")
const VFX := preload("res://skill_vfx.gd")
const ElementVFX := preload("res://element_vfx.gd")
const SKILL_PROFILES := {
	"flame": {"damage": 42, "cooldown": 5.0, "reach": 130.0, "radial": false, "element": ""},
	"nova": {"damage": 32, "cooldown": 4.0, "reach": 86.0, "radial": true, "element": ""},
	"frost": {"damage": 26, "cooldown": 4.8, "reach": 96.0, "radial": true, "element": "chill"},
	"thunder": {"damage": 31, "cooldown": 4.5, "reach": 155.0, "radial": false, "element": "shock"},
	"brand": {"damage": 28, "cooldown": 5.0, "reach": 112.0, "radial": false, "element": "burn"}
}
const WEAPON_PROFILES := {
	"spear": {"duration": [0.28, 0.28, 0.42], "windup": [0.30, 0.30, 0.36], "reach": [67.0, 74.0, 102.0], "damage": [10, 13, 29]},
	"scythe": {"duration": [0.32, 0.35, 0.48], "windup": [0.30, 0.32, 0.36], "reach": [55.0, 61.0, 76.0], "damage": [17, 20, 32]},
	"dagger": {"duration": [0.17, 0.18, 0.26], "windup": [0.24, 0.25, 0.32], "reach": [33.0, 36.0, 45.0], "damage": [8, 10, 16]},
	"hammer": {"duration": [0.37, 0.40, 0.55], "windup": [0.38, 0.40, 0.46], "reach": [51.0, 55.0, 72.0], "damage": [19, 23, 34]}
}

var player: CharacterBody2D
var max_hp := 100
var permanent_damage_level := 0
var hp := 100
var stage := 0
var elapsed := 0.0
var queued := false
var struck := false
var dash_left := 0.0
var dash_cooldown := 0.0
var dash_dir := 1.0
var air_dash_used := false
var hitstop := 0.0
var hurt_left := 0.0
var attack_dir := 1.0
var weapon := "blade"
var skill := ""
var weapon_rank := 1
var skill_rank := 1
var relics: Dictionary = {}
var weapon_roll: Dictionary = {"grade": 0, "affixes": []}
var skill_roll: Dictionary = {"grade": 0, "affixes": []}
var skill_cooldown := 0.0
var skill_flash := 0.0
var skill_dir := 1.0
var skill_origin := Vector2.ZERO
var skill_effect := ""

func attack_duration(index: int) -> float:
	var base := float(WEAPON_PROFILES[weapon].duration[index]) if WEAPON_PROFILES.has(weapon) else float(DURATIONS[index]) * (0.72 if weapon == "rapier" else (1.42 if weapon == "cleaver" else 1.0))
	return base * (0.88 if "swift" in weapon_roll.affixes else 1.0)

func attack_reach(index: int) -> float:
	var base := float(WEAPON_PROFILES[weapon].reach[index]) if WEAPON_PROFILES.has(weapon) else float(REACH[index]) + (16.0 if weapon == "rapier" else (8.0 if weapon == "cleaver" else 0.0))
	return base * (1.15 if "reach" in weapon_roll.affixes else 1.0)

func attack_windup_fraction(index: int) -> float:
	if WEAPON_PROFILES.has(weapon):
		return WEAPON_PROFILES[weapon].windup[index]
	return float(WINDUP[index]) / float(DURATIONS[index])

func attack_radial(index: int) -> bool:
	return weapon in ["scythe", "hammer"] and index == 2

func attack_damage(index: int) -> int:
	var multiplier := 0.78 if weapon == "rapier" else (1.65 if weapon == "cleaver" else 1.0)
	var finish := 1.0 + 0.4 * int(relics.get("edge", 0)) if index == 2 else 1.0
	var base_damage := float(WEAPON_PROFILES[weapon].damage[index]) if WEAPON_PROFILES.has(weapon) else float(DAMAGE[index]) * multiplier
	return maxi(1, roundi(base_damage * (1.0 + 0.2 * int(relics.get("fang", 0))) * (1.0 + 0.10 * permanent_damage_level) * (1.0 + 0.20 * (weapon_rank - 1)) * finish * (1.15 if "fierce" in weapon_roll.affixes else 1.0) * (1.25 if index == 2 and "finish" in weapon_roll.affixes else 1.0)))

func dash_interval() -> float:
	return DASH_COOLDOWN * pow(0.8, int(relics.get("feather", 0)))

func clear_heal_bonus() -> int:
	return 10 * int(relics.get("heart", 0))

func skill_interval() -> float:
	return float(SKILL_PROFILES.get(skill, SKILL_PROFILES["nova"]).cooldown) * pow(0.8, int(relics.get("spirit", 0))) * (0.85 if "quick" in skill_roll.affixes else 1.0)

func skill_damage() -> int:
	return roundi(float(SKILL_PROFILES.get(skill, SKILL_PROFILES["nova"]).damage) * (1.0 + 0.25 * (skill_rank - 1)) * (1.20 if "potent" in skill_roll.affixes else 1.0))

func equip_weapon(item: String, data: Dictionary = {}) -> void:
	if weapon == item:
		weapon_rank = mini(3, weapon_rank + 1)
	else:
		weapon = item
		weapon_rank = 1
		weapon_roll = {"grade": 0, "affixes": []}
	if GearRoll.valid(data, "WEAPON"):
		weapon_roll = data.duplicate(true)

func equip_skill(item: String, data: Dictionary = {}) -> void:
	if skill == item:
		skill_rank = mini(3, skill_rank + 1)
	else:
		skill = item
		skill_rank = 1
		skill_cooldown = 0.0
		skill_roll = {"grade": 0, "affixes": []}
	if GearRoll.valid(data, "SKILL"):
		skill_roll = data.duplicate(true)

func reset_build() -> void:
	weapon = "blade"
	skill = ""
	relics.clear()
	weapon_roll = {"grade": 0, "affixes": []}
	skill_roll = {"grade": 0, "affixes": []}
	weapon_rank = 1
	skill_rank = 1


func _init(owner: CharacterBody2D) -> void:
	player = owner

func tick(dt: float, attack: bool, dash: bool, axis: float, facing: float, cast: bool = false) -> bool:
	skill_cooldown = maxf(0.0, skill_cooldown - dt)
	skill_flash = maxf(0.0, skill_flash - dt)
	dash_left = maxf(0.0, dash_left - dt)
	dash_cooldown = maxf(0.0, dash_cooldown - dt)
	hurt_left = maxf(0.0, hurt_left - dt)
	if player.is_on_floor():
		air_dash_used = false
	if hitstop > 0.0:
		hitstop = maxf(0.0, hitstop - dt)
		if attack and stage > 0 and stage < 3:
			queued = true
		return true
	if dash and dash_cooldown <= 0.0 and dash_left <= 0.0 and not air_dash_used:
		dash_dir = signf(axis) if absf(axis) > 0.1 else facing
		dash_left = DASH_TIME
		dash_cooldown = dash_interval()
		if not player.is_on_floor():
			air_dash_used = true
		stage = 0
		queued = false
	if dash_left > 0.0:
		return false
	if cast and SKILL_PROFILES.has(skill) and skill_cooldown <= 0.0:
		stage = 0
		queued = false
		skill_dir = facing
		skill_cooldown = skill_interval()
		skill_flash = ElementVFX.DURATION if ElementVFX.supports(skill) else VFX.DURATION
		skill_origin = player.global_position
		skill_effect = skill
		var profile: Dictionary = SKILL_PROFILES[skill]
		_hit_targets(profile.reach, skill_damage(), facing, profile.radial, 36.0, 130.0, profile.element)
		return false
	if attack:
		if stage == 0:
			_begin(1, facing)
		elif stage < 3:
			queued = true
	if stage > 0:
		elapsed += dt
		if not struck and elapsed >= attack_windup_fraction(stage - 1) * attack_duration(stage - 1):
			struck = true
			_strike()
		if elapsed >= attack_duration(stage - 1):
			if queued and stage < 3:
				_begin(stage + 1, facing)
			else:
				stage = 0
				queued = false
	return false

func _begin(next: int, facing: float) -> void:
	stage = next
	elapsed = 0.0
	struck = false
	queued = false
	attack_dir = facing

func _strike() -> void:
	var height := 22.0 if weapon == "spear" else (32.0 if weapon == "hammer" and stage == 3 else 25.0)
	if _hit_targets(attack_reach(stage - 1), attack_damage(stage - 1), attack_dir, attack_radial(stage - 1), height, 85.0 + stage * 22.0, "", true):
		hitstop = 0.045 if stage < 3 else (0.10 if weapon == "hammer" else 0.07)
		skill_cooldown = maxf(0.0, skill_cooldown - 0.3 * int(relics.get("echo", 0)) - (0.5 if "resonance" in skill_roll.affixes else 0.0))

func _hit_targets(reach: float, damage: int, direction: float, radial: bool, height: float, force: float, element: String = "", melee: bool = false) -> bool:
	var hit := false
	for target in player.get_tree().get_nodes_in_group("damageable"):
		if not is_instance_valid(target) or not target.has_method("receive_hit"):
			continue
		var offset: Vector2 = target.global_position - player.global_position
		if absf(offset.y) > height or (absf(offset.x) > reach if radial else (offset.x * direction < -5.0 or offset.x * direction > reach)):
			continue
		var query := PhysicsRayQueryParameters2D.create(player.global_position, target.global_position, 1, [player.get_rid()])
		if not player.get_world_2d().direct_space_state.intersect_ray(query).is_empty():
			continue
		var dealt := damage
		if melee and target.has_method("element_melee_multiplier"):
			dealt = roundi(damage * target.element_melee_multiplier())
		var hit_dir := (signf(offset.x) if offset.x != 0 else direction) if radial else direction
		if melee and weapon == "dagger" and absf(offset.x) >= 8.0 and target.has_method("backstab_vulnerable") and target.backstab_vulnerable(hit_dir):
			dealt = roundi(dealt * 1.6)
		var landed: bool
		if melee and weapon == "hammer" and stage == 3 and target.has_method("receive_guard_break"):
			landed = target.receive_guard_break(dealt, hit_dir, force)
		else:
			landed = target.receive_hit(dealt, hit_dir, force)
		if landed:
			hit = true
			if element != "" and target.has_method("apply_element"):
				target.apply_element(element, skill_rank, int(relics.get("element", 0)))
	return hit

func receive_damage(amount: int) -> bool:
	if amount <= 0 or dash_left > 0.0 or hurt_left > 0.0 or hp <= 0:
		return false
	var reduced := maxi(1, roundi(amount * pow(0.85, int(relics.get("ward", 0))) * (0.90 if skill_cooldown > 0.0 and "guard" in skill_roll.affixes else 1.0)))
	hp = maxi(0, hp - reduced)
	hurt_left = 0.55
	return true

func reset() -> void:
	skill_cooldown = 0.0
	skill_flash = 0.0
	skill_effect = ""
	hp = max_hp
	elapsed = 0.0
	struck = false
	attack_dir = 1.0
	dash_dir = 1.0
	stage = 0
	queued = false
	dash_left = 0.0
	dash_cooldown = 0.0
	hitstop = 0.0
	hurt_left = 0.0
	air_dash_used = false
