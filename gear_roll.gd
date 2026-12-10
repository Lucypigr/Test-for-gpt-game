extends RefCounted

const NAMES := ["普通", "稀有", "史詩", "傳奇"]
const COLORS := [Color("#ddd1c3"), Color("#78cffa"), Color("#ce99f8"), Color("#ffcc70")]
const WEAPON := ["fierce", "swift", "finish", "reach"]
const SKILL := ["potent", "quick", "resonance", "guard"]
const DETAILS := {
	"fierce": "近戰傷害 +15%",
	"swift": "攻擊間隔 -12%",
	"finish": "第 3 擊傷害 +25%",
	"reach": "近戰距離 +15%",
	"potent": "技能傷害 +20%",
	"quick": "技能冷卻 -15%",
	"resonance": "近戰命中：冷卻 -0.5 秒",
	"guard": "技能冷卻中減傷 10%"
}
const SHORT := {"fierce":"傷害", "swift":"攻速", "finish":"連擊", "reach":"距離", "potent":"傷害", "quick":"冷卻", "resonance":"共鳴", "guard":"守護"}
var rng := RandomNumberGenerator.new()

func begin(seed_value: int) -> void:
	rng.seed = seed_value ^ 0x2EC491

func roll(kind: String, elite: bool, chapter: int, minimum: int = 0) -> Dictionary:
	if kind not in ["WEAPON", "SKILL"]:
		return {}
	var chance := rng.randi_range(1, 100) + (8 if elite else 0) + (4 if chapter == 2 else 0)
	var grade := 3 if chance >= 98 else (2 if chance >= 83 else (1 if chance >= 51 else 0))
	grade = maxi(grade, clampi(minimum, 0, 3))
	var pool: Array = (WEAPON if kind == "WEAPON" else SKILL).duplicate()
	var affixes: Array[String] = []
	for i in range(grade):
		var index := rng.randi_range(0, pool.size() - 1)
		affixes.append(pool.pop_at(index))
	return {"grade": grade, "affixes": affixes}

static func valid(data: Dictionary, kind: String) -> bool:
	if not data.has("grade") or not data.has("affixes") or not data.grade is int or not data.affixes is Array:
		return false
	var grade: int = data.grade
	var pool: Array = WEAPON if kind == "WEAPON" else SKILL
	if grade < 0 or grade > 3 or data.affixes.size() != grade:
		return false
	var seen: Array = []
	for affix in data.affixes:
		if affix not in pool or affix in seen:
			return false
		seen.append(affix)
	return kind in ["WEAPON", "SKILL"]

static func summary(data: Dictionary) -> String:
	var names: PackedStringArray = []
	for affix in data.get("affixes", []):
		names.append(SHORT[affix])
	return "／".join(names)
