extends RefCounted
# Original weapon motion and pixel-shaped geometry. CC0 hero art by LuizMelo,
# with sword-only white pixels removed from derived body textures.
const BODY_PNG := {
	"attack.png": [
		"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",
	],
	"dash.png": [
		"iVBORw0KGgoAAAANSUhEUgAAAjAAAACMCAMAAABVuGN6AAAAYFBMVEUAAABEK2FiUH55OQqKC0GRWBagltHDy9vOIDiBcJonKDEUFh/Or0cAAAAAAAAAAAAA",
		"AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABB7LLCAAAAIHRSTlMA////////////////AAAAAAAAAAAAAAAAAAAAAAAA",
		"AGkUL34AAAJnSURBVHja7dvNTuMwFIDR2HFKkvb9n3dsJzBB0wI7X0bnSHTRDZ9ujZs/pgkAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAARnrrtGj5mdvtVltu",
		"WrT8OKbRouX7iGnfb9u2DY/REr4l9yW7Pfbasu2VFi1fpOQa0zMe7fW233YtWr5IyTm1ivx4lFa1b7sWLc8tR0vXYratrWAtWl7FLGdJqk1rVUqZtGh52bK0",
		"kGlqNWXtyjKPbzkmE6Ml0lyOljINaqkx89x/dcopn3MpEVpyitMSaC7neinD10tdvWdNi5mHt9Q9+Nh6A7REmkspx9Id2HIebNftrrSa9hEFaEmpDF4vIedS",
		"WktPGfTtWFuOmLT0mH40NabmU8tHTICWQHP5SBnSsu97j4lw11NL/Jbpfr8vc33pd8rfLrRoeaXua/dz35vnevq2tNd6SjuupR7TzWuQlkhzidHSF3G78LzU",
		"c5LWM+fcfnIes4bv03qcN4ZoiTSX3jJHaJn6H/V5+bCUfBi26eW8nkd2OY9uiTWXvC5LiJa8lo+xnFef86jnudpyWd9DRreEmstxR+C9ZmRLjynl8iml1FpG",
		"DSZfQwa3BJrLdbcb3lLWz3NJox4A/HtPNkJLpLlcdrsytqXdn+iXptLlsLwdi49qScd9thAtkeZyLpfRLe2U/vMndMZoidWyrum6Xga1LHP/f4U0BZiLlu9a",
		"rs/ADGppMTUnxFy0/IKWZZ7/PXTSouXV2p2fv69Fy9Mvxxfva9HyzKBn/LT80hYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACA/8of4p8kRml9",
		"rJsAAAAASUVORK5CYII=",
	],
	"death.png": [
		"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",
	],
	"fall.png": [
		"iVBORw0KGgoAAAANSUhEUgAAAjAAAACMCAMAAABVuGN6AAAAYFBMVEUAAAB5OQpEK2FiUH6RWBagltHOIDjDy9uKC0GBcJomKTEUFh/Or0cAAAAAAAAAAAAA",
		"AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACh30btAAAAIHRSTlMA////////////////AAAAAAAAAAAAAAAAAAAAAAAA",
		"AGkUL34AAAKHSURBVHja7dvRbpswGIBRMBAMyfs/72zsQCe1a3ozO9s5qqJIvfn0xzGEhGEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACA76zrqkXLy5ZlXXvp",
		"0dJ1y5KUx3VdtGh5oWXZlm1bSpUWLZ+ZpyKkkqpZjJb+W4b5qAkhPFO2PdGi5cuYMZym6bFvy77sWrR8bk8x49Uy7Y/Htm+7Fi2fu6eW+jS3PB4xHybTMy1a",
		"vtjt0hIuz0tMannEqUWOlv5bcsxYY44Tq9st3mKMx9Y3t2259dMSo7lcMff9jAlpwRzy0XKc56YtsZ+WmpJfpP98LqlmvN+fMaEumBjz4fLvx/zW8nyRhvYt",
		"53IZzGUYxlRzfC0Rw3OHifUfc7OWtN3WyYTmLTGc24u51NPwIdXEvMmVycSaOTdsuV17XRct53pp2FIOQ+3nkmJSTaxzia1fpNRS3kUfUhq2xOdUQg8toYe5",
		"5JhrMldBiwNkbZnLiumipae5xLJ2G7cUdY+Zr4KxWU1qiR21dDKXWFrSemnfkq8N5WNkGsx5VTHFNNnwSkteMb209DKX2E/LOIap7Hjjh3Pz409LPy2xk5Yh",
		"z2U6JnN9FmhFyx9aYh8t5UutKaSaseFZlJa3aUkx67oeCzeMoxYt38bk36EvuSY03++09N9Sfl48Dzmkzc8stLxXyzDXmFyjRcsrH9ryB/oQ2qdoeYOWfAHo",
		"iOnh5j4t/bccMeNx027zO+q0vEHLUTMcMcuiRcurMR3cDqrlLVpqTNn0tGh5IaY8tr/qrOUdWs6mjmK09N/S1fLV0n+LwWj5eY0WLT8+s9KiBQAAAAAAAAAA",
		"AAAAAAAAAAAAAAAAAAAAAAAAAAAAAPjn/AJYeiIwp0zMVAAAAABJRU5ErkJggg==",
	],
	"idle.png": [
		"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",
	],
	"jump.png": [
		"iVBORw0KGgoAAAANSUhEUgAAAjAAAACMCAMAAABVuGN6AAAAYFBMVEUAAABEK2F5OQqKC0GRWBZiUH6gltHOIDjDy9uBcJolKTEUFh/Or0cAAAAAAAAAAAAA",
		"AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABkdetbAAAAIHRSTlMA////////////////AAAAAAAAAAAAAAAAAAAAAAAA",
		"AGkUL34AAAKSSURBVHja7dvbjtowFEBRX0ICgf//3tpxCNCRKCNVY7da66lvbDmnJHaYEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD+jvNGi5bPzPNcWmYt",
		"Wj6OqbRo+azlcrmMEqNl/JZQWi5roUXLxzHzOq9atHxoLeN7WbMWLZ+55TLAt5y1aPlAvJWYeR4iRsvwLfXZO8alyPl00qLlrdO2u7/EJdec5dQzR8vwLeWz",
		"57rDv8S4xeR46pbzaMlaxmypH3yKbV62mpxzLDlT55bcWuIALUtridG6hKm13OUmxjRNnVuWlhIGaFlaSwzWJUzTXlIewR8DE0LqUPPacqT0b9mvUQzWpcS0",
		"kvrPe8u01wzRErQM1LKWmJTuXeXzX2ImLVpeXddHS0ypBhx1Px2jZfyWUjOl0F5llS+91MS2Gzidz5MWLb/fH1Na73fKKe1bpG2Pf/7xGC3jtzzF1LltR0K1",
		"JdZfAqaeLXmglkXLI+a63g+H4tIOHOLeMvds2TezY7Qcp5n9W5bj1K5LSxna6/W8x7TXWtuBZuzy09GnlmNghmjZL9IILct+5NyrpT5UhfPWsg/M9nCVjp1/",
		"p5b7wIzRMs66bNcodG0pMbWmDe+y/9Ki3iy7tsRHzSAtg6zLcYm6tdSYUrO1LPk+MD1eUzy3xPYaP4/TMsq65GNgOrU057C/ZFv6x2wtoVyi9uU7SMso65J7",
		"/6duR0Klpt4lHy2pe0toF0nLl2uUu7eE8rT9/Ae7SYuW9xu315quMVrGb6lvs9JTTUpJi5Y/xTxPc9Ki5c233ZdxTVq0fCdGi5a3MV0PgbT8Yy3bM7cWLd+a",
		"Xy1aAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgP/dL7M0IfIWhMe1AAAAAElFTkSuQmCC",
	],
	"run.png": [
		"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",
		"AAAAAElFTkSuQmCC",
	],
	"take-hit.png": [
		"iVBORw0KGgoAAAANSUhEUgAAAjAAAACMCAMAAABVuGN6AAAAYFBMVEUAAAD///95OQpEK2GRWBagltFiUH7Dy9uBcJrOIDiKC0EoKDHOr0cUFh8AAAAAAAAA",
		"AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAaEXo8AAAAIHRSTlMA/////////////////wAAAAAAAAAAAAAAAAAAAAAA",
		"AMhUwNYAAARUSURBVHja7dvdjuMqEIVRjDHxT/z+r3uownbs9Byp73aN5lvSaNJXKcF2QSBJCQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
		"/HNejnHA70zT1PIyMRD4dWAMA4Hf5WWeZ31ghmGItETH2jDECkzLy7w16rwMUTLjK3SYWYpVzRmYaZsIzH2JjrOni1dN2rbWYuYtQF5CBGbqK3SQKQpWjZnf",
		"lpg5Ql4iBGaeQ+zpQlbTAuMbmLdFRllUpAYTYksXtJqe3/d7bWF5a5tMoC1M2vRbuqjVjKYFxmKz1iqLSpQ1yXt/fW+2pQuyChzVxMhLrXUc67Is67KuLTBV",
		"1lqGEInpW7q6vb3zzlU+QVZPryZOXsZxXbpRkpghUGL6lm7sS/Q61hogL9Pcq5mi5KWegVlHSWKGIU5kvK/YmPgSbeNRAnwmGb0aeb8rPS/pSkx7GaTHCCNj",
		"HbcNQrU12l6WoozMFWCrRt3vSvG82BhZYNbVX2qeqVtS5OvSkZg2JPYyaxNzBbg9z+p+V0r2vKQyWlw8MFZfkSYmwJnMMUctMO11bolp/wIkRt7vbCDs/zYi",
		"Fpe1l2KPVBInJgVIjE3O4sPjxIkZj8QI+92Wrry04bC8HKXkXMSL0vFn0gbmMzktLymLA+MB3pT9bt9KPlqKPUDl7DeREqObozL2vvJJTJJWcwVY2O/2lpDN",
		"89uLODY0ssQ8PiOJz3t9lT4jIz9jze0zyVVN2mT9zgPjncW3MLeYKBIzBAqMrdL2sdonSR6YtmFY+gR5ZDZZvyt525J3lrWf2l2FSJpeoAsCG4DPJOk7TF7W",
		"KzHKcvK+Hae9XtA4notSToqmFywx2S7YlrzrA5O8ljZBPTHCQvb9dQuMvxJWEykwvlL78XfOu/rbtK2YfhJvi8CeleXsyRLzCYz08DnSrbWv1LZOt2myQVK3",
		"uzMw7dN1Vpaz1/buNjLW8qIFRpmYPjd9jnyQkriYZa1HYKTl7NUTs/RdrwVG+GuGr8sk9X2Sna6mHhhxYjwwtS69qr1Nka6c0QdjWdLiV7P1FSAwYRJj/dbn",
		"SDpFt2JSL+Y1ycqx30eN/u6LV6P9gfWP20f5txzSZ1ReEQKTejFTUZXjv6lL57v3YtS7mFt0pIk5f2x4joo2MWfrH6dp8mPVlygwLTLpenf176UeN0nH4qSq",
		"5fPw2BTlJE3M/Uk+r7h0iUmfd9fe438HRpqY1/XwXNd9usS87k/yeXEjKac8Tw5FF9U/A5Nu25kke5Ty85nWeXR+aTWfLzUcxcgD8x0eVWDuh/DyxDxuBKTV",
		"lJK/KhOOzPNzkTYxz1kRJyY/v2gXKTBJHZg//ClJzNekSAPzlRdlMd8rkrSYH+cuwsT8GAbhuHznRVhLKT9vy3XVDP+fGPGKpB2XSLUAAAAAAAAAAAAAAAAA",
		"AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA+Ev9B8sqH+fWGyMkAAAAAElFTkSuQmCC",
	],
}
static var stripped: Dictionary = {}

static func supports(weapon: String) -> bool:
	return weapon in ["spear", "scythe", "dagger", "hammer"]

static func body(source: Texture2D) -> Texture2D:
	var key := source.resource_path.get_file()
	if not BODY_PNG.has(key):
		return source
	if stripped.has(key):
		return stripped[key]
	var image := Image.new()
	var status := image.load_png_from_buffer(Marshalls.base64_to_raw("".join(BODY_PNG[key])))
	if status != OK:
		return source
	var result := ImageTexture.create_from_image(image)
	stripped[key] = result
	return result

static func warmup(sources: Array) -> void:
	for texture in sources:
		body(texture)

static func draw_weapon(node: Node2D, combat, facing: float, tint: Color) -> void:
	node.draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing,1))
	var phase := 0.0
	var impact := 0.0
	if combat.stage > 0:
		phase = clampf(combat.elapsed / combat.attack_duration(combat.stage-1),0,1)
		impact = combat.attack_windup_fraction(combat.stage-1)
	if combat.weapon == "spear":
		_draw_spear(node, combat, phase, impact, tint)
	elif combat.weapon == "scythe":
		_draw_scythe(node, combat, phase, impact, tint)
	elif combat.weapon == "dagger":
		_draw_dagger(node, combat, phase, impact, tint)
	else:
		_draw_hammer(node, combat, phase, impact, tint)
	node.draw_set_transform(Vector2.ZERO)

static func _draw_spear(node: Node2D, c, p: float, hit: float, tint: Color) -> void:
	var grip := Vector2(1,-4)
	var angle := -0.42
	var extension := 0.0
	if c.stage > 0:
		angle = -0.18 if c.stage == 2 else 0.0
		extension = lerpf(-12, 20, p/hit) if p <= hit else lerpf(20,0,(p-hit)/(1-hit))
		grip = Vector2(5 + extension * 0.55,-6)
	var dir := Vector2.from_angle(angle)
	var base := (grip - dir * 23).round()
	var end := (grip + dir * (34 + extension*0.35)).round()
	node.draw_line(base,end,Color("#261d31")*tint,5)
	node.draw_line(base,end,Color("#b7976c")*tint,2)
	var side := dir.orthogonal()
	node.draw_colored_polygon(PackedVector2Array([end-side*6,end+dir*17,end+side*6,end-dir*5]), Color("#284a59")*tint)
	node.draw_colored_polygon(PackedVector2Array([end-side*4,end+dir*15,end+side*3,end]), Color("#c1f7ea")*tint)
	node.draw_line(end,end+dir*13,Color("#fff9da")*tint,1)
	if c.stage > 0 and c.struck:
		var fade := clampf(1.0-(p-hit)/(1-hit),0,1)
		var reach: float = c.attack_reach(c.stage-1)
		var w := 9.0 if c.stage==3 else 5.0
		var tip := Vector2(reach,angle*15-6)
		node.draw_colored_polygon(PackedVector2Array([Vector2(12,-6-w),tip+Vector2(0,-1),Vector2(12,-6+w),Vector2(26,-6)]),Color(0.20,0.86,0.85,fade*0.65))
		node.draw_line(Vector2(16,-6),tip,Color(0.87,1,0.95,fade),2)
		for i in range(5 if c.stage==3 else 3):
			var x := reach*(0.4+i*0.10)
			var y := float((i%2)*2-1)*(4+i)
			node.draw_line(Vector2(x-8,y-6),Vector2(x+3,y-6),Color(0.59,0.95,0.9,fade*0.9),1)

static func _draw_scythe(node: Node2D, c, p: float, hit: float, tint: Color) -> void:
	var angle := -1.10
	var grip := Vector2(4,-4)
	if c.stage > 0:
		var sweep := TAU if c.stage == 3 else 2.65
		angle = lerpf(-1.6, 0.0, p/hit) if p <= hit else lerpf(0.0,sweep-1.6,(p-hit)/(1-hit))
		if c.stage == 2:
			angle = -angle
		if c.stage == 3 and p <= hit:
			angle = lerpf(-PI,PI,p/hit)
	var dir := Vector2.from_angle(angle)
	var base := (grip-dir*24).round()
	var end := (grip+dir*27).round()
	var side := dir.orthogonal()
	node.draw_line(base,end,Color("#211429")*tint,5)
	node.draw_line(base,end,Color("#a58b77")*tint,2)
	var blade := PackedVector2Array([end-dir*3,end+dir*9,end+dir*14+side*12,end+dir*6+side*27,end-dir*5+side*34,end+side*18,end+side*6])
	node.draw_colored_polygon(blade,Color("#51315f")*tint)
	node.draw_polyline(PackedVector2Array([end+dir*9,end+dir*14+side*12,end+dir*6+side*27,end-dir*5+side*34]),Color("#e0c7ff")*tint,3)
	node.draw_line(end,end+dir*10+side*8,Color("#fff0fb")*tint,1)
	if c.stage > 0 and c.struck:
		var fade := clampf(1.0-(p-hit)/(1-hit),0,1)
		var radius: float = c.attack_reach(c.stage-1)
		if c.stage==3:
			var outer := PackedVector2Array()
			var inner := PackedVector2Array()
			for i in range(33):
				var v := Vector2.from_angle(float(i)*TAU/32)
				outer.append(Vector2(v.x*radius,v.y*24))
				inner.append(Vector2(v.x*(radius-3),v.y*21))
			node.draw_polyline(outer,Color(0.67,0.28,0.95,fade*0.65),8)
			node.draw_polyline(inner,Color(0.98,0.88,1,fade),2)
			for i in range(12):
				var d := Vector2.from_angle(i*TAU/12+p)
				node.draw_line(Vector2(d.x*(radius-12),d.y*19),Vector2(d.x*(radius+5),d.y*27),Color(0.91,0.69,1,fade),2)
		else:
			node.draw_arc(Vector2.ZERO,radius,angle-0.75,angle+0.78,24,Color(0.73,0.30,0.9,fade*0.78),7)
			node.draw_arc(Vector2.ZERO,radius-2,angle-0.65,angle+0.64,24,Color(0.98,0.85,1,fade),2)


# Original weapon silhouettes aligned to the existing swordless CC0 hero poses.
static func _draw_dagger(node: Node2D, c, p: float, hit: float, tint: Color) -> void:
	var grip := Vector2(6,-5)
	var angle := -0.85
	if c.stage > 0:
		var extension := lerpf(-5,12,p/hit) if p<=hit else lerpf(12,0,(p-hit)/(1-hit))
		grip.x += extension
		angle = -0.18 if c.stage != 2 else 0.24
	var dir := Vector2.from_angle(angle)
	var side := dir.orthogonal()
	var hilt := grip+dir*5
	var tip := grip+dir*21
	node.draw_line(grip-dir*6,hilt,Color("#38273c")*tint,5)
	node.draw_line(grip-dir*5,hilt,Color("#946654")*tint,2)
	node.draw_line(hilt-side*5,hilt+side*5,Color("#e7bf76")*tint,3)
	node.draw_colored_polygon(PackedVector2Array([hilt-side*4,tip, hilt+side*4,hilt-dir*2]),Color("#66818f")*tint)
	node.draw_colored_polygon(PackedVector2Array([hilt-side*2,tip,hilt+side*1]),Color("#e5f8f4")*tint)
	if c.stage>0 and c.struck:
		var fade := clampf(1.0-(p-hit)/(1-hit),0,1)
		var reach: float = c.attack_reach(c.stage-1)
		for i in range(3 if c.stage==3 else 2):
			var y := -8.0+i*7
			node.draw_line(Vector2(9,y),Vector2(reach,y-3),Color(0.25,0.94,0.81,fade*0.78),4)
			node.draw_line(Vector2(14,y),Vector2(reach,y-3),Color(0.95,1,0.91,fade),1)

static func _draw_hammer(node: Node2D, c, p: float, hit: float, tint: Color) -> void:
	var grip := Vector2(4,-4)
	var angle := -1.18
	if c.stage>0:
		angle = lerpf(-2.55,0.36,p/hit) if p<=hit else lerpf(0.36,0.89,(p-hit)/(1-hit))
		if c.stage==2:
			angle = lerpf(-1.8,0.08,p/hit) if p<=hit else lerpf(0.08,0.7,(p-hit)/(1-hit))
	var dir := Vector2.from_angle(angle)
	var side := dir.orthogonal()
	var end := grip+dir*30
	node.draw_line(grip-dir*17,end,Color("#2a1e27")*tint,7)
	node.draw_line(grip-dir*16,end,Color("#95724c")*tint,3)
	var corners := PackedVector2Array([end-dir*8-side*14,end+dir*10-side*14,end+dir*13-side*10,end+dir*13+side*10,end+dir*10+side*14,end-dir*8+side*14])
	node.draw_colored_polygon(corners,Color("#302a3a")*tint)
	node.draw_colored_polygon(PackedVector2Array([end-dir*5-side*11,end+dir*10-side*11,end+dir*10+side*11,end-dir*5+side*11]),Color("#8c7769")*tint)
	node.draw_line(end+dir*8-side*11,end+dir*8+side*11,Color("#ffbd72")*tint,3)
	node.draw_line(end-dir*4-side*7,end+dir*9-side*7,Color("#d6c6a1")*tint,2)
	if c.stage>0 and c.struck:
		var fade := clampf(1.0-(p-hit)/(1-hit),0,1)
		var reach: float = c.attack_reach(c.stage-1)
		if c.stage==3:
			node.draw_line(Vector2(-reach,12),Vector2(reach,12),Color(1,0.45,0.12,fade),4)
			for i in range(-4,5):
				var x := reach*i/4.0
				node.draw_colored_polygon(PackedVector2Array([Vector2(x-5,12),Vector2(x,12-22*fade),Vector2(x+5,12)]),Color(1,0.65,0.24,fade*0.85))
		else:
			node.draw_arc(Vector2.ZERO,reach,-0.95,0.85,18,Color(1,0.47,0.16,fade*0.8),8)
			node.draw_arc(Vector2.ZERO,reach,-0.8,0.72,18,Color(1,0.9,0.6,fade),2)
