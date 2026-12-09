extends Node2D

var target: CharacterBody2D
var direction := 1.0
var damage := 12
var life := 2.0
const SPEED := 190.0

func _physics_process(dt: float) -> void:
	if not is_instance_valid(target) or target.defeated or target.run_locked:
		queue_free()
		return
	life -= dt
	if life <= 0.0:
		queue_free()
		return
	var start := global_position
	var finish := start + Vector2(direction * SPEED * dt, 0)
	var query := PhysicsRayQueryParameters2D.create(start, finish, 1)
	var impact := get_world_2d().direct_space_state.intersect_ray(query)
	if not impact.is_empty():
		finish = impact.position
	var nearest := Geometry2D.get_closest_point_to_segment(target.global_position, start, finish)
	var blocked: bool = not impact.is_empty() and (target.global_position.x - finish.x) * direction >= 0.0
	if not blocked and absf(nearest.x - target.global_position.x) <= 12.0 and absf(nearest.y - target.global_position.y) <= 15.0:
		target.receive_damage(damage)
		queue_free()
		return
	global_position = finish
	if not impact.is_empty():
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, 7, Color(0.55, 0.23, 0.9, 0.35))
	draw_circle(Vector2.ZERO, 4, Color("#a68afa"))
	draw_line(Vector2(-direction * 13, 0), Vector2.ZERO, Color("#e2ccff"), 2)
	draw_circle(Vector2.ZERO, 2, Color("#fff3ff"))
