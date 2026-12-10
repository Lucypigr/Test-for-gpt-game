extends RefCounted

const ITEMS := {
	"rapier": {"name": "墓穴刺劍", "kind": "WEAPON", "desc": "快速連擊|攻擊距離較長|單次傷害較低"},
	"cleaver": {"name": "墓穴重刃", "kind": "WEAPON", "desc": "沉重斬擊|傷害較高|攻擊速度較慢"},
	"blade": {"name": "灰燼劍", "kind": "WEAPON", "desc": "均衡傷害|均衡速度|均衡距離"},
	"spear": {"name": "封印長槍", "kind": "WEAPON", "desc": "長距離直線刺擊|第 3 擊：破陣突刺|距離 102"},
	"scythe": {"name": "幽冥戰鐮", "kind": "WEAPON", "desc": "大範圍斬擊|第 3 擊：雙向旋斬|距離 76"},
	"dagger": {"name": "影刃匕首", "kind": "WEAPON", "desc": "短距離高速連擊|背刺傷害 +60%|距離 33–45"},
	"hammer": {"name": "熔爐戰錘", "kind": "WEAPON", "desc": "沉重攻擊|第 3 擊：雙向破盾|距離 72"},
	"flame": {"name": "灰燼波", "kind": "SKILL", "desc": "向前釋放火焰|傷害 42／距離 130|冷卻 5 秒"},
	"nova": {"name": "幽冥爆發", "kind": "SKILL", "desc": "雙向範圍爆發|傷害 32／距離 86|冷卻 4 秒"},
	"frost": {"name": "寒霜爆發", "kind": "SKILL", "desc": "雙向傷害 26／距離 96|減速 45%／首領 20%|持續 2.4 秒／冷卻 4.8 秒"},
	"thunder": {"name": "雷光之矛", "kind": "SKILL", "desc": "直線傷害 31／距離 155|標記 3 秒／近戰 +25%|冷卻 4.5 秒"},
	"brand": {"name": "焚燼之印", "kind": "SKILL", "desc": "向前傷害 28／距離 112|灼燒 3 次，每次 6|冷卻 5 秒"},
	"fang": {"name": "灰燼之牙", "kind": "RELIC", "desc": "近戰傷害 +20%|可重複疊加|本輪持續生效"},
	"feather": {"name": "幽魂之羽", "kind": "RELIC", "desc": "衝刺冷卻減少 20%|可重複疊加|本輪持續生效"},
	"heart": {"name": "空洞之心", "kind": "RELIC", "desc": "清除房間額外回血 10|可重複疊加|本輪持續生效"},
	"edge": {"name": "灰燼之刃", "kind": "RELIC", "desc": "連擊第 3 擊傷害 +40%|可重複疊加|本輪持續生效"},
	"spirit": {"name": "幽魂之心", "kind": "RELIC", "desc": "技能冷卻減少 20%|可重複疊加|本輪持續生效"},
	"ward": {"name": "墓穴之心", "kind": "RELIC", "desc": "受到傷害減少 15%|可重複疊加|本輪持續生效"},
	"echo": {"name": "灰燼之羽", "kind": "RELIC", "desc": "近戰命中時|技能冷卻減少 0.3 秒|可重複疊加"},
	"element": {"name": "元素之心", "kind": "RELIC", "desc": "元素狀態延長 1 秒|灼燒傷害多 1 次|可重複疊加"}
}

var rng := RandomNumberGenerator.new()

func begin(seed_value: int) -> void:
	rng.seed = seed_value ^ 0x41A5B0

func offer(weapon: String, skill: String, weapon_rank: int = 1, skill_rank: int = 1) -> Array[String]:
	var weapons: Array[String] = ["blade", "rapier", "cleaver", "spear", "scythe", "dagger", "hammer"]
	# The basic blade always has a replacement available. Other equipped gear can be improved.
	if weapon != "blade" and weapon_rank < 3:
		weapons = [weapon]
	else:
		weapons.erase(weapon)
	var skills: Array[String] = ["flame", "nova", "frost", "thunder", "brand"]
	if skill != "" and skill_rank < 3:
		skills = [skill]
	else:
		skills.erase(skill)
	var relics: Array[String] = ["fang", "feather", "heart", "edge", "ward"]
	if skill != "":
		relics.append_array(["spirit", "echo"])
	if skill in ["frost", "thunder", "brand"]:
		relics.append("element")
	return [weapons[rng.randi_range(0, weapons.size() - 1)], skills[rng.randi_range(0, skills.size() - 1)], relics[rng.randi_range(0, relics.size() - 1)]]

static func reward_description(item: String, combat) -> String:
	var entry: Dictionary = ITEMS[item]
	if entry.kind == "WEAPON" and item == combat.weapon:
		return "武器強化 %d → %d|基礎傷害 +20%%|本輪持續生效" % [combat.weapon_rank, combat.weapon_rank + 1]
	if entry.kind == "SKILL" and item == combat.skill:
		return "技能強化 %d → %d|基礎傷害 +25%%|本輪持續生效" % [combat.skill_rank, combat.skill_rank + 1]
	return entry.desc
