class_name MercsDB
## Mercenary types: act 1 rogue archers (fire/cold), act 2 desert mercenaries (four auras),
## act 3 iron wolves (fire/cold/lightning casters) and act 5 barbarian warriors.

const TYPES := {
	# ---------------- act 1: rogue archers ----------------
	"rogue_fire": {"name": "罗格弓箭手（火焰箭）", "act": 1, "sprite": "rogue_archer", "tint": [1.05, 1.0, 0.95],
		"style": "bow", "element": "fire", "proj": "arrow_fire", "phys_pct": 0.6,
		"weapon_kinds": ["bow", "xbow"],
		"hp": [110.0, 20.0], "dmg": [7.0, 15.0, 1.6, 2.2], "ar": [50.0, 18.0], "def": [20.0, 6.0],
		"cd": 1.15, "speed": 4.4, "range": 9.0, "follow": 3.0,
		"cost": [250, 60], "names": ["艾琳", "阿莉亚", "卡珊"], "greet": "火焰箭会替你开路。"},
	"rogue_cold": {"name": "罗格弓箭手（冰箭）", "act": 1, "sprite": "rogue_archer", "tint": [0.8, 0.92, 1.12],
		"style": "bow", "element": "cold", "proj": "arrow_ice", "phys_pct": 0.6,
		"weapon_kinds": ["bow", "xbow"],
		"hp": [110.0, 20.0], "dmg": [6.0, 14.0, 1.5, 2.1], "ar": [50.0, 18.0], "def": [20.0, 6.0],
		"cd": 1.15, "speed": 4.4, "range": 9.0, "follow": 3.0,
		"cost": [250, 60], "names": ["莱拉", "瑟琳娜", "米拉"], "greet": "冰箭会让它们慢下来。"},
	# ---------------- act 2: desert mercenaries (auras) ----------------
	"desert_might": {"name": "沙漠佣兵（力量光环）", "act": 2, "sprite": "bandit", "tint": [1.0, 0.9, 0.78],
		"style": "melee", "aura": "might", "weapon_kinds": ["spear", "javelin"],
		"hp": [160.0, 30.0], "dmg": [9.0, 18.0, 2.0, 3.0], "ar": [50.0, 20.0], "def": [30.0, 8.0],
		"cd": 1.3, "speed": 3.9, "range": 1.9, "follow": 2.6,
		"cost": [400, 90], "names": ["阿萨尔", "哈立德", "瓦希德"], "greet": "力量光环会让你的攻击更凶狠。"},
	"desert_blessed": {"name": "沙漠佣兵（祝福瞄准）", "act": 2, "sprite": "bandit", "tint": [0.95, 0.95, 1.05],
		"style": "melee", "aura": "blessed_aim", "weapon_kinds": ["spear", "javelin"],
		"hp": [160.0, 30.0], "dmg": [8.0, 17.0, 1.9, 2.9], "ar": [50.0, 20.0], "def": [30.0, 8.0],
		"cd": 1.3, "speed": 3.9, "range": 1.9, "follow": 2.6,
		"cost": [400, 90], "names": ["扎里姆", "法希姆", "纳迪尔"], "greet": "祝福瞄准会让你打得更准。"},
	"desert_defiance": {"name": "沙漠佣兵（反抗光环）", "act": 2, "sprite": "bandit", "tint": [0.85, 0.95, 1.0],
		"style": "melee", "aura": "defiance", "weapon_kinds": ["spear", "javelin"],
		"hp": [165.0, 31.0], "dmg": [8.0, 17.0, 1.9, 2.9], "ar": [50.0, 20.0], "def": [35.0, 9.0],
		"cd": 1.3, "speed": 3.9, "range": 1.9, "follow": 2.6,
		"cost": [400, 90], "names": ["巴希尔", "萨利姆", "塔里克"], "greet": "反抗光环会让你更耐打。"},
	"desert_freeze": {"name": "沙漠佣兵（神圣冰冻）", "act": 2, "sprite": "bandit", "tint": [0.8, 0.95, 1.15],
		"style": "melee", "aura": "holy_freeze", "weapon_kinds": ["spear", "javelin"],
		"hp": [160.0, 30.0], "dmg": [8.0, 17.0, 1.9, 2.9], "ar": [50.0, 20.0], "def": [30.0, 8.0],
		"cd": 1.3, "speed": 3.9, "range": 1.9, "follow": 2.6,
		"cost": [450, 100], "names": ["卡西姆", "伊本", "马利克"], "greet": "神圣冰冻会冻缓靠近的敌人。"},
	# ---------------- act 3: iron wolves (elemental casters) ----------------
	"ironwolf_fire": {"name": "铁狼法师（火焰）", "act": 3, "sprite": "npc_oldman", "tint": [1.0, 0.82, 0.65],
		"style": "caster", "element": "fire", "proj": "fireball", "phys_pct": 0.0,
		"weapon_kinds": ["sword"],
		"hp": [90.0, 16.0], "dmg": [8.0, 14.0, 1.8, 2.6], "ar": [40.0, 16.0], "def": [15.0, 5.0],
		"cd": 1.5, "speed": 4.0, "range": 9.0, "follow": 3.2,
		"cost": [600, 110], "names": ["杰兹", "贾拉德", "奥马尔"], "greet": "火焰会替你焚烧一切。"},
	"ironwolf_cold": {"name": "铁狼法师（寒冰）", "act": 3, "sprite": "npc_oldman", "tint": [0.72, 0.88, 1.1],
		"style": "caster", "element": "cold", "proj": "ice_orb", "phys_pct": 0.0,
		"weapon_kinds": ["sword"],
		"hp": [90.0, 16.0], "dmg": [7.0, 13.0, 1.7, 2.5], "ar": [40.0, 16.0], "def": [15.0, 5.0],
		"cd": 1.5, "speed": 4.0, "range": 9.0, "follow": 3.2,
		"cost": [600, 110], "names": ["梅林", "塞拉斯", "坎德"], "greet": "寒冰会替你把敌人冻住。"},
	"ironwolf_light": {"name": "铁狼法师（闪电）", "act": 3, "sprite": "npc_oldman", "tint": [0.88, 0.88, 1.12],
		"style": "caster", "element": "lightning", "proj": "lightning_bolt", "phys_pct": 0.0,
		"weapon_kinds": ["sword"],
		"hp": [90.0, 16.0], "dmg": [8.0, 15.0, 1.8, 2.6], "ar": [40.0, 16.0], "def": [15.0, 5.0],
		"cd": 1.45, "speed": 4.0, "range": 9.0, "follow": 3.2,
		"cost": [600, 110], "names": ["伊莱", "塔雷克", "瓦斯"], "greet": "闪电会撕开它们的阵线。"},
	# ---------------- act 5: barbarian warrior ----------------
	"barbarian": {"name": "野蛮人战士", "act": 5, "sprite": "hero_barbarian", "tint": [1.0, 0.98, 0.95],
		"style": "melee", "weapon_kinds": ["sword", "axe", "mace"],
		"hp": [200.0, 34.0], "dmg": [11.0, 21.0, 2.4, 3.6], "ar": [60.0, 20.0], "def": [25.0, 8.0],
		"cd": 1.25, "speed": 4.0, "range": 1.9, "follow": 2.6,
		"cost": [800, 130], "names": ["拉尔夫", "布洛姆", "斯卡德"], "greet": "哈洛加斯最好的战士，为你而战。"},
}

const AURA_TEXT := {
	"might": "力量光环：提高友军伤害",
	"blessed_aim": "祝福瞄准：提高友军命中",
	"defiance": "反抗光环：提高友军防御",
	"holy_freeze": "神圣冰冻：冻缓周围敌人",
}
const ACT_LABEL := {1: "第一幕", 2: "第二幕", 3: "第三幕", 5: "第五幕"}
const EQUIP_SLOTS := ["helm", "armor", "weapon"]
const SLOT_TEXT := {"helm": "头盔", "armor": "护甲", "weapon": "武器"}


static func type_def(t: String) -> Dictionary:
	return TYPES.get(t, {})


static func hire_cost(t: String, lvl: int) -> int:
	var md := type_def(t)
	if md.is_empty():
		return 0
	var c: Array = md.get("cost", [300, 60])
	return int(c[0]) + int(c[1]) * maxi(0, lvl - 1)


static func revive_cost(t: String, lvl: int) -> int:
	var md := type_def(t)
	if md.is_empty():
		return 120 + lvl * 40
	var c: Array = md.get("cost", [300, 60])
	return int(float(c[0]) * 0.4 + 50.0 * lvl)


static func max_hp(t: String, lvl: int, bonus: float = 0.0) -> float:
	var md := type_def(t)
	if md.is_empty():
		return 100.0 + 20.0 * lvl + bonus
	var hp: Array = md.get("hp", [100.0, 20.0])
	return float(hp[0]) + float(hp[1]) * lvl + bonus


static func types_for_act(act: int) -> Array:
	var out: Array = []
	for k in TYPES:
		if int(TYPES[k].get("act", 1)) == act:
			out.append(k)
	return out
