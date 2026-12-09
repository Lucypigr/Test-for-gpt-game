extends CharacterBody2D

var hp := 90
var flash := 0.0
var freeze := 0.0
var art_time := 0.0
var death_time := 0.0

func _ready() -> void:
	add_to_group("damageable")
	collision_layer = 4
	collision_mask = 1
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(18, 26)
	collider.shape = shape
	add_child(collider)

func receive_hit(amount: int, direction: float, strength: float) -> bool:
	if hp <= 0 or amount <= 0:
		return false
	hp = maxi(0, hp - amount)
	flash = 0.16
	freeze = 0.045
	velocity.x = direction * strength
	queue_redraw()
	return true

func _physics_process(dt: float) -> void:
	art_time += dt
	if hp <= 0:
		death_time += dt
	flash = maxf(0.0, flash - dt)
	freeze = maxf(0.0, freeze - dt)
	if freeze <= 0.0:
		if not is_on_floor():
			velocity.y = minf(velocity.y + 1050.0 * dt, 540.0)
		velocity.x = move_toward(velocity.x, 0.0, 650.0 * dt)
		move_and_slide()
	queue_redraw()

const SKELETON := [preload("res://assets/cemetery/skeleton-1.png"), preload("res://assets/cemetery/skeleton-2.png"), preload("res://assets/cemetery/skeleton-3.png"), preload("res://assets/cemetery/skeleton-4.png"), preload("res://assets/cemetery/skeleton-5.png"), preload("res://assets/cemetery/skeleton-6.png"), preload("res://assets/cemetery/skeleton-7.png"), preload("res://assets/cemetery/skeleton-8.png")]
const DEATH := [preload("res://assets/cemetery/enemy-death-1.png"), preload("res://assets/cemetery/enemy-death-2.png"), preload("res://assets/cemetery/enemy-death-3.png"), preload("res://assets/cemetery/enemy-death-4.png"), preload("res://assets/cemetery/enemy-death-5.png")]
func _draw() -> void:
	if hp <= 0:
		var frame := int(death_time * 13.0)
		if frame < DEATH.size():
			draw_texture_rect(DEATH[frame], Rect2(-17.6, -28.6, 35.2, 41.6), false)
		return
	var art: Texture2D = SKELETON[int(art_time * 8.0) % SKELETON.size()] if absf(velocity.x) > 10.0 else SKELETON[0]
	draw_texture_rect(art, Rect2(-17.6, -28.6, 35.2, 41.6), false, Color(1.0, 0.7, 0.7) if flash > 0.0 else Color.WHITE)
	draw_rect(Rect2(-13,-31,26,3), Color("#27222b"))
	draw_rect(Rect2(-13,-31,26.0 * hp / 90.0,3), Color("#d86762"))
