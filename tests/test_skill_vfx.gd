extends SceneTree

const VFX := preload("res://skill_vfx.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS: ", label)
	else:
		failures += 1
		push_error("FAIL: " + label)

func frames(n: int) -> void:
	for i in range(n):
		await physics_frame

func _run() -> void:
	for effect in ["flame", "nova", "frost", "thunder", "brand"]:
		var tex := VFX.texture_for(effect)
		check(tex != null and tex.get_width() == VFX.FRAME_WIDTH * VFX.FRAME_COUNT, effect + " decodes valid 14-frame sheet")
		check(VFX.texture_for(effect) == tex, effect + " reuses cached texture")
		var img := tex.get_image()
		var first := img.get_region(Rect2i(0,0,VFX.FRAME_WIDTH,img.get_height()))
		var middle := img.get_region(Rect2i(VFX.FRAME_WIDTH*6,0,VFX.FRAME_WIDTH,img.get_height()))
		var last := img.get_region(Rect2i(VFX.FRAME_WIDTH*13,0,VFX.FRAME_WIDTH,img.get_height()))
		check(first.get_used_rect().has_area() and middle.get_used_rect().has_area(), effect + " visible frames")
		check(first.get_data() != middle.get_data(), effect + " genuinely animated frames")
		check(not last.get_used_rect().has_area(), effect + " fades out")
	check(VFX.frame_at(VFX.DURATION) == 0 and VFX.frame_at(0.0) == 13, "frame calculation stays in bounds")
	check(VFX.texture_for("unknown") == null, "invalid effect is ignored")
	var world = load("res://main.tscn").instantiate()
	world.training_mode = true
	root.add_child(world)
	await frames(20)
	var p = world.player
	var c = p.combat
	var target = world.enemies[0]
	p.position = Vector2(190,287)
	target.position = Vector2(260,287)
	target.hp = 100
	target.velocity = Vector2.ZERO
	await frames(2)
	c.skill = "flame"
	c.tick(0.01,false,false,0,1,true)
	check(target.hp == 58 and c.skill_cooldown == 5.0, "flame damage and cooldown unchanged")
	check(c.skill_effect == "flame" and c.skill_flash == VFX.DURATION and c.skill_origin == p.global_position, "cast stores its world position")
	var origin: Vector2 = c.skill_origin
	p.position.x -= 30
	await frames(2)
	check(c.skill_origin == origin and c.skill_flash < VFX.DURATION, "animation stays at cast position while moving")
	c.skill = "nova"
	c.skill_cooldown = 0
	target.position = p.position + Vector2(45,0)
	target.hp = 100
	target.velocity = Vector2.ZERO
	await frames(2)
	c.tick(0.01,false,false,0,1,true)
	check(target.hp == 68 and c.skill_cooldown == 4.0, "nova damage and cooldown unchanged")
	check(c.skill_effect == "nova", "nova starts distinct animation")
	p.run_locked = true
	await frames(35)
	check(c.skill_flash == 0.0, "effect fades after room locks")
	p.reset_for_run(Vector2(96,270))
	check(c.skill_effect == "" and c.skill_flash == 0.0, "room transition clears effect")
	print("Skill VFX failures: ", failures)
	quit(0 if failures == 0 else 1)
