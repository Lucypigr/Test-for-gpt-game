extends RefCounted
## One independent timer per element. Reapplication refreshes, never stacks ticks.
var chill_left := 0.0
var shock_left := 0.0
var burn_ticks := 0
var burn_timer := 0.0
var burn_damage := 0

func apply(kind: String, rank: int, relic_count: int) -> void:
	var extra := maxi(0,relic_count)
	match kind:
		"chill":
			chill_left = 2.4 + extra
		"shock":
			shock_left = 3.0 + extra
		"burn":
			burn_ticks = 3 + extra
			burn_timer = 1.0
			burn_damage = roundi(6.0 * (1.0 + 0.25 * (clampi(rank,1,3)-1)))

func tick(dt: float) -> int:
	chill_left = maxf(0.0,chill_left-dt)
	shock_left = maxf(0.0,shock_left-dt)
	if burn_ticks <= 0:
		return 0
	burn_timer -= dt
	var amount := 0
	while burn_ticks > 0 and burn_timer <= 0.00001:
		burn_ticks -= 1
		burn_timer += 1.0
		amount += burn_damage
	return amount

func movement_scale(resistant: bool) -> float:
	return (0.8 if resistant else 0.55) if chill_left > 0.0 else 1.0

func melee_multiplier() -> float:
	return 1.25 if shock_left > 0.0 else 1.0

func clear() -> void:
	chill_left = 0.0
	shock_left = 0.0
	burn_ticks = 0
	burn_timer = 0.0
	burn_damage = 0

func draw_status(node: Node2D, time: float) -> void:
	if chill_left > 0:
		for i in range(4):
			var x := -15.0 + i*10.0
			var y := 10.0 - float(i%2)*5.0
			node.draw_colored_polygon(PackedVector2Array([Vector2(x-3,y),Vector2(x,y-10),Vector2(x+4,y-1),Vector2(x,y+3)]),Color("#83dce8"))
			node.draw_line(Vector2(x,y-7),Vector2(x,y),Color("#e7ffff"),1)
	if shock_left > 0:
		var center := Vector2(0,-21)
		for i in range(3):
			var a := time*3.5+i*TAU/3
			var p := center+Vector2(cos(a)*17,sin(a)*7)
			node.draw_polyline(PackedVector2Array([p+Vector2(-3,-5),p+Vector2(2,-1),p+Vector2(-1,2),p+Vector2(4,5)]),Color("#ffe8a1"),2)
	if burn_ticks > 0:
		for i in range(5):
			var rise := fposmod(time*28+i*5,25.0)
			var x := float(i-2)*6+sin(time*6+i)*2
			var p := Vector2(x,9-rise)
			node.draw_rect(Rect2(p,Vector2(3,4)),Color(1.0,0.24+rise*0.02,0.08,1.0-rise/30.0))
