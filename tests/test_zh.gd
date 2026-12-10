extends SceneTree

const ChineseFont := preload("res://ui_font_zh.gd")
const Upgrades := preload("res://upgrades.gd")
const Route := preload("res://room_route.gd")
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
	var font := ChineseFont.create_font()
	font.fallbacks = [preload("res://meta_font.gd").create_font(), preload("res://build_font.gd").create_font(), preload("res://chapter_font.gd").create_font(), preload("res://weapon_font.gd").create_font(), preload("res://element_font.gd").create_font(), preload("res://side_font.gd").create_font(), preload("res://gear_font.gd").create_font(), preload("res://forge_font.gd").create_font(), preload("res://arsenal_font.gd").create_font()]
	check(font.data.size() == ChineseFont.FONT_SIZE and font.get_font_name() == "Ashbound UI TC", "embedded font decompresses and loads")
	var strings: Array[String] = ["灰燼之誓", "墓穴守衛／第 2 階段", "選擇強化", "選擇前進路線", "你已陣亡", "冒險通關", "A/D 移動  空白鍵 跳躍  J 攻擊  K 衝刺  L 技能", "房間 3/4 | 餘燼 10"]
	for item in Upgrades.ITEMS.values():
		strings.append(item.name)
		strings.append(item.desc)
	var route := Route.new()
	strings.append(route.begin(2026).title)
	for seed_value in range(24):
		route.begin(seed_value)
		for depth in range(1,4):
			for room in route.next_options(depth):
				strings.append(room.title)
	var missing := {}
	for line in strings:
		for c in line:
			if not font.has_char(c.unicode_at(0)):
				missing[c] = true
	check(missing.is_empty(), "all translated text glyphs supported: " + str(missing))
	check(font.get_string_size("A/D 移動  空白鍵 跳躍  J 攻擊  K 衝刺  L 技能", HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x < 310, "keyboard help fits")
	var cards_fit := true
	for item in Upgrades.ITEMS.values():
		for line in String(item.desc).split("|"):
			cards_fit = cards_fit and font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x < 164
		cards_fit = cards_fit and font.get_string_size(item.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x < 164
	check(cards_fit, "all translated reward strings fit cards")
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	check(world.hud.zh_font != null and world.hud.zh_font.has_char("燼".unicode_at(0)), "HUD uses embedded Traditional Chinese font")
	for enemy in world.enemies:
		enemy.receive_hit(999,1,0)
	for i in range(4):
		await process_frame
	check(world.run_state == "reward", "reward HUD works after localization")
	print("ZH failures: ", failures)
	quit(0 if failures == 0 else 1)
