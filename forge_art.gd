extends RefCounted
# Original furnace architecture, drawn once per room; existing CC0 tiles provide texture.
const TILE := preload("res://assets/cemetery/tileset.png")

static func sky(layer: Node2D) -> void:
	layer.draw_rect(Rect2(-2,0,644,360),Color("#170e14"))
	for i in range(12):
		layer.draw_rect(Rect2(0,i*30,640,30),Color("#100e19").lerp(Color("#59251d"),float(i)/11.0))
	for i in range(35):
		var x := float((i*173+47)%640)
		var y := float((i*67+19)%278)
		layer.draw_rect(Rect2(x,y,2,2),Color("#985133") if i%3==0 else Color("#4c292a"))

static func depth(layer: Node2D) -> void:
	for i in range(-1,18):
		var x := i*142.0
		layer.draw_colored_polygon(PackedVector2Array([Vector2(x,300),Vector2(x,46),Vector2(x+16,19),Vector2(x+39,30),Vector2(x+66,85),Vector2(x+101,38),Vector2(x+142,5),Vector2(x+142,300)]),Color("#291c25"))
		layer.draw_rect(Rect2(x+12,122,118,178),Color("#1c1721"))
		layer.draw_colored_polygon(PackedVector2Array([Vector2(x+22,265),Vector2(x+22,143),Vector2(x+44,105),Vector2(x+98,105),Vector2(x+120,143),Vector2(x+120,265)]),Color("#713324"))
		layer.draw_colored_polygon(PackedVector2Array([Vector2(x+29,265),Vector2(x+29,148),Vector2(x+50,115),Vector2(x+92,115),Vector2(x+113,148),Vector2(x+113,265)]),Color("#28171d"))
		for j in range(6):
			var y := 172+j*15
			layer.draw_rect(Rect2(x+32,y,79,3),Color("#43242a"))
		layer.draw_rect(Rect2(x+38,242,63,5),Color("#c35c30"))
		layer.draw_rect(Rect2(x+51,249,37,3),Color("#f89d49"))
		for j in range(3):
			layer.draw_rect(Rect2(x+46+j*15,222-j*9,3,4),Color("#d77237"))

static func columns(layer: Node2D) -> void:
	for i in range(-1,12):
		var x := i*210.0+72
		layer.draw_rect(Rect2(x-17,0,34,300),Color("#231b23"))
		layer.draw_rect(Rect2(x-13,0,5,300),Color("#573632"))
		layer.draw_rect(Rect2(x+11,0,6,300),Color("#15121a"))
		for y in range(30,280,29):
			layer.draw_rect(Rect2(x-17,y,34,3),Color("#110e16"))
		layer.draw_rect(Rect2(x-25,280,50,20),Color("#704638"))
		layer.draw_rect(Rect2(x-25,0,50,18),Color("#53352f"))
		# Hanging chains and suspended braziers provide depth silhouettes.
		for y in range(0,134,12):
			layer.draw_rect(Rect2(x+64,y,5,8),Color("#6b4339"),false,1)
		var p := Vector2(x+66,143)
		for radius in [32,22,12]:
			layer.draw_circle(p,radius,Color(1.0,0.32,0.11,0.035))
		layer.draw_colored_polygon(PackedVector2Array([p+Vector2(-15,2),p+Vector2(15,2),p+Vector2(10,12),p+Vector2(-10,12)]),Color("#785049"))
		layer.draw_colored_polygon(PackedVector2Array([p+Vector2(-10,1),p+Vector2(-7,-10),p+Vector2(-2,-4),p+Vector2(3,-24),p+Vector2(10,-7),p+Vector2(10,1)]),Color("#ed7136"))
		layer.draw_rect(Rect2(p+Vector2(-2,-7),Vector2(4,8)),Color("#ffe09a"))

static func floor_art(layer: Node2D, rects: Array[Rect2], width: int) -> void:
	for rect in rects:
		layer.draw_rect(rect,Color("#281b25"))
		for row in range(int(ceil(rect.size.y/16.0))):
			for col in range(int(ceil(rect.size.x/16.0))):
				var x := rect.position.x+col*16
				var y := rect.position.y+row*16
				var w := minf(16,rect.end.x-x)
				var h := minf(16,rect.end.y-y)
				layer.draw_texture_rect_region(TILE,Rect2(x,y,w,h),Rect2(80,80,w*2,h*2),Color("#a07762"))
				if row>0 and (col*7+row)%9 == 0:
					layer.draw_rect(Rect2(x+2,y+3,mini(8,int(w)-2),2),Color("#9e3c24"))
		layer.draw_rect(Rect2(rect.position,Vector2(rect.size.x,3)),Color("#ba7650"))
		layer.draw_rect(Rect2(rect.position+Vector2(0,3),Vector2(rect.size.x,2)),Color("#69392e"))
	for x in range(128,width-40,196):
		layer.draw_rect(Rect2(x-12,290,24,10),Color("#59362f"))
		layer.draw_colored_polygon(PackedVector2Array([Vector2(x-9,290),Vector2(x-4,274),Vector2(x+4,274),Vector2(x+9,290)]),Color("#ad5230"))
		layer.draw_rect(Rect2(x-2,278,4,9),Color("#f9b35d"))

