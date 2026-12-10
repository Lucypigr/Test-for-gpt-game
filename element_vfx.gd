extends RefCounted
## Original layered pixel-inspired elemental effects. Anchored at cast origin.
const DURATION := 0.56

static func supports(skill: String) -> bool:
	return skill in ["frost","thunder","brand"]

static func draw_effect(node: Node2D, skill: String, left: float, origin: Vector2, direction: float) -> void:
	if left <= 0 or not supports(skill):
		return
	var t := clampf(1.0-left/DURATION,0,1)
	var fade := clampf((1.0-t)*1.6,0,1)
	node.draw_set_transform(origin,0,Vector2(direction if skill!="frost" else 1.0,1))
	match skill:
		"frost":
			_frost(node,t,fade)
		"thunder":
			_thunder(node,t,fade)
		"brand":
			_brand(node,t,fade)
	node.draw_set_transform(Vector2.ZERO)

static func _frost(node: Node2D, t: float, fade: float) -> void:
	var radius := minf(96.0,16.0+t*180.0)
	var ring := PackedVector2Array()
	for i in range(33):
		var a := i*TAU/32
		ring.append(Vector2(cos(a)*radius,sin(a)*minf(26,radius*0.28)))
	node.draw_polyline(ring,Color(0.12,0.65,0.95,fade*0.55),9)
	node.draw_polyline(ring,Color(0.77,0.98,1,fade),2)
	for i in range(11):
		var x := (float(i)-5.0)*17.5
		var growth := clampf((t*2.8)-absf(x)/210.0,0,1)
		var h := (18.0+float((i*7)%23))*growth
		if h < 2.0:
			continue
		var base := Vector2(x,11)
		var tip := base+Vector2(float((i%3)-1)*11,-h)
		node.draw_colored_polygon(PackedVector2Array([base+Vector2(-8,1),tip,base+Vector2(7,1),base+Vector2(2,6)]),Color(0.10,0.37,0.66,fade))
		node.draw_colored_polygon(PackedVector2Array([base+Vector2(-5,0),tip,base+Vector2(1,2)]),Color(0.36,0.92,1,fade))
		node.draw_line(tip,base+Vector2(-1,3),Color(0.89,1,1,fade),2)
	for i in range(18):
		var a := i*TAU/18
		var pos := Vector2(cos(a)*radius,sin(a)*18-5-t*20)
		node.draw_rect(Rect2(pos.round(),Vector2(2+(i%2),2)),Color(0.78,0.96,1,fade))

static func _thunder(node: Node2D,t: float,fade: float) -> void:
	var reach := 155.0
	var path := PackedVector2Array([Vector2(0,-8)])
	for i in range(1,9):
		var x := reach*i/8
		var jitter := (float((i*17+int(t*30)*11)%21)-10.0)*0.95
		path.append(Vector2(x,-8+jitter))
	node.draw_polyline(path,Color(0.75,0.30,0.05,fade*0.40),13)
	node.draw_polyline(path,Color(1.0,0.75,0.15,fade*0.88),6)
	node.draw_polyline(path,Color(1.0,1.0,0.85,fade),2)
	for i in range(1,8):
		var p := path[i]
		var end := p+Vector2(12+float(i%3)*5,(-1 if i%2==0 else 1)*(13+i%4*4))
		node.draw_polyline(PackedVector2Array([p,p.lerp(end,0.45)+Vector2(-5,3),end]),Color(1.0,0.80,0.30,fade*0.85),2)
		node.draw_rect(Rect2(end+Vector2(-1,-1),Vector2(3,3)),Color(1.0,0.98,0.65,fade))
	for i in range(4):
		var x := 24.0+i*38
		var w := 10.0+18.0*t
		node.draw_arc(Vector2(x,-8),w,-PI*0.7,PI*0.7,12,Color(1,0.85,0.48,fade*0.55),2)

static func _brand(node: Node2D,t: float,fade: float) -> void:
	# A travelling crest of flames, with the actual hit length limited to 112.
	for i in range(7):
		var x := 15.0+i*15.0
		var phase := clampf(t*3.0-i*0.095,0,1)
		var h := (26.0+float((i*13)%19))*sin(phase*PI*0.8)
		if h < 2.0:
			continue
		var base := Vector2(x,12)
		var tip := base+Vector2(8,-h)
		node.draw_colored_polygon(PackedVector2Array([base+Vector2(-11,1),base+Vector2(-7,-h*0.45),tip,base+Vector2(14,-h*0.45),base+Vector2(12,0)]),Color(0.62,0.08,0.09,fade))
		node.draw_colored_polygon(PackedVector2Array([base+Vector2(-7,0),base+Vector2(-2,-h*0.5),tip,base+Vector2(9,-h*0.3),base+Vector2(7,1)]),Color(1,0.35,0.05,fade))
		node.draw_colored_polygon(PackedVector2Array([base+Vector2(-3,1),base+Vector2(3,-h*0.68),base+Vector2(6,0)]),Color(1,0.91,0.38,fade))
		node.draw_line(base+Vector2(-7,3),base+Vector2(8,3),Color(1,0.66,0.23,fade),3)
	for i in range(18):
		var x := 10.0+fposmod(i*19.0+t*38.0,102.0)
		var y := 8.0-fposmod(i*7.0+t*52.0,46.0)
		node.draw_rect(Rect2(Vector2(x,y).round(),Vector2(2,3)),Color(1,0.66,0.18,fade))
