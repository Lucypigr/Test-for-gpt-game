extends RefCounted

const ITEMS := {
	"rapier": {"name": "Grave Needle", "kind": "WEAPON", "desc": "Fast strikes|Longer reach|Lighter damage"},
	"cleaver": {"name": "Grave Cleaver", "kind": "WEAPON", "desc": "Heavy strikes|Higher damage|Slower swings"},
	"blade": {"name": "Ashblade", "kind": "WEAPON", "desc": "Balanced damage|Balanced speed|Balanced reach"},
	"flame": {"name": "Cinder Wave", "kind": "SKILL", "desc": "Forward fire wave|42 damage / 130 range|5 sec cooldown"},
	"nova": {"name": "Grave Nova", "kind": "SKILL", "desc": "Blast on both sides|32 damage / 86 range|4 sec cooldown"},
	"fang": {"name": "Ember Fang", "kind": "RELIC", "desc": "+20% melee damage|Stacks each time|Lasts the whole run"},
	"feather": {"name": "Wraith Feather", "kind": "RELIC", "desc": "-20% dash cooldown|Stacks each time|Lasts the whole run"},
	"heart": {"name": "Hollow Heart", "kind": "RELIC", "desc": "+10 heal on room clear|Stacks each time|Lasts the whole run"}
}

var rng := RandomNumberGenerator.new()

func begin(seed_value: int) -> void:
	rng.seed = seed_value ^ 0x41A5B0

func offer(weapon: String, skill: String) -> Array[String]:
	var weapons: Array[String] = ["blade", "rapier", "cleaver"]
	weapons.erase(weapon)
	var skills: Array[String] = ["flame", "nova"]
	skills.erase(skill)
	var relics: Array[String] = ["fang", "feather", "heart"]
	return [weapons[rng.randi_range(0, weapons.size() - 1)], skills[rng.randi_range(0, skills.size() - 1)], relics[rng.randi_range(0, relics.size() - 1)]]
