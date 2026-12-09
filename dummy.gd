extends CharacterBody2D

var hp := 90
var flash := 0.0
var freeze := 0.0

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
	flash = maxf(0.0, flash - dt)
	freeze = maxf(0.0, freeze - dt)
	if freeze <= 0.0:
		if not is_on_floor():
			velocity.y = minf(velocity.y + 1050.0 * dt, 540.0)
		velocity.x = move_toward(velocity.x, 0.0, 650.0 * dt)
		move_and_slide()
	queue_redraw()

func _draw() -> void:
	if hp <= 0:
		draw_rect(Rect2(-11, 7, 22, 6), Color("#62515a"))
		draw_rect(Rect2(2, 3, 8, 7), Color("#9c8880"))
		return
	var armor := Color.WHITE if flash > 0.0 else Color("#77616e")
	draw_rect(Rect2(-8,-13,16,24), armor)
	draw_rect(Rect2(-10,-3,20,14), Color("#48323d"))
	draw_rect(Rect2(-5,-9,10,3), Color("#ff725e"))
	draw_rect(Rect2(-13,-23,26,3), Color("#27222b"))
	draw_rect(Rect2(-13,-23,26.0 * hp / 90.0,3), Color("#d86762"))
