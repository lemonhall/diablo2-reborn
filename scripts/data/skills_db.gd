class_name SkillsDB
## Every skill: class, tree, level requirement, prerequisites, effect type,
## mana cost [base, per level], description template and parameters.
## Numeric params are [base, per-level]. `syn` maps another skill id to the
## fraction of its level added as bonus damage (e.g. 0.08 = +8%/level).

static var SKILLS: Dictionary = {}

static func _static_init() -> void:
	_build()

static func get_skill(id: String) -> Dictionary:
	return SKILLS.get(id, {})

static func cls_skills(cls: String) -> Array:
	var out: Array = []
	for sid in SKILLS:
		if SKILLS[sid]["cls"] == cls:
			out.append(sid)
	return out

static func _def(id: String, name: String, cls: String, tree: String, lvl: int, req: Array, type: String,
		mana: Array, desc: String, params: Dictionary, syn: Dictionary = {}) -> void:
	SKILLS[id] = {
		"id": id, "name": name, "cls": cls, "tree": tree, "lvl": lvl, "req": req, "type": type,
		"mana": mana, "desc": desc, "params": params, "syn": syn,
	}

static func _build() -> void:
	# ============================ AMAZON ==================================
	_def("magic_arrow", "魔法箭", "amazon", "bow", 1, [], "projectile", [1.0, 0.1],
		"射出一支蕴含魔力的箭矢，造成 {mult_pct}% 武器伤害并附加 {dmg_min}-{dmg_max} 点魔法伤害。",
		{"proj": "arrow_magic", "speed": 580.0, "range": 560.0, "count": [1, 0], "spread": 0.0, "mult": [1.0, 0.05],
		"dmg_min": [2, 1.5], "dmg_max": [4, 2.5], "element": "magic"}, {"strafe": 0.05})
	_def("cold_arrow", "冰箭", "amazon", "bow", 1, [], "projectile", [2.0, 0.15],
		"射出寒冰之箭，造成 {mult_pct}% 武器伤害与 {dmg_min}-{dmg_max} 点冰冷伤害，并冻缓敌人 {cold_dur} 秒。",
		{"proj": "arrow_ice", "speed": 560.0, "range": 540.0, "count": [1, 0], "spread": 0.0, "mult": [0.8, 0.04],
		"dmg_min": [3, 2.5], "dmg_max": [6, 4.0], "element": "cold", "cold_dur": [2.0, 0.2], "chill": 30.0},
		{"ice_arrow": 0.08, "strafe": 0.05})
	_def("multiple_shot", "多重箭", "amazon", "bow", 6, ["magic_arrow"], "projectile", [3.0, 0.25],
		"同时射出 {count} 支箭矢，每支造成 {mult_pct}% 武器伤害。",
		{"proj": "arrow", "speed": 580.0, "range": 500.0, "count": [3, 1], "spread": 34.0, "mult": [0.75, 0.04]},
		{"strafe": 0.05})
	_def("exploding_arrow", "爆炸箭", "amazon", "bow", 12, ["multiple_shot"], "projectile", [4.0, 0.3],
		"射出爆炸箭矢，命中后爆炸，造成 {mult_pct}% 武器伤害与 {dmg_min}-{dmg_max} 点范围火焰伤害。",
		{"proj": "arrow_fire", "speed": 540.0, "range": 520.0, "count": [1, 0], "spread": 0.0, "mult": [0.9, 0.05],
		"dmg_min": [8, 4], "dmg_max": [14, 6], "element": "fire", "explode_radius": [170, 10.0]}, {"fire_arrow": 0.0})
	_def("ice_arrow", "急冻箭", "amazon", "bow", 18, ["cold_arrow"], "projectile", [5.0, 0.35],
		"射出急冻箭矢，造成 {mult_pct}% 武器伤害与 {dmg_min}-{dmg_max} 点冰冷伤害，并冻结敌人 {freeze_dur} 秒。",
		{"proj": "arrow_ice", "speed": 560.0, "range": 540.0, "count": [1, 0], "spread": 0.0, "mult": [0.9, 0.05],
		"dmg_min": [10, 5], "dmg_max": [18, 7], "element": "cold", "freeze_dur": [1.2, 0.08], "explode_radius": [120, 6.0]})
	_def("strafe", "扫射", "amazon", "bow", 24, ["multiple_shot"], "projectile", [8.0, 0.5],
		"向周围敌人倾泻 {count} 支箭矢，每支造成 {mult_pct}% 武器伤害。",
		{"proj": "arrow", "speed": 620.0, "range": 540.0, "count": [5, 1], "spread": 150.0, "mult": [0.7, 0.03], "scatter": true,
		"max_count": 16}, {"multiple_shot": 0.05})
	_def("inner_sight", "心灵视野", "amazon", "passive", 1, [], "curse", [5.0, 0.3],
		"降低 {radius} 范围内敌人的防御 {enemy_def_pct}%，持续 {duration} 秒。",
		{"radius": [360, 24], "duration": [10.0, 1.0], "enemy_def_pct": [30, 1.5]})
	_def("critical_strike", "致命一击", "amazon", "passive", 1, [], "passive", [0, 0],
		"被动：攻击有 {crit}% 几率造成双倍伤害。", {"crit": [5, 3]})
	_def("penetrate", "刺穿", "amazon", "passive", 6, [], "passive", [0, 0],
		"被动：命中率提高 {ar_pct}%。", {"ar_pct": [15, 10]})
	_def("dodge", "闪避", "amazon", "passive", 6, [], "passive", [0, 0],
		"被动：有 {dodge}% 几率完全闪避近战攻击。", {"dodge": [6, 2]})
	_def("pierce", "穿透", "amazon", "passive", 12, ["penetrate"], "passive", [0, 0],
		"被动：箭矢与标枪有 {pierce}% 几率穿透敌人。", {"pierce": [20, 5]})
	_def("valkyrie", "女武神", "amazon", "passive", 24, ["penetrate", "dodge"], "summon", [20.0, 1.5],
		"召唤女武神为你作战，生命 {hp}，持续 {duration} 秒。",
		{"kind": "valkyrie", "max_count": 1, "hp": [300, 50], "dmg_min": [20, 8], "dmg_max": [40, 12], "def": [80, 20],
		"ar": [100, 25], "duration": [120.0, 10.0]})
	_def("jab", "戳刺", "amazon", "javelin", 1, [], "melee", [1.0, 0.08],
		"快速连续攻击 {hits} 次，每次造成 {mult_pct}% 武器伤害。",
		{"mult": [0.85, 0.05], "hits": [3, 0.0], "ar_pct": [20, 10]})
	_def("poison_javelin", "毒枪", "amazon", "javelin", 1, [], "projectile", [3.0, 0.2],
		"投出淬毒的标枪，造成 {mult_pct}% 武器伤害与 {dmg_min}-{dmg_max} 点毒素伤害，持续 {poison_dur} 秒。",
		{"proj": "javelin", "speed": 540.0, "range": 540.0, "count": [1, 0], "spread": 0.0, "mult": [1.0, 0.05],
		"dmg_min": [6, 4], "dmg_max": [12, 6], "element": "poison", "poison_dur": [4.0, 0.3]}, {"power_strike": 0.06, "lightning_bolt": 0.06})
	_def("power_strike", "威力一击", "amazon", "javelin", 6, ["jab"], "melee", [2.0, 0.15],
		"猛力一击，造成 {mult_pct}% 武器伤害并附加 {add_min}-{add_max} 点闪电伤害。",
		{"mult": [1.1, 0.06], "add_min": [4, 3], "add_max": [10, 5], "element": "lightning", "ar_pct": [30, 10]})
	_def("lightning_bolt", "闪电球", "amazon", "javelin", 12, ["poison_javelin"], "projectile", [5.0, 0.3],
		"投出闪电球，造成 {mult_pct}% 武器伤害与 {dmg_min}-{dmg_max} 点闪电伤害，可穿透 {pierce} 个敌人。",
		{"proj": "lightning_bolt", "speed": 580.0, "range": 580.0, "count": [1, 0], "spread": 0.0, "mult": [0.9, 0.04],
		"dmg_min": [12, 7], "dmg_max": [24, 12], "element": "lightning", "pierce": [1, 0.34]}, {"power_strike": 0.06})
	_def("charged_strike", "充能一击", "amazon", "javelin", 18, ["power_strike"], "melee", [4.0, 0.25],
		"造成 {mult_pct}% 武器伤害与 {add_min}-{add_max} 点闪电伤害，并释放闪电冲击周围敌人，造成 {aoe_min}-{aoe_max} 点闪电伤害。",
		{"mult": [1.0, 0.05], "add_min": [14, 9], "add_max": [28, 16], "element": "lightning", "aoe_radius": [90, 8],
		"aoe_min": [8, 5], "aoe_max": [16, 9], "ar_pct": [20, 8]})
	_def("lightning_strike", "闪电之击", "amazon", "javelin", 24, ["charged_strike"], "melee", [7.0, 0.4],
		"造成 {mult_pct}% 武器伤害与 {add_min}-{add_max} 点闪电伤害，闪电会在周围 {aoe_radius} 范围内跳跃，造成 {aoe_min}-{aoe_max} 点伤害。",
		{"mult": [1.0, 0.06], "add_min": [10, 6], "add_max": [20, 12], "element": "lightning", "aoe_radius": [150, 10],
		"aoe_min": [14, 8], "aoe_max": [28, 14], "ar_pct": [20, 8]})

	# ============================ SORCERESS ===============================
	_def("fire_bolt", "火弹", "sorceress", "fire", 1, [], "projectile", [2.0, 0.14],
		"向敌人投出一枚火弹，造成 {dmg_min}-{dmg_max} 点火焰伤害。",
		{"proj": "fireball", "speed": 560.0, "range": 540.0, "count": [1, 0], "spread": 0.0, "dmg_min": [4, 2.5],
		"dmg_max": [8, 4.5], "element": "fire"}, {"fireball": 0.14, "meteor": 0.14})
	_def("warmth", "温暖", "sorceress", "fire", 1, [], "passive", [0, 0],
		"被动：法力回复速度提高 {mana_regen_pct}%。", {"mana_regen_pct": [30, 12]})
	_def("fireball", "火球", "sorceress", "fire", 6, ["fire_bolt"], "projectile", [4.0, 0.35],
		"投出一枚火球，爆炸并对范围内敌人造成 {dmg_min}-{dmg_max} 点火焰伤害。",
		{"proj": "fireball", "speed": 520.0, "range": 580.0, "count": [1, 0], "spread": 0.0, "dmg_min": [12, 7],
		"dmg_max": [24, 12], "element": "fire", "explode_radius": [200, 14.0]}, {"fire_bolt": 0.14, "meteor": 0.14})
	_def("fire_wall", "火墙", "sorceress", "fire", 12, ["fire_bolt"], "ground", [8.0, 0.5],
		"在面前燃起一道火墙，持续 {duration} 秒，每秒对穿过的敌人造成 {dmg_min}-{dmg_max} 点火焰伤害。",
		{"radius": [46, 4], "growth": [150, 10], "duration": [4.0, 0.3], "tick": 0.3, "dmg_min": [8, 4], "dmg_max": [16, 6],
		"element": "fire", "shape": "wall"}, {"fire_bolt": 0.05, "fireball": 0.05, "meteor": 0.05})
	_def("meteor", "陨石", "sorceress", "fire", 24, ["fireball", "fire_wall"], "ground", [14.0, 0.8],
		"召唤陨石轰击目标区域，造成 {dmg_min}-{dmg_max} 点火焰伤害，并留下持续燃烧的火焰。",
		{"radius": [240, 14], "delay": 1.0, "dmg_min": [40, 14], "dmg_max": [80, 22], "element": "fire",
		"burn_min": [4, 2], "burn_max": [8, 3], "burn_dur": [2.0, 0.1], "shape": "meteor"},
		{"fire_bolt": 0.08, "fireball": 0.12, "fire_wall": 0.06})
	_def("fire_mastery", "火焰掌握", "sorceress", "fire", 30, ["fireball"], "passive", [0, 0],
		"被动：提高所有火焰技能伤害 {fire_mastery}%。", {"fire_mastery": [10, 8]})
	_def("charged_bolt", "充能弹", "sorceress", "lightning", 1, [], "projectile", [2.0, 0.12],
		"施放 {count} 枚充能弹，每枚造成 {dmg_min}-{dmg_max} 点闪电伤害。",
		{"proj": "lightning_bolt", "speed": 480.0, "range": 400.0, "count": [3, 1], "spread": 44.0, "dmg_min": [3, 1.8],
		"dmg_max": [7, 3.2], "element": "lightning", "scatter": true},
		{"nova": 0.06, "lightning": 0.06, "chain_lightning": 0.04})
	_def("static_field", "静电力场", "sorceress", "lightning", 6, ["charged_bolt"], "nova", [7.0, 0.4],
		"释放静电力场，使 {radius} 范围内的敌人损失 {pct_hp}% 当前生命（不低于 1 点）。",
		{"radius": [360, 20], "pct_hp": [25, 1.5], "element": "lightning"}, {"nova": 0.05, "lightning": 0.05})
	_def("nova", "新星", "sorceress", "lightning", 12, ["static_field"], "nova", [9.0, 0.5],
		"释放环形电流，对 {radius} 范围内的敌人造成 {dmg_min}-{dmg_max} 点闪电伤害。",
		{"radius": [220, 12], "dmg_min": [8, 5], "dmg_max": [20, 9], "element": "lightning"},
		{"charged_bolt": 0.06, "lightning": 0.06, "chain_lightning": 0.06})
	_def("lightning", "闪电", "sorceress", "lightning", 18, ["nova"], "beam", [10.0, 0.6],
		"射出一道闪电，对目标及附近 {chain} 个敌人造成 {dmg_min}-{dmg_max} 点闪电伤害。",
		{"range": [560, 0], "dmg_min": [20, 12], "dmg_max": [48, 20], "element": "lightning", "chain": [1, 0.4]},
		{"charged_bolt": 0.08, "nova": 0.08, "chain_lightning": 0.08})
	_def("teleport", "传送", "sorceress", "lightning", 18, ["static_field"], "teleport", [18.0, 0.75],
		"瞬间移动到鼠标所指的位置。", {"range": [1000.0, 40.0]})
	_def("chain_lightning", "连锁闪电", "sorceress", "lightning", 24, ["lightning"], "beam", [12.0, 0.7],
		"闪电在至多 {chain} 个敌人之间跳跃，每次造成 {dmg_min}-{dmg_max} 点闪电伤害。",
		{"range": [560, 0], "dmg_min": [16, 9], "dmg_max": [36, 15], "element": "lightning", "chain": [4, 1]},
		{"charged_bolt": 0.08, "nova": 0.08, "lightning": 0.08})
	_def("lightning_mastery", "闪电掌握", "sorceress", "lightning", 30, ["lightning"], "passive", [0, 0],
		"被动：提高所有闪电技能伤害 {lightning_mastery}%。", {"lightning_mastery": [10, 8]})
	_def("ice_bolt", "冰弹", "sorceress", "cold", 1, [], "projectile", [2.0, 0.14],
		"发射一枚冰弹，造成 {dmg_min}-{dmg_max} 点冰冷伤害并冻缓敌人 {cold_dur} 秒。",
		{"proj": "ice_orb", "speed": 540.0, "range": 520.0, "count": [1, 0], "spread": 0.0, "dmg_min": [4, 2.5],
		"dmg_max": [8, 4.5], "element": "cold", "cold_dur": [2.0, 0.3], "chill": 30.0},
		{"ice_blast": 0.12, "glacial_spike": 0.06, "blizzard": 0.06, "frozen_orb": 0.06})
	_def("frozen_armor", "冰封装甲", "sorceress", "cold", 1, [], "buff", [5.0, 0.3],
		"冰霜护甲环绕全身，防御提高 {def_pct}%，持续 {duration} 秒；近战攻击者会被冻缓。",
		{"duration": [60.0, 6.0], "def_pct": [30, 10], "def_flat": [10, 5], "chill_attackers": 30.0})
	_def("frost_nova", "冰霜新星", "sorceress", "cold", 6, ["ice_bolt"], "nova", [7.0, 0.45],
		"释放冰霜冲击，对 {radius} 范围内的敌人造成 {dmg_min}-{dmg_max} 点冰冷伤害并冻缓 {cold_dur} 秒。",
		{"radius": [220, 12], "dmg_min": [8, 4], "dmg_max": [16, 7], "element": "cold", "cold_dur": [2.5, 0.25],
		"slow_pct": 35.0}, {"ice_bolt": 0.06, "ice_blast": 0.06, "glacial_spike": 0.06, "blizzard": 0.04})
	_def("ice_blast", "冰爆", "sorceress", "cold", 12, ["ice_bolt"], "projectile", [6.0, 0.4],
		"发射一枚冰爆弹，造成 {dmg_min}-{dmg_max} 点冰冷伤害并冻缓敌人 {cold_dur} 秒。",
		{"proj": "ice_orb", "speed": 520.0, "range": 540.0, "count": [1, 0], "spread": 0.0, "dmg_min": [12, 7],
		"dmg_max": [24, 11], "element": "cold", "cold_dur": [3.0, 0.3], "chill": 40.0},
		{"glacial_spike": 0.12, "blizzard": 0.08, "frozen_orb": 0.08})
	_def("glacial_spike", "冰川尖刺", "sorceress", "cold", 18, ["ice_blast"], "projectile", [8.0, 0.5],
		"投出冰刺，造成 {dmg_min}-{dmg_max} 点冰冷伤害，并冻结小范围内的敌人 {freeze_dur} 秒。",
		{"proj": "ice_orb", "speed": 540.0, "range": 540.0, "count": [1, 0], "spread": 0.0, "dmg_min": [16, 9],
		"dmg_max": [32, 15], "element": "cold", "freeze_dur": [1.2, 0.08], "explode_radius": [140, 8.0]},
		{"blizzard": 0.10, "frozen_orb": 0.10})
	_def("blizzard", "暴风雪", "sorceress", "cold", 24, ["glacial_spike", "ice_blast", "frost_nova"], "ground", [15.0, 0.9],
		"召唤持续 {duration} 秒的暴风雪，每秒对范围内敌人造成 {dmg_min}-{dmg_max} 点冰冷伤害并冻缓敌人。",
		{"radius": [260, 14], "duration": [4.0, 0.25], "tick": 0.25, "dmg_min": [12, 6], "dmg_max": [28, 10],
		"element": "cold", "cold_dur": [2.0, 0.2], "slow_pct": 40.0, "shape": "blizzard"},
		{"ice_bolt": 0.05, "ice_blast": 0.05, "glacial_spike": 0.05, "frozen_orb": 0.05})
	_def("frozen_orb", "冰封球", "sorceress", "cold", 30, ["blizzard"], "projectile", [20.0, 1.0],
		"释放缓慢飞行的冰封球，向四周射出冰刺，造成 {dmg_min}-{dmg_max} 点冰冷伤害并冻缓敌人 {cold_dur} 秒。",
		{"proj": "ice_orb", "speed": 300.0, "range": 420.0, "count": [1, 0], "spread": 0.0, "dmg_min": [20, 10],
		"dmg_max": [40, 18], "element": "cold", "cold_dur": [3.0, 0.3], "chill": 50.0, "shard": true,
		"shard_count": [8, 1], "shard_min": [8, 4], "shard_max": [16, 8], "shard_interval": 0.12},
		{"ice_bolt": 0.08, "ice_blast": 0.08, "glacial_spike": 0.08, "blizzard": 0.08})

	# ============================ NECROMANCER =============================
	_def("amplify_damage", "伤害加深", "necromancer", "curses", 1, [], "curse", [4.0, 0.25],
		"诅咒范围内敌人，使其受到的伤害提高 {dmg_taken_pct}%，持续 {duration} 秒。",
		{"radius": [360, 18], "duration": [12.0, 0.8], "dmg_taken_pct": [25, 3]})
	_def("weaken", "削弱", "necromancer", "curses", 1, [], "curse", [4.0, 0.25],
		"削弱敌人，使其造成的伤害降低 {enemy_dmg_pct}%，持续 {duration} 秒。",
		{"radius": [340, 18], "duration": [12.0, 0.8], "enemy_dmg_pct": [25, 2.5]})
	_def("iron_maiden", "钢铁处女", "necromancer", "curses", 12, ["amplify_damage"], "curse", [5.0, 0.3],
		"诅咒敌人，使其近战攻击时受到相当于造成伤害 {thorns_pct}% 的反噬，持续 {duration} 秒。",
		{"radius": [360, 18], "duration": [12.0, 0.8], "thorns_pct": [150, 30]})
	_def("life_tap", "生命吸取", "necromancer", "curses", 18, ["weaken"], "curse", [6.0, 0.3],
		"诅咒敌人，使攻击者每次命中恢复造成伤害 {life_leech_pct}% 的生命，持续 {duration} 秒。",
		{"radius": [360, 18], "duration": [12.0, 0.8], "life_leech_pct": [25, 2]})
	_def("decrepify", "衰老", "necromancer", "curses", 24, ["weaken", "life_tap"], "curse", [11.0, 0.6],
		"使敌人衰老：移动与攻击速度降低 {slow_pct}%，伤害降低 {enemy_dmg_pct}%，持续 {duration} 秒。",
		{"radius": [360, 18], "duration": [8.0, 0.6], "slow_pct": [35, 2], "enemy_dmg_pct": [25, 1.5],
		"dmg_taken_pct": [15, 2]})
	_def("lower_resist", "降低抵抗", "necromancer", "curses", 30, ["decrepify"], "curse", [12.0, 0.6],
		"降低范围内敌人的所有抗性 {res_reduce}%，持续 {duration} 秒。",
		{"radius": [360, 18], "duration": [12.0, 0.8], "res_reduce": [30, 3], "enemy_def_pct": [10, 1]})
	_def("raise_skeleton", "骷髅复生", "necromancer", "summoning", 1, [], "summon", [6.0, 0.5],
		"唤起骷髅战士为你作战（最多 {count} 个），生命 {hp}，持续 {duration} 秒。",
		{"kind": "skeleton", "max_count": [1, 0.34], "hp": [40, 12], "dmg_min": [3, 1.8], "dmg_max": [7, 2.5],
		"def": [30, 8], "ar": [40, 12], "duration": [90.0, 10.0], "speed": 148.0})
	_def("skeleton_mastery", "骷髅掌握", "necromancer", "summoning", 1, [], "passive", [0, 0],
		"被动：使骷髅的生命与伤害提高 {skeleton_mastery}%。", {"skeleton_mastery": [20, 10]})
	_def("clay_golem", "黏土石魔", "necromancer", "summoning", 6, ["raise_skeleton"], "summon", [15.0, 0.8],
		"召唤黏土石魔，攻击会冻缓敌人，生命 {hp}，持续 {duration} 秒。",
		{"kind": "golem", "max_count": 1, "hp": [220, 40], "dmg_min": [12, 5], "dmg_max": [24, 8], "def": [60, 15],
		"ar": [60, 12], "slow_pct": [20, 2], "duration": [90.0, 10.0], "speed": 125.0})
	_def("golem_mastery", "石魔掌握", "necromancer", "summoning", 12, ["clay_golem"], "passive", [0, 0],
		"被动：使石魔的生命与伤害提高 {golem_mastery}%。", {"golem_mastery": [20, 10]})
	_def("summon_resist", "召唤抵抗", "necromancer", "summoning", 12, ["raise_skeleton"], "passive", [0, 0],
		"被动：使所有召唤物的全抗性提高 {summon_resist}%。", {"summon_resist": [10, 4]})
	_def("revive", "重生", "necromancer", "summoning", 30, ["clay_golem", "summon_resist"], "summon", [25.0, 1.5],
		"唤醒附近的尸体作为亡灵战士（最多 {count} 个），生命 {hp}，持续 {duration} 秒。",
		{"kind": "revive", "max_count": [1, 0.34], "hp": [80, 20], "dmg_min": [8, 4], "dmg_max": [16, 6], "def": [40, 10],
		"ar": [50, 12], "duration": [120.0, 10.0], "speed": 135.0})
	_def("teeth", "牙齿", "necromancer", "poison_bone", 1, [], "projectile", [3.0, 0.2],
		"射出 {count} 枚牙齿，每枚造成 {dmg_min}-{dmg_max} 点魔法伤害。",
		{"proj": "tooth", "speed": 540.0, "range": 480.0, "count": [2, 1], "spread": 26.0, "dmg_min": [6, 3],
		"dmg_max": [12, 5], "element": "magic"}, {"bone_spear": 0.08, "bone_spirit": 0.08})
	_def("bone_armor", "白骨装甲", "necromancer", "poison_bone", 1, [], "buff", [7.0, 0.5],
		"以白骨环绕自身，吸收 {absorb} 点伤害并提高 {def_pct}% 防御，持续 {duration} 秒。",
		{"duration": [60.0, 6.0], "absorb": [20, 12], "def_pct": [20, 8]})
	_def("corpse_explosion", "尸体爆炸", "necromancer", "poison_bone", 6, ["teeth"], "corpse_explode", [10.0, 0.5],
		"引爆一具尸体，对 {radius} 范围内的敌人造成其最大生命 {pct_hp}% 的火焰伤害。",
		{"radius": [220, 14], "pct_hp": [60, 5], "dmg_min": [20, 6], "dmg_max": [40, 10], "element": "fire"})
	_def("bone_spear", "骨矛", "necromancer", "poison_bone", 12, ["teeth", "bone_armor"], "projectile", [7.0, 0.4],
		"射出锋利的骨矛，造成 {dmg_min}-{dmg_max} 点魔法伤害，有 {pierce}% 几率穿透敌人。",
		{"proj": "bone_spear", "speed": 620.0, "range": 580.0, "count": [1, 0], "spread": 0.0, "dmg_min": [18, 9],
		"dmg_max": [36, 15], "element": "magic", "pierce": [25, 5]}, {"bone_spirit": 0.08, "teeth": 0.08})
	_def("bone_spirit", "骨魂", "necromancer", "poison_bone", 18, ["bone_spear"], "projectile", [10.0, 0.6],
		"释放追踪敌人的骨魂，造成 {dmg_min}-{dmg_max} 点魔法伤害。",
		{"proj": "bone_spear", "speed": 380.0, "range": 760.0, "count": [1, 0], "spread": 0.0, "dmg_min": [28, 13],
		"dmg_max": [56, 22], "element": "magic", "homing": true, "tint": [0.7, 1.0, 0.9]}, {"bone_spear": 0.08, "teeth": 0.06})
	_def("poison_nova", "毒爆", "necromancer", "poison_bone", 24, ["corpse_explosion"], "nova", [15.0, 0.8],
		"向四周散播毒素，造成 {dmg_min}-{dmg_max} 点毒素伤害，持续 {poison_dur} 秒。",
		{"radius": [280, 16], "dmg_min": [14, 8], "dmg_max": [24, 10], "element": "poison", "poison_dur": [3.0, 0.2]})

	# ============================ PALADIN =================================
	_def("sacrifice", "牺牲", "paladin", "combat", 1, [], "melee", [3.0, 0.2],
		"消耗自身 {self_dmg_pct}% 生命，造成 {mult_pct}% 武器伤害。",
		{"mult": [1.6, 0.12], "ar_pct": [20, 10], "self_dmg_pct": [8, 0.5]})
	_def("zeal", "热诚", "paladin", "combat", 6, ["sacrifice"], "melee", [2.0, 0.15],
		"连续攻击 {hits} 次，每次造成 {mult_pct}% 武器伤害。",
		{"mult": [0.85, 0.05], "hits": [2, 0.25], "ar_pct": [20, 8], "max_hits": 6}, {"sacrifice": 0.06})
	_def("charge", "冲锋", "paladin", "combat", 12, ["zeal"], "charge", [5.0, 0.3],
		"冲向目标并猛撞，造成 {mult_pct}% 武器伤害并击退。",
		{"mult": [1.2, 0.08], "ar_pct": [30, 10], "max_range": 520.0}, {"might": 0.0})
	_def("vengeance", "复仇", "paladin", "combat", 18, ["charge"], "melee", [6.0, 0.4],
		"造成 {mult_pct}% 武器伤害，并附加相当于武器伤害 {add_pct}% 的火焰、冰冷与闪电伤害。",
		{"mult": [1.0, 0.05], "add_pct": [40, 8], "ar_pct": [30, 10], "element": "all3"})
	_def("blessed_hammer", "祝福之锤", "paladin", "combat", 18, ["sacrifice"], "projectile", [8.0, 0.4],
		"投出旋转的祝福之锤，造成 {dmg_min}-{dmg_max} 点魔法伤害并穿透敌人。",
		{"proj": "holy_bolt", "speed": 320.0, "range": 820.0, "count": [1, 0], "spread": 0.0, "dmg_min": [20, 10],
		"dmg_max": [40, 16], "element": "magic", "pierce": [99, 0], "spiral": true}, {"zeal": 0.0})
	_def("fist_of_heavens", "天堂之拳", "paladin", "combat", 30, ["blessed_hammer"], "beam", [14.0, 0.8],
		"召唤圣光轰击敌人，造成 {dmg_min}-{dmg_max} 点闪电伤害，并在目标处释放范围 {explode_radius} 的圣光新星。",
		{"range": [620, 0], "dmg_min": [40, 18], "dmg_max": [80, 30], "element": "lightning", "explode_radius": [170, 10.0],
		"bolt_min": [20, 10], "bolt_max": [40, 16]}, {"blessed_hammer": 0.08})
	_def("prayer", "祈祷", "paladin", "defensive", 1, [], "aura", [0, 0],
		"光环：每秒为范围内所有友军恢复 {heal} 点生命。", {"radius": [400, 25], "heal": [4, 1.5]})
	_def("resist_fire", "抗火", "paladin", "defensive", 1, [], "aura", [0, 0],
		"光环：范围内友军火焰抗性提高 {res_fire}%。", {"radius": [400, 25], "res_fire": [30, 12]})
	_def("defiance", "反抗", "paladin", "defensive", 6, ["prayer"], "aura", [0, 0],
		"光环：范围内友军防御提高 {def_pct}%。", {"radius": [400, 25], "def_pct": [50, 15]})
	_def("holy_shield", "神圣之盾", "paladin", "defensive", 12, ["defiance"], "buff", [12.0, 0.6],
		"以圣光强化盾牌，格挡率提高 {block}%，防御提高 {def_pct}%，持续 {duration} 秒。",
		{"duration": [60.0, 6.0], "block": [20, 3], "def_pct": [25, 12]})
	_def("resist_lightning", "抗电", "paladin", "defensive", 12, ["resist_fire"], "aura", [0, 0],
		"光环：范围内友军闪电抗性提高 {res_light}%。", {"radius": [400, 25], "res_light": [30, 12]})
	_def("salvation", "救赎", "paladin", "defensive", 24, ["resist_fire", "resist_lightning"], "aura", [0, 0],
		"光环：范围内友军所有抗性提高 {all_res}%。", {"radius": [400, 25], "all_res": [20, 8]})
	_def("might", "力量", "paladin", "offensive", 1, [], "aura", [0, 0],
		"光环：范围内友军造成的伤害提高 {dmg_pct}%。", {"radius": [400, 25], "dmg_pct": [20, 10]})
	_def("holy_fire", "圣火", "paladin", "offensive", 6, ["might"], "aura", [0, 0],
		"光环：攻击附加 {attack_min}-{attack_max} 点火焰伤害，并定期灼烧 {radius} 范围内的敌人。",
		{"radius": [300, 20], "element": "fire", "attack_min": [4, 2], "attack_max": [8, 4], "pulse_min": [4, 2],
		"pulse_max": [8, 4], "pulse_interval": 1.0}, {"resist_fire": 0.0})
	_def("holy_shock", "神圣冲击", "paladin", "offensive", 12, ["might"], "aura", [0, 0],
		"光环：攻击附加 {attack_min}-{attack_max} 点闪电伤害，并定期电击 {radius} 范围内的敌人。",
		{"radius": [300, 20], "element": "lightning", "attack_min": [6, 3], "attack_max": [12, 6], "pulse_min": [3, 1.5],
		"pulse_max": [6, 3], "pulse_interval": 1.0}, {"holy_fire": 0.08})
	_def("holy_freeze", "神圣冰冻", "paladin", "offensive", 18, ["holy_fire"], "aura", [0, 0],
		"光环：攻击附加 {attack_min}-{attack_max} 点冰冷伤害，并持续冻缓 {radius} 范围内的敌人 {slow_pct}%。",
		{"radius": [320, 20], "element": "cold", "attack_min": [6, 3], "attack_max": [12, 6], "pulse_min": [3, 1.5],
		"pulse_max": [6, 3], "pulse_interval": 1.0, "slow_pct": [30, 2]}, {"holy_shock": 0.08})
	_def("fanaticism", "狂热", "paladin", "offensive", 24, ["might", "holy_shock"], "aura", [0, 0],
		"光环：范围内友军伤害提高 {dmg_pct}%，命中提高 {ar_pct}%，攻击速度提高 {ias}%。",
		{"radius": [400, 25], "dmg_pct": [25, 12], "ar_pct": [25, 10], "ias": [14, 2]})
	_def("conviction", "信念", "paladin", "offensive", 30, ["fanaticism"], "aura", [0, 0],
		"光环：降低 {radius} 范围内敌人的所有抗性 {res_reduce}% 与防御 {enemy_def_pct}%。",
		{"radius": [400, 25], "res_reduce": [30, 5], "enemy_def_pct": [30, 8]})

	# ============================ BARBARIAN ===============================
	_def("bash", "重击", "barbarian", "combat", 1, [], "melee", [2.0, 0.12],
		"猛力一击，造成 {mult_pct}% 武器伤害并击退敌人。", {"mult": [1.15, 0.08], "ar_pct": [20, 10], "knockback": 1})
	_def("double_swing", "双手挥击", "barbarian", "combat", 1, [], "melee", [2.0, 0.12],
		"连续挥舞武器攻击 {hits} 次，每次造成 {mult_pct}% 武器伤害。", {"mult": [0.9, 0.06], "hits": [2, 0.0], "ar_pct": [15, 8]})
	_def("leap", "跳跃", "barbarian", "combat", 6, ["double_swing"], "leap", [6.0, 0.4],
		"跃向目标地点，落地时击退 {radius} 范围内的敌人。", {"radius": [160, 10], "max_range": [440, 20], "knockback": 1})
	_def("concentrate", "专心", "barbarian", "combat", 12, ["bash"], "melee", [3.0, 0.2],
		"专注的一击，造成 {mult_pct}% 武器伤害，并使防御提高 {def_pct}% 持续 8 秒。",
		{"mult": [1.3, 0.1], "ar_pct": [30, 12], "def_pct": [40, 12], "buff_duration": 8.0}, {"bash": 0.08})
	_def("whirlwind", "旋风斩", "barbarian", "combat", 24, ["concentrate"], "whirlwind", [4.0, 0.25],
		"化身旋风冲向目标，持续切割周围敌人，每次造成 {mult_pct}% 武器伤害。",
		{"radius": [100, 6], "mult": [0.8, 0.05], "duration": [1.4, 0.05], "tick": 0.18, "ar_pct": [20, 8]}, {"concentrate": 0.06})
	_def("berserk", "狂战士", "barbarian", "combat", 30, ["concentrate"], "melee", [4.0, 0.25],
		"狂怒一击，将 {magic_pct}% 物理伤害转化为魔法伤害，但攻击时自身防御归零。",
		{"mult": [1.5, 0.12], "magic_pct": [100, 10], "ar_pct": [30, 10], "def_zero": 1})
	_def("sword_mastery", "剑掌握", "barbarian", "masteries", 1, [], "passive", [0, 0],
		"被动：使用剑时伤害与命中提高 {mastery_pct}%。", {"mastery_cls": "sword", "mastery_pct": [10, 5]})
	_def("axe_mastery", "斧掌握", "barbarian", "masteries", 1, [], "passive", [0, 0],
		"被动：使用斧时伤害与命中提高 {mastery_pct}%。", {"mastery_cls": "axe", "mastery_pct": [10, 5]})
	_def("mace_mastery", "锤掌握", "barbarian", "masteries", 1, [], "passive", [0, 0],
		"被动：使用锤类武器时伤害与命中提高 {mastery_pct}%。", {"mastery_cls": "mace", "mastery_pct": [10, 5]})
	_def("iron_skin", "铁布衫", "barbarian", "masteries", 1, [], "passive", [0, 0],
		"被动：防御提高 {def_pct}%。", {"def_pct": [30, 10]})
	_def("increased_stamina", "增强耐力", "barbarian", "masteries", 1, [], "passive", [0, 0],
		"被动：耐力上限提高 {stamina_pct}%。", {"stamina_pct": [25, 8]})
	_def("increased_speed", "加速", "barbarian", "masteries", 6, ["increased_stamina"], "passive", [0, 0],
		"被动：移动速度提高 {speed_pct}%。", {"speed_pct": [10, 3]})
	_def("howl", "狂嗥", "barbarian", "warcries", 1, [], "fear", [4.0, 0.25],
		"发出狂嗥，使 {radius} 范围内的敌人恐惧逃跑 {duration} 秒。", {"radius": [260, 14], "duration": [4.0, 0.3]})
	_def("find_potion", "寻找药剂", "barbarian", "warcries", 1, [], "passive", [0, 0],
		"被动：击杀敌人时有 {find_potion}% 几率找到治疗或法力药剂。", {"find_potion": [30, 4]})
	_def("shout", "大叫", "barbarian", "warcries", 6, ["howl"], "buff", [7.0, 0.4],
		"发出战吼，使范围内友军防御提高 {def_pct}%，持续 {duration} 秒。",
		{"duration": [30.0, 4.0], "def_pct": [50, 15], "radius": [400, 20]})
	_def("battle_cry", "战场之吼", "barbarian", "warcries", 12, ["howl"], "curse", [7.0, 0.4],
		"震慑范围内的敌人，使其伤害与防御降低 {enemy_dmg_pct}%，持续 {duration} 秒。",
		{"radius": [320, 18], "duration": [12.0, 0.8], "enemy_dmg_pct": [25, 2], "enemy_def_pct": [25, 2]}, {"howl": 0.06})
	_def("battle_orders", "战斗指挥", "barbarian", "warcries", 18, ["shout"], "buff", [10.0, 0.6],
		"鼓舞范围内友军，使其生命与法力上限提高 {life_pct}%，持续 {duration} 秒。",
		{"duration": [30.0, 5.0], "life_pct": [30, 8], "mana_pct": [30, 8], "radius": [400, 20]})
	_def("war_cry", "战嚎", "barbarian", "warcries", 24, ["battle_cry"], "nova", [9.0, 0.5],
		"发出毁灭性的战嚎，对 {radius} 范围内的敌人造成 {dmg_min}-{dmg_max} 点伤害并使其昏迷 {stun} 秒。",
		{"radius": [220, 14], "dmg_min": [8, 4], "dmg_max": [16, 6], "element": "magic", "stun": [1.0, 0.1]}, {"battle_cry": 0.06})

# ---------------------------------------------------------------------------
# value helpers
# ---------------------------------------------------------------------------
static func raw_values(skill_id: String, lvl: int, skill_levels: Dictionary = {}) -> Dictionary:
	var sk: Dictionary = SKILLS.get(skill_id, {})
	var out: Dictionary = {}
	if sk.is_empty():
		return out
	lvl = max(1, lvl)
	var syn_bonus := 0.0
	var syn: Dictionary = sk.get("syn", {})
	for sid in syn:
		syn_bonus += float(syn[sid]) * float(skill_levels.get(sid, 0))
	var syn_keys := ["dmg_min", "dmg_max", "add_min", "add_max", "aoe_min", "aoe_max", "pulse_min", "pulse_max",
		"attack_min", "attack_max", "shard_min", "shard_max", "burn_min", "burn_max", "bolt_min", "bolt_max"]
	for k in sk["params"]:
		var v = sk["params"][k]
		if v is Array:
			out[k] = float(v[0]) + float(v[1]) * float(lvl - 1)
		elif v is bool:
			out[k] = v
		else:
			out[k] = v
	for k in syn_keys:
		if out.has(k):
			out[k] = out[k] * (1.0 + syn_bonus)
	# derived
	if out.has("mult"):
		out["mult_pct"] = round(out["mult"] * 100.0)
	if out.has("count"):
		out["count"] = int(round(out["count"]))
	if out.has("hits"):
		out["hits"] = int(round(out["hits"]))
	if out.has("max_count"):
		out["count"] = int(round(out["max_count"]))
	if out.has("pierce") and not out.has("proj") and not out.has("range"):
		out["pierce"] = int(round(out["pierce"]))
	if sk["mana"] is Array:
		out["mana"] = float(sk["mana"][0]) + float(sk["mana"][1]) * float(lvl - 1)
	else:
		out["mana"] = float(sk["mana"])
	if out.has("pct_hp") and out.has("radius"):
		pass
	if out.has("pierce") and sk["type"] == "projectile":
		out["pierce"] = int(round(out["pierce"])) if sk.get("params", {}).get("pierce") is Array else out["pierce"]
	if out.has("duration") and not out.has("dur"):
		out["dur"] = out["duration"]
	if out.has("radius"):
		out["radius"] = int(round(out["radius"]))
	out["_syn_bonus"] = syn_bonus
	return out

static func mana_cost(skill_id: String, lvl: int) -> float:
	var sk: Dictionary = SKILLS.get(skill_id, {})
	if sk.is_empty():
		return 0.0
	lvl = max(1, lvl)
	if sk["mana"] is Array:
		return float(sk["mana"][0]) + float(sk["mana"][1]) * float(lvl - 1)
	return 0.0

static func _fmt_num(v) -> String:
	if v is bool:
		return "是" if v else "否"
	if v is int:
		return str(v)
	if v is float:
		if abs(v - round(v)) < 0.05:
			return str(int(round(v)))
		return "%.1f" % v
	return str(v)

static func describe(skill_id: String, lvl: int, skill_levels: Dictionary = {}) -> String:
	var sk: Dictionary = SKILLS.get(skill_id, {})
	if sk.is_empty():
		return ""
	var vals := raw_values(skill_id, max(1, lvl), skill_levels)
	var text: String = sk["desc"]
	# replace {key} tokens
	var start := text.find("{")
	while start >= 0:
		var end := text.find("}", start)
		if end < 0:
			break
		var key := text.substr(start + 1, end - start - 1)
		var rep := "?"
		if vals.has(key):
			rep = _fmt_num(vals[key])
		text = text.substr(0, start) + rep + text.substr(end + 1)
		start = text.find("{", start)
	return text

static func fmt_num(v) -> String:
	return _fmt_num(v)
