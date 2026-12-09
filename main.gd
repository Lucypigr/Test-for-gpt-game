extends Node2D

const Dummy := preload("res://dummy.gd")
const Player := preload("res://player.gd")
const TouchHUD := preload("res://touch_hud.gd")
const THINGS := [
	Rect2(0, 300, 1600, 60),
	Rect2(0, 0, 16, 300),
	Rect2(1584, 0, 16, 300),
	Rect2(340, 258, 106, 12),
	Rect2(460, 218, 92, 12),
	Rect2(650, 266, 145, 12),
	Rect2(970, 250, 116, 12),
	Rect2(1110, 210, 110, 12),
	Rect2(1350, 265, 100, 12)
]

var player: CharacterBody2D
var camera: Camera2D
var hud: Control

func _ready() -> void:
	for rect in THINGS:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = rect.get_center()
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		collider.shape = shape
		body.add_child(collider)
		add_child(body)
	player = Player.new()
	player.name = "Player"
	player.position = Vector2(96, 270)
	add_child(player)
	camera = Camera2D.new()
	camera.name = "Camera"
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 1600
	camera.limit_bottom = 360
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	player.add_child(camera)
	camera.make_current()
	for x in [190, 590, 880]:
		var dummy := Dummy.new()
		dummy.position = Vector2(x, 270)
		add_child(dummy)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = TouchHUD.new()
	hud.name = "HUD"
	hud.player = player
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1600, 360), Color("#151523"))
	draw_circle(Vector2(235, 86), 39, Color("#54455c"))
	draw_circle(Vector2(235, 86), 31, Color("#8c6c79"))
	for i in range(12):
		var x := i * 140 - 50
		var h := 80 + (i * 53) % 115
		draw_rect(Rect2(x, 300 - h, 76, h), Color("#202032"))
		draw_rect(Rect2(x + 7, 288 - h, 62, 12), Color("#202032"))
		for j in range(3):
			draw_rect(Rect2(x + 12 + j * 19, 312 - h, 6, 23), Color("#171725"))
	for x in range(40, 1600, 173):
		draw_rect(Rect2(x, 110, 12, 190), Color("#292938"))
		draw_rect(Rect2(x - 5, 106, 22, 8), Color("#343242"))
		draw_rect(Rect2(x - 4, 287, 20, 13), Color("#343242"))
	for rect in THINGS:
		draw_rect(rect, Color("#262833"))
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 3)), Color("#68707a"))
		for x in range(int(rect.position.x) + 5, int(rect.end.x) - 5, 21):
			draw_rect(Rect2(x, rect.position.y + 5, 15, 2), Color("#353947"))
	for x in [190, 590, 880, 1280, 1510]:
		draw_circle(Vector2(x, 278), 23, Color(0.9, 0.39, 0.16, 0.10))
		draw_circle(Vector2(x, 278), 12, Color(0.9, 0.39, 0.16, 0.12))
		draw_rect(Rect2(x - 3, 280, 6, 20), Color("#68464a"))
		draw_rect(Rect2(x - 5, 275, 10, 8), Color("#d46b3b"))
		draw_rect(Rect2(x - 2, 270, 4, 10), Color("#ffbd71"))
