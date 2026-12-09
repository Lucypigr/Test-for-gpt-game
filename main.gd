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
# Tests exercise the original passive target fixture without altering production combat.
var training_mode := false
var enemies: Array[CharacterBody2D] = []
var run_state := "active"
var alive_count := 0
var attempt := 1
const ENEMY_POINTS := [190, 590, 880]
const SPAWN := Vector2(96, 270)

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	player.position = SPAWN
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
	_spawn_enemies()
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = TouchHUD.new()
	hud.name = "HUD"
	hud.player = player
	hud.world = self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

const SKY := preload("res://assets/cemetery/background.png")
const MOUNTAINS := preload("res://assets/cemetery/mountains.png")
const GRAVEYARD := preload("res://assets/cemetery/graveyard.png")
const TILES := preload("res://assets/cemetery/tileset.png")
const TREE_A := preload("res://assets/cemetery/tree-1.png")
const TREE_B := preload("res://assets/cemetery/tree-2.png")
const STATUE := preload("res://assets/cemetery/statue.png")
const BUSH := preload("res://assets/cemetery/bush-small.png")
const STONE := preload("res://assets/cemetery/stone-1.png")

func _spawn_enemies() -> void:
	for x in ENEMY_POINTS:
		var enemy := Dummy.new()
		enemy.position = Vector2(x, 270)
		enemy.ai_enabled = not training_mode
		enemy.hp = 51 if not training_mode else 90
		enemy.target = player
		enemies.append(enemy)
		add_child(enemy)
	alive_count = enemies.size()

func restart_run() -> void:
	if run_state == "active":
		return
	for enemy in enemies:
		remove_child(enemy)
		enemy.queue_free()
	enemies.clear()
	attempt += 1
	run_state = "active"
	player.reset_for_run(SPAWN)
	_spawn_enemies()
	camera.reset_smoothing()
	hud.reset_controls()
	hud.queue_redraw()

func _process(_delta: float) -> void:
	alive_count = 0
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.hp > 0:
			alive_count += 1
	if run_state == "active" and not training_mode:
		if player.defeated:
			run_state = "defeat"
			player.run_locked = true
			hud.reset_controls()
		elif alive_count == 0:
			run_state = "cleared"
			player.run_locked = true
			player.combat.stage = 0
			player.combat.dash_left = 0.0
			hud.reset_controls()
	queue_redraw()

func _draw() -> void:
	var view_left := clampf(camera.get_screen_center_position().x - 320.0, 0.0, 960.0) if is_instance_valid(camera) else 0.0
	draw_rect(Rect2(0, 0, 1600, 360), Color("#18101f"))
	draw_texture_rect(SKY, Rect2(view_left, -14, 640, 374), false, Color(0.82, 0.82, 0.90))
	for i in range(-2, 8):
		draw_texture_rect(MOUNTAINS, Rect2(i * 300 + view_left * 0.74, 38, 300, 280), false, Color(0.76, 0.76, 0.88))
	for i in range(-2, 8):
		draw_texture_rect(GRAVEYARD, Rect2(i * 576 + view_left * 0.37, 132, 576, 184.5), false, Color(0.85, 0.84, 0.96))
	for x in [60, 320, 750, 1200, 1500]:
		var tex: Texture2D = TREE_A if int(x) % 3 == 0 else TREE_B
		draw_texture_rect(tex, Rect2(x - 66, 192, 132, 108), false, Color(0.72, 0.68, 0.83))
	for x in [250, 550, 1000, 1420]:
		draw_texture_rect(STATUE, Rect2(x - 25, 240, 50, 60), false, Color(0.78, 0.72, 0.87))
	for x in [120, 410, 800, 1120, 1540]:
		draw_texture_rect(BUSH, Rect2(x, 280, 28, 20), false)
	for rect in THINGS:
		draw_rect(rect, Color("#201725"))
		if rect.size.y > 100:
			continue
		var x: float = rect.position.x
		while x < rect.end.x:
			var width := minf(32.0, rect.end.x - x)
			var height := minf(rect.size.y, 16.0)
			draw_texture_rect_region(TILES, Rect2(x, rect.position.y, width, height), Rect2(64, 64, width * 2, height * 2))
			x += 32.0
		if rect.size.y > 16:
			for row in range(1, int(ceil(rect.size.y / 16.0))):
				for column in range(int(ceil(rect.size.x / 16.0))):
					var w := minf(16.0, rect.size.x - column * 16.0)
					var h := minf(16.0, rect.size.y - row * 16.0)
					draw_texture_rect_region(TILES, Rect2(rect.position.x + column * 16, rect.position.y + row * 16, w, h), Rect2(80, 80, w * 2, h * 2), Color(0.55, 0.47, 0.66))
	for x in [190, 590, 880, 1280, 1510]:
		draw_texture_rect(STONE, Rect2(x - 10, 270, 20, 30), false, Color(0.75, 0.7, 0.82))
