extends RefCounted

const ITEMS := {
	"rapier": {"name": "墓穴刺劍", "kind": "WEAPON", "desc": "快速連擊|攻擊距離較長|單次傷害較低"},
	"cleaver": {"name": "墓穴重刃", "kind": "WEAPON", "desc": "沉重斬擊|傷害較高|攻擊速度較慢"},
	"blade": {"name": "灰燼劍", "kind": "WEAPON", "desc": "均衡傷害|均衡速度|均衡距離"},
	"flame": {"name": "灰燼波", "kind": "SKILL", "desc": "向前釋放火焰|傷害 42／距離 130|冷卻 5 秒"},
	"nova": {"name": "幽冥爆發", "kind": "SKILL", "desc": "雙向範圍爆發|傷害 32／距離 86|冷卻 4 秒"},
	"fang": {"name": "灰燼之牙", "kind": "RELIC", "desc": "近戰傷害 +20%|可重複疊加|本輪持續生效"},
	"feather": {"name": "幽魂之羽", "kind": "RELIC", "desc": "衝刺冷卻減少 20%|可重複疊加|本輪持續生效"},
	"heart": {"name": "空洞之心", "kind": "RELIC", "desc": "清除房間額外回血 10|可重複疊加|本輪持續生效"}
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
