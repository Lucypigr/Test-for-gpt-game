extends "res://dummy.gd"
# The forge warden has armored guard windows and three distinct attacks.
const SHIELD := preload("res://assets/luizmelo-fantasy/skeleton/shield.png")
var elite := false
var phase := 1
var attack_count := 0
var attack_kind := "cleave"
var windup_total := 1.0
var effect_left := 0.0
var locked_x := 0.0
var locked_radius := 82.0
var blocked_left := 0.0

func _ready() -> void:
	element_resistant = true
	super._ready()

func armored() -> bool:
	return hp > 0 and state in [State.IDLE, State.CHASE] and ai_enabled

func receive_hit(amount: int, direction: float, strength: float) -> bool:
	return _apply_hit(amount, direction, strength, false)

func receive_guard_break(amount: int, direction: float, strength: float) -> bool:
	return _apply_hit(amount, direction, strength, true)

func _apply_hit(amount: int, direction: float, strength: float, bypass: bool) -> bool:
	if hp <= 0 or amount <= 0:
		return false
	var reduced := amount
	if not bypass and armored() and direction * facing < 0 and strength > 0:
		reduced = maxi(1, roundi(amount*0.6))
		blocked_left = 0.22
	hp = maxi(0,hp-reduced)
	flash = 0.16
	impact_direction = direction
	if hp <= 0:
		state = State.DEAD
		state_left = 0
		effect_left = 0
	elif hp * 2 <= max_hp:
		phase = 2
	queue_redraw()
	return true

func attack_size() -> float:
	match attack_kind:
		"wave": return 246.0 if phase == 2 else 188.0
		"crush": return 40.0 if phase == 2 else 30.0
		_: return 97.0 if phase == 2 else 82.0

func _prepare(kind: String) -> void:
	attack_kind = kind
	attack_count += 1
	state = State.WINDUP
	windup_total = (1.06 if kind == "wave" else (0.88 if kind == "crush" else 0.68)) * (0.84 if phase == 2 else 1.0)
	state_left = windup_total
	locked_x = target.global_position.x
	locked_radius = attack_size()

func _release_attack() -> void:
	effect_left = 0.35
	if not _target_valid():
		return
	var offset: Vector2 = target.global_position - global_position
	var radius := locked_radius
	var hit := false
	match attack_kind:
		"wave":
			hit = absf(offset.x) <= radius and target.global_position.y >= 246
		"crush":
			hit = absf(target.global_position.x - locked_x) <= radius and target.global_position.y >= 235
		_:
			hit = offset.x * facing >= -6 and offset.x * facing <= radius and absf(offset.y) <= 33
	if hit:
		var q := PhysicsRayQueryParameters2D.create(global_position,target.global_position,1,[get_rid()])
		if attack_kind != "cleave" or get_world_2d().direct_space_state.intersect_ray(q).is_empty():
			target.receive_damage((26 if attack_kind == "wave" else (30 if attack_kind == "crush" else 24)) + (4 if elite else 0))

func _think(dt: float) -> float:
	effect_left = maxf(0.0,effect_left-dt)
	blocked_left = maxf(0.0,blocked_left-dt)
	if not _target_valid():
		state = State.IDLE
		effect_left = 0
		return 0
	if state == State.WINDUP:
		state_left -= dt
		if state_left <= 0:
			_release_attack()
			state = State.RECOVER
			state_left = 1.20 if phase == 1 else 0.92
		return 0
	if state == State.RECOVER:
		state_left -= dt
		if state_left <= 0:
			state = State.IDLE
		return 0
	var offset: Vector2 = target.global_position - global_position
	if absf(offset.x) > 3:
		facing = signf(offset.x)
	var kind: String = ["cleave","wave","crush"][attack_count%3]
	var reach := 76.0 if kind == "cleave" else 265.0
	if is_on_floor() and absf(offset.x) <= reach:
		_prepare(kind)
		return 0
	state = State.CHASE
	return facing * (92.0 if phase == 2 else 68.0)

func _draw() -> void:
	var sheets: Array = ANIMATIONS["skeleton"]
	var fade := clampf((0.86-death_time)/0.24,0,1) if hp <= 0 else 1.0
	if fade <= 0:
		return
	var tex: Texture2D = sheets[4] if hp <= 0 else (sheets[2] if state == State.WINDUP or effect_left > 0 else (SHIELD if armored() else sheets[0]))
	var frame := Art.progress(tex,death_time/0.65) if hp<=0 else (Art.progress(tex,0.9) if effect_left>0 else (Art.progress(tex,1.0-state_left/windup_total) if state==State.WINDUP else Art.loop(tex,art_time,7)))
	var tint := Color("#ff8961") if phase==2 else Color("#f2ce8d")
	tint.a = fade
	if flash>0 and hp>0:
		tint = Color.WHITE
	Art.draw_frame(self,tex,frame,facing,Vector2(75,101),1.65,tint)
	# Distinct forged crown and animated ember halo.
	if hp>0:
		draw_colored_polygon(PackedVector2Array([Vector2(-17,-64),Vector2(-17,-79),Vector2(-7,-70),Vector2(0,-84),Vector2(8,-70),Vector2(17,-79),Vector2(17,-64)]),Color("#d69b49"))
		for i in range(7):
			var a := art_time*1.1 + i*TAU/7
			var p := Vector2(cos(a)*32,-55+sin(a)*21)
			draw_rect(Rect2(p,Vector2(3,3)),Color("#ffab64"))
	_draw_hit_sparks()
	if hp<=0 or (state!=State.WINDUP and effect_left<=0):
		return
	var ground := 300-global_position.y
	var r := locked_radius
	var progress := 1.0-clampf(state_left/windup_total,0,1) if state==State.WINDUP else effect_left/0.35
	var color := Color(1,0.37,0.13,0.3+progress*0.6)
	match attack_kind:
		"wave":
			draw_rect(Rect2(-r,ground-5,r*2,5),color)
			if effect_left>0:
				for x in range(-int(r),int(r),19):
					draw_colored_polygon(PackedVector2Array([Vector2(x,ground),Vector2(x+7,ground-28*progress),Vector2(x+16,ground)]),color)
		"crush":
			var local_x := locked_x-global_position.x
			draw_rect(Rect2(local_x-r,ground-4,r*2,4),color)
			draw_rect(Rect2(local_x-r,ground-65,r*2,65),Color(1,0.3,0.1,0.10+progress*0.26))
			if effect_left>0:
				draw_colored_polygon(PackedVector2Array([Vector2(local_x-r,ground),Vector2(local_x-9,ground-55),Vector2(local_x,ground-74),Vector2(local_x+12,ground-48),Vector2(local_x+r,ground)]),color)
		_:
			draw_line(Vector2(0,ground-4),Vector2(facing*r,ground-4),color,4)
			if effect_left>0:
				var angle := 0.0 if facing>0 else PI
				draw_arc(Vector2.ZERO,r,angle-0.8,angle+0.8,20,color,6,true)
