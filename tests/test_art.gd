extends SceneTree

const Art := preload("res://sprite_anim.gd")
const Player := preload("res://player.gd")
const Enemy := preload("res://dummy.gd")
const Mage := preload("res://hex_enemy.gd")
const Boss := preload("res://boss.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS: ", label)
	else:
		failures += 1
		push_error("FAIL: " + label)

func valid_sample(sample: Array) -> bool:
	var texture: Texture2D = sample[0]
	return texture.get_width() % texture.get_height() == 0 and sample[1] >= 0 and sample[1] < Art.count(texture)

func _run() -> void:
	var p := Player.new()
	check(Art.count(Player.IDLE) == 11 and Art.count(Player.RUN) == 8 and Art.count(Player.ATTACK) == 6, "hero sheet counts")
	check(Art.progress(Player.DEATH, 100.0) == 8 and Art.progress(Player.DEATH, -1.0) == 0, "clamped frame bounds")
	p.velocity.y = -10
	check(p.animation_sample()[0] == Player.JUMP, "ascending jump")
	p.velocity.y = 10
	check(p.animation_sample()[0] == Player.FALL, "descending fall")
	p.combat.dash_left = 0.1
	check(p.animation_sample()[0] == Player.DASH, "dash frame")
	p.combat.dash_left = 0.0
	p.combat.stage = 1
	p.combat.elapsed = 0.01
	check(p.animation_sample()[0] == Player.ATTACK and p.animation_sample()[1] < 4, "attack anticipation")
	p.combat.elapsed = 0.06
	p.combat.struck = true
	check(p.animation_sample()[1] == 4, "attack frame follows impact")
	p.combat.hurt_left = 0.5
	check(p.animation_sample()[0] == Player.HURT, "hero hit reaction")
	p.defeated = true
	p.death_art_time = 1.0
	check(p.animation_sample()[0] == Player.DEATH and p.animation_sample()[1] == 8, "death animation holds final frame")
	p.reset_for_run(Vector2.ZERO)
	check(not p.defeated and p.death_art_time == 0.0, "restart clears animation")
	p.free()
	for kind in Enemy.ANIMATIONS:
		var e := Enemy.new()
		e.visual_type = kind
		check(valid_sample(e.animation_sample()), kind + " idle")
		e.velocity.x = 40
		check(e.animation_sample()[0] == Enemy.ANIMATIONS[kind][1], kind + " movement")
		e.state = Enemy.State.WINDUP
		e.state_left = 0.1
		check(valid_sample(e.animation_sample()), kind + " telegraph")
		e.swing_left = 0.16
		check(e.animation_sample()[0] == Enemy.ANIMATIONS[kind][2], kind + " attack")
		e.flash = 0.14
		check(e.animation_sample()[0] == Enemy.ANIMATIONS[kind][3], kind + " hit")
		e.hp = 0
		e.death_time = 4.0
		check(e.animation_sample()[0] == Enemy.ANIMATIONS[kind][4] and valid_sample(e.animation_sample()), kind + " death")
		e.free()
	var mage := Mage.new()
	root.add_child(mage)
	check(mage.visual_type == "mage", "caster chooses mage art")
	mage.free()
	var boss := Boss.new()
	check(boss.animation_sample()[0] == Boss.BOSS_IDLE, "unique boss idle")
	boss.state = Enemy.State.WINDUP
	boss.state_left = 0.4
	check(boss.animation_sample()[0] == Boss.BOSS_ATTACK1, "boss slash animation")
	boss.attack_kind = "slam"
	check(boss.animation_sample()[0] == Boss.BOSS_ATTACK2, "boss slam animation")
	boss.charging_left = 0.2
	check(boss.animation_sample()[0] == Boss.BOSS_RUN, "boss charge animation")
	boss.hp = 0
	check(boss.animation_sample()[0] == Boss.BOSS_DEATH, "boss death animation")
	boss.free()
	quit(failures)
