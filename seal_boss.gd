extends "res://dummy.gd"
# The seal priest locks the rune position before resolving its attack.
const Bolt := preload("res://hex_bolt.gd")
const RUNE_RADIUS := 29.0
var elite := false
var phase := 1
var attack_kind := "rune"
var attack_count := 0
var windup_total := 0.95
var rune_x := 0.0
var effect_left := 0.0
var rune_positions: Array[float] = []

func _ready() -> void:
	element_resistant = true
	visual_type = "mage"
	super._ready()

func receive_hit(amount: int, direction: float, _strength: float) -> bool:
	if hp <= 0 or amount <= 0:
		return false
	hp = maxi(0,hp-amount)
	flash = 0.16
	impact_direction = direction
	if hp <= 0:
		state = State.DEAD
		rune_positions.clear()
		effect_left = 0
		for child in get_children():
			if child is Bolt:
				child.queue_free()
	elif hp * 2 <= max_hp:
		phase = 2
	queue_redraw()
	return true

func _prepare(kind: String) -> void:
	attack_kind = kind
	state = State.WINDUP
	windup_total = (1.12 if kind == "rune" else (0.84 if kind == "volley" else 0.72)) * (0.83 if phase == 2 else 1.0)
	state_left = windup_total
	attack_count += 1
	rune_x = target.global_position.x
	rune_positions.assign([rune_x])
	if kind == "rune" and phase == 2:
		rune_positions.assign([rune_x-82, rune_x, rune_x+82])

func _release_attack() -> void:
	effect_left = 0.32
	if not _target_valid():
		return
	var offset: Vector2 = target.global_position - global_position
	if attack_kind == "rune":
		# Only the clearly marked ground columns hit; jumping or leaving them is safe.
		for x in rune_positions:
			if absf(target.global_position.x-x) <= RUNE_RADIUS and target.global_position.y >= 245:
				target.receive_damage(22 + (4 if elite else 0))
				break
	elif attack_kind == "sweep":
		if absf(offset.x) <= 75 and absf(offset.y) <= 30:
			var q := PhysicsRayQueryParameters2D.create(global_position,target.global_position,1,[get_rid()])
			if get_world_2d().direct_space_state.intersect_ray(q).is_empty():
				target.receive_damage(20 + (4 if elite else 0))
	else:
		for d in [-1.0, 1.0]:
			var bolt := Bolt.new()
			bolt.target = target
			bolt.direction = d
			bolt.damage = 17 + (4 if elite else 0)
			bolt.top_level = true
			add_child(bolt)
			bolt.global_position = global_position + Vector2(d*14, 0)
			if phase == 2:
				var upper := Bolt.new()
				upper.target = target
				upper.direction = d
				upper.damage = bolt.damage
				upper.top_level = true
				add_child(upper)
				upper.global_position = global_position + Vector2(d*14, -42)

func _think(dt: float) -> float:
	effect_left = maxf(0, effect_left-dt)
	if not _target_valid():
		state = State.IDLE
		rune_positions.clear()
		effect_left = 0
		return 0
	if state == State.WINDUP:
		state_left -= dt
		if state_left <= 0:
			_release_attack()
			state = State.RECOVER
			state_left = 1.0 if phase == 1 else 0.76
		return 0
	if state == State.RECOVER:
		state_left -= dt
		if state_left <= 0:
			state = State.IDLE
		return 0
	var offset: Vector2 = target.global_position - global_position
	if absf(offset.x) > 3:
		facing = signf(offset.x)
	if is_on_floor() and absf(offset.x) <= 270:
		var kind: String = ["rune", "volley", "sweep"][attack_count % 3]
		if kind == "sweep" and absf(offset.x) > 75:
			return facing * 88.0
		_prepare(kind)
		return 0
	state = State.CHASE
	return facing * 78.0 if absf(offset.x) > 70 else 0.0

func _draw() -> void:
	var sheets: Array = ANIMATIONS["mage"]
	var fade := clampf((0.85-death_time)/0.24,0,1) if hp <= 0 else 1.0
	if fade <= 0:
		return
	var texture: Texture2D = sheets[4] if hp <= 0 else (sheets[2] if state == State.WINDUP or effect_left > 0 else (sheets[1] if absf(velocity.x)>10 else sheets[0]))
	var frame := Art.progress(texture, death_time/0.65) if hp <= 0 else (Art.progress(texture,0.8) if effect_left > 0 else (Art.progress(texture,1.0-state_left/windup_total) if state == State.WINDUP else Art.loop(texture,art_time,8)))
	var hue := Color("#bc90e9") if phase == 2 else Color("#83c6cb")
	hue.a = fade
	if flash > 0 and hp > 0:
		hue = Color.WHITE
	var halo := Vector2(0,-66)
	draw_arc(halo,18,0,TAU,24,Color(hue,0.62*fade),2)
	for i in range(4):
		var a := art_time*0.9+i*PI/2
		var p := halo+Vector2(cos(a),sin(a))*21
		draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),hue)
	Art.draw_frame(self,texture,frame,facing,Vector2(75,101),1.35,hue)
	_draw_hit_sparks()
	if hp <= 0:
		return
	if attack_kind == "rune" and (state == State.WINDUP or effect_left > 0):
		for x in rune_positions:
			var local_x := x-global_position.x
			var ground := 300-global_position.y
			var strength := 1.0-clampf(state_left/windup_total,0,1) if state == State.WINDUP else effect_left/0.32
			draw_rect(Rect2(local_x-RUNE_RADIUS,ground-5,RUNE_RADIUS*2,5),Color(0.83,0.35,0.92,0.55+strength*0.4))
			if state == State.WINDUP:
				draw_rect(Rect2(local_x-RUNE_RADIUS,ground-55,RUNE_RADIUS*2,55),Color(0.68,0.18,0.85,0.10+strength*0.18))
				draw_line(Vector2(local_x,ground-48),Vector2(local_x,ground-4),Color(0.9,0.52,1,0.38+strength*0.4),1)
			else:
				draw_colored_polygon(PackedVector2Array([Vector2(local_x-RUNE_RADIUS,ground),Vector2(local_x-17,ground-40),Vector2(local_x,ground-65),Vector2(local_x+19,ground-35),Vector2(local_x+RUNE_RADIUS,ground)]),Color(0.75,0.35,1,strength*0.8))
				draw_line(Vector2(local_x,ground),Vector2(local_x,ground-54),Color(0.99,0.86,1,strength),5)
	elif state == State.WINDUP:
		if attack_kind == "volley":
			draw_line(Vector2(-270,0),Vector2(270,0),Color(0.9,0.65,1,0.6),2)
			if phase == 2:
				draw_line(Vector2(-270,-42),Vector2(270,-42),Color(0.9,0.65,1,0.6),2)
		else:
			draw_line(Vector2(-75,12),Vector2(75,12),Color(1,0.55,0.69,0.85),5)
	elif attack_kind == "sweep" and effect_left > 0:
		draw_arc(Vector2.ZERO,75,PI,TAU,30,Color(0.95,0.55,1,effect_left/0.32),5)
