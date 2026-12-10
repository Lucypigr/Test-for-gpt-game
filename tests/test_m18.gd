extends SceneTree

const Temple := preload("res://temple_art.gd")
const Forge := preload("res://forge_art.gd")
const Melee := preload("res://melee_vfx.gd")
const Skill := preload("res://skill_vfx.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if ok:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func _run() -> void:
	for pack in [Temple, Forge]:
		var hall: Texture2D = pack.HALL
		var tiles: Texture2D = pack.TILES
		check(hall.get_size() == Vector2(1280,1320), "chapter hall contains three detailed layers")
		check(tiles.get_size() == Vector2(512,128), "chapter terrain contains eight high-resolution tile variants")
		var img := hall.get_image()
		check(img.get_region(Rect2i(0,720,640,600)).get_used_rect().has_area(), "midground texture is visible")
		check(img.get_region(Rect2i(640,720,640,600)).get_used_rect().has_area(), "foreground texture is visible")
		check(img.get_pixel(1279,1319).a < 0.01, "foreground retains transparency")
		check(tiles.get_image().get_used_rect().size == Vector2i(512,128), "terrain has no transparent collision gaps")
	check(Temple.HALL.get_image().get_data() != Forge.HALL.get_image().get_data(), "chapters have distinct artwork")
	check(Temple.TILES.get_image().get_data() != Forge.TILES.get_image().get_data(), "chapters have distinct tile sets")
	var melee := Melee.ATLAS.get_image()
	check(melee.get_size() == Vector2i(1344,384), "melee atlas has three high resolution cells")
	for kind in ["sword", "spear", "hammer"]:
		var region := Melee.region_for(kind, kind == "hammer")
		check(melee.get_region(Rect2i(region)).get_used_rect().has_area(), kind + " uses visible attack sprite")
	check(Melee.region_for("sword",false) != Melee.region_for("spear",false), "slash and thrust do not share a frame")
	check(Melee.region_for("hammer",true) != Melee.region_for("hammer",false), "radial attacks use a distinct sprite")
	var world = load("res://main.tscn").instantiate()
	world.training_mode = true
	root.add_child(world)
	for chapter in [2,3]:
		world.chapter = chapter
		world._build_terrain()
		await process_frame
		check(world.terrain_bodies.size() == world.room_rects.size(), "chapter %s collision shapes unchanged" % chapter)
		for i in range(world.room_rects.size()):
			var shape: RectangleShape2D = world.terrain_bodies[i].get_child(0).shape
			check(shape.size == world.room_rects[i].size, "terrain dimensions match visual geometry")
	world.queue_free()
	await process_frame
	quit(failures)
