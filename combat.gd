extends RefCounted

const DURATIONS := [0.24, 0.24, 0.34]
const WINDUP := [0.055, 0.055, 0.075]
const DAMAGE := [12, 15, 24]
const REACH := [43.0, 48.0, 57.0]
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.42
const DASH_SPEED := 460.0

var player: CharacterBody2D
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

func _init(owner: CharacterBody2D) -> void:
	player = owner

func tick(dt: float, attack: bool, dash: bool, axis: float, facing: float) -> bool:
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
		dash_cooldown = DASH_COOLDOWN
		if not player.is_on_floor():
			air_dash_used = true
		stage = 0
		queued = false
	if dash_left > 0.0:
		return false
	if attack:
		if stage == 0:
			_begin(1, facing)
		elif stage < 3:
			queued = true
	if stage > 0:
		elapsed += dt
		if not struck and elapsed >= WINDUP[stage - 1]:
			struck = true
			_strike()
		if elapsed >= DURATIONS[stage - 1]:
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
	for target in player.get_tree().get_nodes_in_group("damageable"):
		if not is_instance_valid(target) or not target.has_method("receive_hit"):
			continue
		var offset: Vector2 = target.global_position - player.global_position
		if offset.x * attack_dir < -5.0 or offset.x * attack_dir > REACH[stage - 1] or absf(offset.y) > 25.0:
			continue
		var query := PhysicsRayQueryParameters2D.create(player.global_position, target.global_position, 1, [player.get_rid()])
		if not player.get_world_2d().direct_space_state.intersect_ray(query).is_empty():
			continue
		if target.receive_hit(DAMAGE[stage - 1], attack_dir, 85.0 + stage * 22.0):
			hitstop = 0.045 if stage < 3 else 0.07

func receive_damage(amount: int) -> bool:
	if amount <= 0 or dash_left > 0.0 or hurt_left > 0.0 or hp <= 0:
		return false
	hp = maxi(0, hp - amount)
	hurt_left = 0.55
	return true

func reset() -> void:
	hp = 100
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
