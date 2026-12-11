extends Control
const Checkpoint := preload("res://run_checkpoint.gd")
const Main := preload("res://main.tscn")
const SKY_TEX := preload("res://assets/cemetery/background.png")
const Graves := preload("res://assets/cemetery/graveyard.png")
const ChineseFont := preload("res://ui_font_zh.gd")
const MetaFont := preload("res://meta_font.gd")
const ChapterFont := preload("res://chapter_font.gd")
var checkpoint: Checkpoint
var font: Font
var confirm_new := false
var launching := false
var status := ""

func _ready() -> void:
	checkpoint = Checkpoint.new()
	font = ChineseFont.create_font()
	font.fallbacks = [MetaFont.create_font(), ChapterFont.create_font(), ThemeDB.fallback_font]
	resized.connect(queue_redraw)
	if checkpoint.write_blocked:
		status = "存檔失敗 / Save error"

func new_rect() -> Rect2:
	return Rect2(size.x * 0.5 - 112, 160, 224, 40)

func continue_rect() -> Rect2:
	return Rect2(size.x * 0.5 - 112, 212, 224, 40)

func _draw() -> void:
	if font == null:
		return
	draw_texture_rect(SKY_TEX,Rect2(Vector2.ZERO,size),false,Color("#79717d"))
	draw_texture_rect(Graves,Rect2(0,size.y-122,size.x,122),false,Color("#6e6073"))
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.06,0.03,0.10,0.64))
	draw_string(font,Vector2(0,67),"灰燼之誓",HORIZONTAL_ALIGNMENT_CENTER,size.x,32,Color("#ffda9d"))
	draw_string(ThemeDB.fallback_font,Vector2(0,98),"A S H B O U N D",HORIZONTAL_ALIGNMENT_CENTER,size.x,20,Color("#efe1ca"))
	draw_line(Vector2(size.x/2-100,113),Vector2(size.x/2+100,113),Color("#b58a68"),1)
	draw_string(ThemeDB.fallback_font,Vector2(0,137),"EXPEDITION  /  ROGUELITE",HORIZONTAL_ALIGNMENT_CENTER,size.x,10,Color("#c9b3b9"))
	_button(new_rect(),"再次選擇開始 / N" if confirm_new else "開始新遊戲 / N",not checkpoint.write_blocked)
	_button(continue_rect(),"返回 / ESC" if confirm_new else "返回冒險 / C",confirm_new or not checkpoint.data.is_empty())
	var detail := "無存檔"
	if not checkpoint.data.is_empty():
		var d := checkpoint.data
		detail = "第 %d 章  |  房間 %d / 4  |  生命 %d / %d" % [d.chapter,d.room_depth,d.hp,d.max_hp]
	draw_string(font,Vector2(0,275),"重開冒險，保留永久強化" if confirm_new else detail,HORIZONTAL_ALIGNMENT_CENTER,size.x,12,Color("#e8c3a6"))
	draw_string(font,Vector2(0,299),"戰鬥房間：重新開始本房間",HORIZONTAL_ALIGNMENT_CENTER,size.x,11,Color("#c9b3b9"))
	draw_string(font,Vector2(0,326),status if status != "" else "M20  /  自動保存",HORIZONTAL_ALIGNMENT_CENTER,size.x,10,Color("#dca78f"))

func _button(r: Rect2, label: String, enabled: bool) -> void:
	draw_rect(r,Color("#34283d") if enabled else Color("#24212a"))
	draw_rect(r,Color("#d5ab7e") if enabled else Color("#625969"),false,1.5)
	draw_string(font,r.position+Vector2(0,25),label,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,15,Color("#fff0dc") if enabled else Color("#88818c"))

func _input(event: InputEvent) -> void:
	if launching:
		return
	var point := Vector2(-100,-100)
	var key := 0
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.physical_keycode
	elif event is InputEventScreenTouch and event.pressed and not event.canceled:
		point = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		point = event.position
	else:
		return
	if key == KEY_N or new_rect().has_point(point):
		if checkpoint.write_blocked:
			return
		if not checkpoint.data.is_empty() and not confirm_new:
			confirm_new = true
			queue_redraw()
		else:
			launch(false)
	elif key == KEY_C or key == KEY_ESCAPE or continue_rect().has_point(point):
		if confirm_new:
			confirm_new = false
			queue_redraw()
		elif key != KEY_ESCAPE and not checkpoint.data.is_empty():
			launch(true)
	get_viewport().set_input_as_handled()

func launch(resume: bool) -> void:
	if launching or (resume and checkpoint.data.is_empty()) or (not resume and checkpoint.write_blocked):
		return
	launching = true
	call_deferred("_launch",resume)

func _launch(resume: bool) -> void:
	var world = Main.instantiate()
	world.checkpoint_enabled = true
	world.expedition_enabled = not resume or checkpoint.data.get("expedition",false)
	world.expedition_version = checkpoint.data.get("expedition_version",1) if resume else 2
	world.checkpoint = checkpoint
	if resume:
		world.resume_data = checkpoint.data.duplicate(true)
	var tree := get_tree()
	tree.root.add_child(world)
	tree.current_scene = world
	queue_free()
