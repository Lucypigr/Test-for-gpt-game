extends SceneTree
const Gear := preload("res://gear_roll.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, message: String) -> void:
	if ok:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
func frames(n: int) -> void:
	for i in range(n):
		await physics_frame
func clear_room(world) -> void:
	for enemy in world.enemies:
		enemy.receive_hit(999, 1, 0)
	await frames(4)
func tap(point: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 1
	e.position = point
	e.pressed = true
	root.push_input(e, true)
	e.pressed = false
	root.push_input(e, true)
func _run() -> void:
	var a := Gear.new()
	var b := Gear.new()
	a.begin(8754)
	b.begin(8754)
	var same := true
	var valid := true
	var counts := [0,0,0,0]
	var elite_sum := 0
	var normal_sum := 0
	for i in range(2000):
		var kind := "WEAPON" if i % 2 == 0 else "SKILL"
		var x := a.roll(kind,false,1)
		var y := b.roll(kind,false,1)
		same = same and x == y
		valid = valid and Gear.valid(x,kind)
		counts[x.grade] += 1
		normal_sum += x.grade
	check(same, "deterministic independent gear RNG")
	check(valid and counts.min() > 0, "all four rarities and unique category-specific affixes")
	a.begin(8754)
	for i in range(2000):
		elite_sum += a.roll("WEAPON",true,2).grade
	check(elite_sum > normal_sum, "elite and chapter two increase average rarity")
	check(a.roll("WEAPON",false,1,3).grade == 3, "upgrade rarity floor")
	check(not Gear.valid({"grade":2,"affixes":["fierce","fierce"]},"WEAPON"), "duplicate affix rejected")
	check(not Gear.valid({"grade":1,"affixes":["potent"]},"WEAPON"), "wrong category rejected")
	check(a.roll("RELIC",false,1).is_empty(), "relic rewards unaffected")
	var world = load("res://main.tscn").instantiate()
	world.seed_override = 53
	root.add_child(world)
	await frames(8)
	var p = world.player
	var c = p.combat
	check(c.weapon_roll.grade == 0 and c.skill_roll.grade == 0,"initial equipment ordinary")
	c.equip_weapon("spear", {"grade":3,"affixes":["fierce","swift","reach"]})
	check(c.attack_damage(0)==12 and is_equal_approx(c.attack_duration(0),0.28*0.88) and is_equal_approx(c.attack_reach(0),67.0*1.15),"three affixes change actual weapon stats")
	c.equip_weapon("spear")
	check(c.weapon_rank==2 and c.weapon_roll.grade==3, "merchant rank upgrade preserves roll")
	c.equip_weapon("scythe", {"grade":1,"affixes":["finish"]})
	check(c.weapon_rank==1 and c.attack_damage(0)==17 and c.attack_damage(2)==40, "finisher changes only third hit")
	c.equip_weapon("blade")
	check(c.weapon_roll.grade==0 and c.attack_damage(0)==12, "replacement clears former affixes")
	c.equip_skill("flame", {"grade":3,"affixes":["potent","quick","resonance"]})
	check(c.skill_damage()==50 and is_equal_approx(c.skill_interval(),4.25),"skill potency and cooldown")
	for enemy in world.enemies:
		enemy.ai_enabled = false
		enemy.position.x = 800
	var target = world.enemies[0]
	target.hp = 100
	target.position = p.position + Vector2(30,0)
	await frames(3)
	Input.action_press("skill")
	await frames(3)
	Input.action_release("skill")
	check(target.hp==50,"potent skill changes enemy health")
	target.position = p.position + Vector2(30,0)
	target.velocity = Vector2.ZERO
	target.hp=100
	var before: float = c.skill_cooldown
	c.stage=1
	c.attack_dir=1.0
	c._strike()
	check(target.hp==88 and is_equal_approx(c.skill_cooldown,before-0.5),"successful melee triggers resonance")
	target.position.x = 800
	before=c.skill_cooldown
	c._strike()
	check(is_equal_approx(c.skill_cooldown,before),"miss cannot refund cooldown")
	c.equip_skill("nova",{"grade":1,"affixes":["guard"]})
	c.hp=100
	c.hurt_left=0
	c.skill_cooldown=2
	check(c.receive_damage(20) and c.hp==82,"guard reduces actual damage during cooldown")
	c.hurt_left=0
	c.skill_cooldown=0
	check(c.receive_damage(20) and c.hp==62,"guard inactive when ready")
	c.reset_build()
	c.reset()
	await clear_room(world)
	check(world.reward_rolls.size()==3 and Gear.valid(world.reward_rolls[0],"WEAPON") and Gear.valid(world.reward_rolls[1],"SKILL"),"actual reward exposes valid rolls")
	var chosen: Dictionary = world.reward_rolls[0].duplicate(true)
	tap(world.hud.reward_rect(0).get_center())
	check(c.weapon_roll==chosen and world.reward_rolls.is_empty(),"touch selects exact shown roll")
	check(not world.select_reward(0),"reward cannot be claimed twice")
	world.select_route(0)
	await frames(5)
	check(c.weapon_roll==chosen,"roll survives room transition")
	await clear_room(world)
	check(world.reward_rolls[0].grade >= chosen.grade,"same equipment has no rarity downgrade")
	var skill_roll: Dictionary = world.reward_rolls[1].duplicate(true)
	world.select_reward(1)
	check(c.skill_roll==skill_roll and c.weapon_roll==chosen,"weapon and skill affixes independent")
	var font: Font = world.hud.zh_font
	var chars_ok := true
	for ch in "普通稀有史詩傳奇詞綴共鳴守護替換":
		chars_ok=chars_ok and font.has_char(ch.unicode_at(0))
	check(chars_ok,"all rarity labels have Traditional Chinese glyphs")
	var fits := true
	for i in range(3):
		fits = fits and Rect2(Vector2.ZERO,world.hud.size).encloses(world.hud.reward_rect(i))
	for detail in Gear.DETAILS.values():
		fits=fits and font.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x<174
	check(fits,"reward cards and affix labels fit viewport")
	world.run_state="defeat"
	world.restart_run()
	check(c.weapon_roll.grade==0 and c.skill_roll.grade==0 and c.weapon_roll.affixes.is_empty() and c.skill_roll.affixes.is_empty(),"new run removes rolled traits")
	world.queue_free()
	await frames(2)
	quit(1 if failures else 0)
