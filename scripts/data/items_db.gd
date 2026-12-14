class_name ItemsDB
## Item bases, affixes, uniques and sets.

const BASES := {
	# ---------------- weapons ----------------
	"hand_axe": {"name": "手斧", "icon": "axe_hand", "kind": "weapon", "cls": "axe", "w": 1, "h": 3, "lvl": 1, "str": 0, "dmg": [4, 11], "speed": 1.0, "value": 150},
	"axe": {"name": "战斧", "icon": "axe_war", "kind": "weapon", "cls": "axe", "w": 1, "h": 3, "lvl": 6, "str": 35, "dmg": [8, 20], "speed": 1.02, "value": 400},
	"double_axe": {"name": "双刃斧", "icon": "axe_double", "kind": "weapon", "cls": "axe", "w": 1, "h": 3, "lvl": 12, "str": 50, "dmg": [11, 26], "speed": 1.05, "value": 800},
	"great_axe": {"name": "巨斧", "icon": "axe_great", "kind": "weapon", "cls": "axe", "w": 2, "h": 3, "lvl": 18, "str": 70, "dmg": [16, 40], "speed": 1.2, "two": true, "value": 1600},
	"club": {"name": "木棒", "icon": "mace_club", "kind": "weapon", "cls": "mace", "w": 1, "h": 3, "lvl": 1, "str": 0, "dmg": [1, 6], "speed": 0.92, "value": 60},
	"spiked_club": {"name": "狼牙棒", "icon": "mace_spiked", "kind": "weapon", "cls": "mace", "w": 1, "h": 3, "lvl": 3, "str": 20, "dmg": [5, 13], "speed": 0.98, "value": 220},
	"morning_star": {"name": "晨星锤", "icon": "mace_morningstar", "kind": "weapon", "cls": "mace", "w": 1, "h": 3, "lvl": 8, "str": 40, "dmg": [8, 18], "speed": 1.05, "value": 500},
	"war_hammer": {"name": "战锤", "icon": "mace_war", "kind": "weapon", "cls": "mace", "w": 1, "h": 3, "lvl": 12, "str": 55, "dmg": [11, 25], "speed": 1.15, "value": 900},
	"maul": {"name": "巨锤", "icon": "mace_maul", "kind": "weapon", "cls": "mace", "w": 2, "h": 3, "lvl": 16, "str": 80, "dmg": [16, 38], "speed": 1.3, "two": true, "value": 1500},
	"short_sword": {"name": "短剑", "icon": "sword_short", "kind": "weapon", "cls": "sword", "w": 1, "h": 2, "lvl": 1, "str": 0, "dmg": [2, 7], "speed": 0.9, "value": 90},
	"scimitar": {"name": "弯刀", "icon": "sword_scimitar", "kind": "weapon", "cls": "sword", "w": 1, "h": 3, "lvl": 5, "str": 0, "dex": 20, "dmg": [4, 11], "speed": 0.88, "value": 300},
	"long_sword": {"name": "长剑", "icon": "sword_long", "kind": "weapon", "cls": "sword", "w": 1, "h": 3, "lvl": 4, "str": 20, "dmg": [6, 14], "speed": 0.96, "value": 260},
	"broad_sword": {"name": "阔剑", "icon": "sword_broad", "kind": "weapon", "cls": "sword", "w": 1, "h": 3, "lvl": 9, "str": 40, "dmg": [9, 19], "speed": 1.02, "value": 600},
	"claymore": {"name": "双刃大剑", "icon": "sword_claymore", "kind": "weapon", "cls": "sword", "w": 2, "h": 3, "lvl": 14, "str": 60, "dmg": [14, 32], "speed": 1.15, "two": true, "value": 1200},
	"great_sword": {"name": "巨剑", "icon": "sword_great", "kind": "weapon", "cls": "sword", "w": 2, "h": 3, "lvl": 20, "str": 80, "dmg": [18, 42], "speed": 1.22, "two": true, "value": 2000},
	"dagger": {"name": "匕首", "icon": "dagger", "kind": "weapon", "cls": "dagger", "w": 1, "h": 2, "lvl": 1, "str": 0, "dmg": [1, 4], "speed": 0.78, "value": 40},
	"dirk": {"name": "短剑匕首", "icon": "dagger_dirk", "kind": "weapon", "cls": "dagger", "w": 1, "h": 2, "lvl": 4, "str": 0, "dmg": [3, 9], "speed": 0.8, "value": 180},
	"kris": {"name": "波刃短剑", "icon": "dagger_kris", "kind": "weapon", "cls": "dagger", "w": 1, "h": 2, "lvl": 10, "str": 0, "dmg": [6, 15], "speed": 0.82, "value": 520},
	"short_bow": {"name": "短弓", "icon": "bow_short", "kind": "weapon", "cls": "bow", "w": 2, "h": 3, "lvl": 1, "str": 0, "dex": 0, "dmg": [3, 8], "speed": 0.95, "two": true, "value": 100, "ranged": true},
	"hunter_bow": {"name": "猎弓", "icon": "bow_hunter", "kind": "weapon", "cls": "bow", "w": 2, "h": 3, "lvl": 5, "str": 0, "dex": 25, "dmg": [6, 15], "speed": 1.0, "two": true, "value": 300, "ranged": true},
	"long_bow": {"name": "长弓", "icon": "bow_long", "kind": "weapon", "cls": "bow", "w": 2, "h": 3, "lvl": 10, "str": 0, "dex": 40, "dmg": [9, 22], "speed": 1.05, "two": true, "value": 700, "ranged": true},
	"composite_bow": {"name": "合成弓", "icon": "bow_composite", "kind": "weapon", "cls": "bow", "w": 2, "h": 3, "lvl": 16, "str": 0, "dex": 60, "dmg": [12, 29], "speed": 1.08, "two": true, "value": 1400, "ranged": true},
	"light_xbow": {"name": "轻弩", "icon": "xbow_light", "kind": "weapon", "cls": "xbow", "w": 2, "h": 3, "lvl": 6, "str": 25, "dex": 20, "dmg": [8, 18], "speed": 1.2, "two": true, "value": 420, "ranged": true},
	"heavy_xbow": {"name": "重弩", "icon": "xbow_heavy", "kind": "weapon", "cls": "xbow", "w": 2, "h": 3, "lvl": 14, "str": 50, "dex": 40, "dmg": [14, 33], "speed": 1.35, "two": true, "value": 1200, "ranged": true},
	"javelin": {"name": "标枪", "icon": "javelin", "kind": "weapon", "cls": "javelin", "w": 1, "h": 3, "lvl": 1, "str": 0, "dmg": [4, 10], "speed": 0.95, "value": 110},
	"spear": {"name": "长矛", "icon": "spear", "kind": "weapon", "cls": "spear", "w": 1, "h": 3, "lvl": 6, "str": 30, "dex": 20, "dmg": [8, 21], "speed": 1.12, "value": 420},
	"pilum": {"name": "重标枪", "icon": "pilum", "kind": "weapon", "cls": "javelin", "w": 1, "h": 3, "lvl": 12, "str": 45, "dmg": [11, 27], "speed": 1.1, "value": 900},
	"short_staff": {"name": "短杖", "icon": "staff_short", "kind": "weapon", "cls": "staff", "w": 1, "h": 4, "lvl": 1, "str": 0, "dmg": [3, 8], "speed": 1.05, "two": true, "value": 100, "base_mods": {"mana": 5}},
	"long_staff": {"name": "长杖", "icon": "staff_long", "kind": "weapon", "cls": "staff", "w": 1, "h": 4, "lvl": 5, "str": 0, "dmg": [5, 12], "speed": 1.08, "two": true, "value": 300, "base_mods": {"mana": 10}},
	"gnarled_staff": {"name": "瘤节法杖", "icon": "staff_gnarled", "kind": "weapon", "cls": "staff", "w": 1, "h": 4, "lvl": 10, "str": 0, "dmg": [8, 18], "speed": 1.1, "two": true, "value": 700, "base_mods": {"mana": 15}},
	"battle_staff": {"name": "战斗法杖", "icon": "staff_battle", "kind": "weapon", "cls": "staff", "w": 1, "h": 4, "lvl": 15, "str": 0, "dmg": [12, 25], "speed": 1.12, "two": true, "value": 1300, "base_mods": {"mana": 20}},
	"wand": {"name": "法杖", "icon": "wand", "kind": "weapon", "cls": "wand", "w": 1, "h": 2, "lvl": 1, "str": 0, "dmg": [2, 5], "speed": 0.95, "value": 80, "base_mods": {"mana": 5}},
	"grim_wand": {"name": "阴森魔杖", "icon": "wand_grim", "kind": "weapon", "cls": "wand", "w": 1, "h": 2, "lvl": 6, "str": 0, "dmg": [4, 9], "speed": 0.95, "value": 360, "base_mods": {"mana": 10}},
	"dragon_wand": {"name": "龙纹魔杖", "icon": "wand_dragon", "kind": "weapon", "cls": "wand", "w": 1, "h": 2, "lvl": 12, "str": 0, "dmg": [6, 13], "speed": 0.95, "value": 900, "base_mods": {"mana": 15}},
	# ---------------- armor ----------------
	"quilted_armor": {"name": "绗缝甲", "icon": "armor_quilted", "kind": "armor", "w": 2, "h": 3, "lvl": 1, "def": [4, 8], "value": 120},
	"leather_armor": {"name": "皮甲", "icon": "armor_leather", "kind": "armor", "w": 2, "h": 3, "lvl": 3, "def": [9, 16], "value": 200},
	"hard_leather": {"name": "硬皮甲", "icon": "armor_hard_leather", "kind": "armor", "w": 2, "h": 3, "lvl": 6, "def": [16, 26], "value": 380},
	"ring_mail": {"name": "锁环甲", "icon": "armor_ring", "kind": "armor", "w": 2, "h": 3, "lvl": 11, "def": [25, 38], "value": 750},
	"chain_mail": {"name": "锁子甲", "icon": "armor_chain", "kind": "armor", "w": 2, "h": 3, "lvl": 13, "def": [36, 50], "value": 1000},
	"scale_mail": {"name": "鳞甲", "icon": "armor_scale", "kind": "armor", "w": 2, "h": 3, "lvl": 15, "def": [44, 60], "value": 1300},
	"splint_mail": {"name": "板条甲", "icon": "armor_splint", "kind": "armor", "w": 2, "h": 3, "lvl": 18, "def": [55, 72], "value": 1700},
	"plate_mail": {"name": "板甲", "icon": "armor_plate", "kind": "armor", "w": 2, "h": 3, "lvl": 22, "def": [70, 90], "value": 2300},
	"light_plate": {"name": "轻型板甲", "icon": "armor_light_plate", "kind": "armor", "w": 2, "h": 3, "lvl": 25, "def": [80, 100], "value": 2900},
	"robe_cloth": {"name": "布甲", "icon": "robe_cloth", "kind": "armor", "w": 2, "h": 3, "lvl": 1, "def": [2, 5], "value": 60},
	# ---------------- helms ----------------
	"cap": {"name": "皮帽", "icon": "helm_cap", "kind": "helm", "w": 2, "h": 2, "lvl": 1, "def": [2, 4], "value": 60},
	"skull_cap": {"name": "骷髅帽", "icon": "helm_skullcap", "kind": "helm", "w": 2, "h": 2, "lvl": 3, "def": [5, 9], "value": 140},
	"helm": {"name": "头盔", "icon": "helm_helm", "kind": "helm", "w": 2, "h": 2, "lvl": 6, "def": [10, 16], "value": 320},
	"mask": {"name": "面具", "icon": "helm_mask", "kind": "helm", "w": 2, "h": 2, "lvl": 10, "def": [14, 22], "value": 620},
	"great_helm": {"name": "巨盔", "icon": "helm_great", "kind": "helm", "w": 2, "h": 2, "lvl": 15, "def": [24, 36], "value": 1200},
	"crown": {"name": "王冠", "icon": "helm_crown", "kind": "helm", "w": 2, "h": 2, "lvl": 20, "def": [30, 45], "value": 2000},
	# ---------------- shields ----------------
	"buckler": {"name": "小圆盾", "icon": "shield_buckler", "kind": "shield", "w": 2, "h": 2, "lvl": 1, "def": [3, 6], "block": 15, "value": 80},
	"small_shield": {"name": "圆盾", "icon": "shield_small", "kind": "shield", "w": 2, "h": 2, "lvl": 3, "def": [5, 9], "block": 20, "value": 160},
	"large_shield": {"name": "鸢盾", "icon": "shield_large", "kind": "shield", "w": 2, "h": 2, "lvl": 6, "def": [9, 15], "block": 25, "value": 330},
	"kite_shield": {"name": "风筝盾", "icon": "shield_kite", "kind": "shield", "w": 2, "h": 2, "lvl": 10, "def": [14, 22], "block": 30, "str": 40, "value": 700},
	"tower_shield": {"name": "塔盾", "icon": "shield_tower", "kind": "shield", "w": 2, "h": 2, "lvl": 16, "def": [22, 32], "block": 35, "str": 60, "value": 1500},
	# ---------------- gloves / boots / belts ----------------
	"leather_gloves": {"name": "皮手套", "icon": "gloves_leather", "kind": "gloves", "w": 2, "h": 2, "lvl": 1, "def": [1, 3], "value": 60},
	"heavy_gloves": {"name": "重型手套", "icon": "gloves_heavy", "kind": "gloves", "w": 2, "h": 2, "lvl": 4, "def": [4, 8], "value": 180},
	"chain_gloves": {"name": "锁甲手套", "icon": "gloves_chain", "kind": "gloves", "w": 2, "h": 2, "lvl": 10, "def": [7, 12], "value": 520},
	"gauntlets": {"name": "护手", "icon": "gloves_gauntlets", "kind": "gloves", "w": 2, "h": 2, "lvl": 15, "def": [10, 18], "value": 1000},
	"leather_boots": {"name": "皮靴", "icon": "boots_leather", "kind": "boots", "w": 2, "h": 2, "lvl": 1, "def": [1, 3], "value": 60, "base_mods": {"frw": 5}},
	"heavy_boots": {"name": "重型靴", "icon": "boots_heavy", "kind": "boots", "w": 2, "h": 2, "lvl": 4, "def": [4, 8], "value": 180, "base_mods": {"frw": 5}},
	"chain_boots": {"name": "锁甲靴", "icon": "boots_chain", "kind": "boots", "w": 2, "h": 2, "lvl": 10, "def": [7, 12], "value": 520, "base_mods": {"frw": 5}},
	"greaves": {"name": "胫甲", "icon": "boots_greaves", "kind": "boots", "w": 2, "h": 2, "lvl": 15, "def": [10, 18], "value": 1000, "base_mods": {"frw": 5}},
	"sash": {"name": "腰带", "icon": "belt_sash", "kind": "belt", "w": 2, "h": 1, "lvl": 1, "def": [1, 3], "value": 60},
	"light_belt": {"name": "轻腰带", "icon": "belt_light", "kind": "belt", "w": 2, "h": 1, "lvl": 3, "def": [3, 6], "value": 140},
	"heavy_belt": {"name": "重腰带", "icon": "belt_heavy", "kind": "belt", "w": 2, "h": 1, "lvl": 8, "def": [5, 9], "value": 400},
	"plated_belt": {"name": "板甲腰带", "icon": "belt_plated", "kind": "belt", "w": 2, "h": 1, "lvl": 13, "def": [8, 14], "value": 900},
	# ---------------- jewelry ----------------
	"ring": {"name": "戒指", "icon": "ring_silver", "kind": "ring", "w": 1, "h": 1, "lvl": 1, "value": 300},
	"amulet": {"name": "护身符", "icon": "amulet_1", "kind": "amulet", "w": 1, "h": 1, "lvl": 5, "value": 500},
	# ---------------- consumables ----------------
	"potion_minor_heal": {"name": "初级治疗药剂", "icon": "potion_minor_heal", "kind": "potion", "w": 1, "h": 1, "lvl": 1, "value": 30, "effect": "heal", "amount": 30},
	"potion_light_heal": {"name": "轻型治疗药剂", "icon": "potion_light_heal", "kind": "potion", "w": 1, "h": 1, "lvl": 1, "value": 50, "effect": "heal", "amount": 60},
	"potion_heal": {"name": "治疗药剂", "icon": "potion_heal", "kind": "potion", "w": 1, "h": 1, "lvl": 5, "value": 80, "effect": "heal", "amount": 120},
	"potion_greater_heal": {"name": "强效治疗药剂", "icon": "potion_greater_heal", "kind": "potion", "w": 1, "h": 1, "lvl": 12, "value": 150, "effect": "heal", "amount": 220},
	"potion_super_heal": {"name": "超级治疗药剂", "icon": "potion_super_heal", "kind": "potion", "w": 1, "h": 1, "lvl": 20, "value": 250, "effect": "heal", "amount": 400},
	"potion_minor_mana": {"name": "初级法力药剂", "icon": "potion_minor_mana", "kind": "potion", "w": 1, "h": 1, "lvl": 1, "value": 30, "effect": "mana", "amount": 20},
	"potion_light_mana": {"name": "轻型法力药剂", "icon": "potion_light_mana", "kind": "potion", "w": 1, "h": 1, "lvl": 1, "value": 50, "effect": "mana", "amount": 40},
	"potion_mana": {"name": "法力药剂", "icon": "potion_mana", "kind": "potion", "w": 1, "h": 1, "lvl": 5, "value": 80, "effect": "mana", "amount": 80},
	"potion_greater_mana": {"name": "强效法力药剂", "icon": "potion_greater_mana", "kind": "potion", "w": 1, "h": 1, "lvl": 12, "value": 150, "effect": "mana", "amount": 150},
	"potion_super_mana": {"name": "超级法力药剂", "icon": "potion_super_mana", "kind": "potion", "w": 1, "h": 1, "lvl": 20, "value": 250, "effect": "mana", "amount": 300},
	"potion_rejuv": {"name": "回复药剂", "icon": "potion_rejuv", "kind": "potion", "w": 1, "h": 1, "lvl": 1, "value": 200, "effect": "rejuv", "amount": 35},
	"potion_full_rejuv": {"name": "全回复药剂", "icon": "potion_full_rejuv", "kind": "potion", "w": 1, "h": 1, "lvl": 1, "value": 500, "effect": "full_rejuv", "amount": 100},
	"potion_antidote": {"name": "解毒药剂", "icon": "potion_antidote", "kind": "potion", "w": 1, "h": 1, "lvl": 1, "value": 40, "effect": "antidote", "amount": 0},
	"potion_thawing": {"name": "解冻药剂", "icon": "potion_thawing", "kind": "potion", "w": 1, "h": 1, "lvl": 1, "value": 40, "effect": "thawing", "amount": 0},
	"potion_stamina": {"name": "耐力药剂", "icon": "potion_stamina", "kind": "potion", "w": 1, "h": 1, "lvl": 1, "value": 40, "effect": "stamina", "amount": 0},
	"scroll_tp": {"name": "城镇传送之书页", "icon": "scroll_tp", "kind": "scroll", "w": 1, "h": 1, "lvl": 1, "value": 80, "effect": "town_portal", "stack": 20},
	"scroll_id": {"name": "鉴定之书页", "icon": "scroll_id", "kind": "scroll", "w": 1, "h": 1, "lvl": 1, "value": 80, "effect": "identify", "stack": 20},
	"tome_tp": {"name": "城镇传送之书", "icon": "tome_tp", "kind": "tome", "w": 1, "h": 2, "lvl": 1, "value": 400, "effect": "town_portal", "qty": 20},
	"tome_id": {"name": "鉴定之书", "icon": "tome_id", "kind": "tome", "w": 1, "h": 2, "lvl": 1, "value": 400, "effect": "identify", "qty": 20},
}

# affix: kind: prefix/suffix; stat/value ranges; lvl: required item level; groups avoid duplicates
const AFFIXES := [
	{"en": "Jagged", "name": "锯齿的", "type": "prefix", "stat": "dmg_max", "min": 1, "max": 4, "lvl": 1, "kinds": ["weapon"], "group": "maxdmg"},
	{"en": "Sharp", "name": "锋利的", "type": "prefix", "stat": "ar", "min": 10, "max": 20, "lvl": 1, "kinds": ["weapon"], "group": "ar"},
	{"en": "Bronze", "name": "青铜的", "type": "prefix", "stat": "ar", "min": 6, "max": 12, "lvl": 1, "kinds": ["weapon", "ring", "amulet", "gloves"], "group": "ar"},
	{"en": "Strong", "name": "强壮的", "type": "prefix", "stat": "str", "min": 1, "max": 3, "lvl": 1, "kinds": ["weapon", "armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"], "group": "str"},
	{"en": "Sturdy", "name": "坚固的", "type": "prefix", "stat": "def_pct", "min": 10, "max": 30, "lvl": 1, "kinds": ["armor", "helm", "shield", "gloves", "boots", "belt"], "group": "defpct"},
	{"en": "Stout", "name": "结实的", "type": "prefix", "stat": "def", "min": 3, "max": 9, "lvl": 1, "kinds": ["armor", "helm", "shield", "gloves", "boots", "belt"], "group": "def"},
	{"en": "Savage", "name": "野蛮的", "type": "prefix", "stat": "ed", "min": 30, "max": 60, "lvl": 5, "kinds": ["weapon"], "group": "ed"},
	{"en": "Fortified", "name": "强化的", "type": "prefix", "stat": "def_pct", "min": 25, "max": 50, "lvl": 8, "kinds": ["armor", "helm", "shield"], "group": "defpct"},
	{"en": "Merciless", "name": "无情的", "type": "prefix", "stat": "ed", "min": 60, "max": 110, "lvl": 12, "kinds": ["weapon"], "group": "ed"},
	{"en": "Vicious", "name": "恶毒的", "type": "prefix", "stat": "dmg_max", "min": 6, "max": 14, "lvl": 8, "kinds": ["weapon"], "group": "maxdmg"},
	{"en": "Cruel", "name": "残忍的", "type": "prefix", "stat": "ed", "min": 120, "max": 200, "lvl": 20, "kinds": ["weapon"], "group": "ed"},
	{"en": "Fiery", "name": "炽热的", "type": "prefix", "stat": "fire_max", "min": 2, "max": 6, "lvl": 3, "kinds": ["weapon"], "group": "fire", "extra": {"stat": "fire_min", "ratio": 0.4}},
	{"en": "Frozen", "name": "冰冷的", "type": "prefix", "stat": "cold_max", "min": 2, "max": 7, "lvl": 5, "kinds": ["weapon"], "group": "cold", "extra": {"stat": "cold_min", "ratio": 0.4}},
	{"en": "Static", "name": "静电的", "type": "prefix", "stat": "light_max", "min": 2, "max": 10, "lvl": 4, "kinds": ["weapon"], "group": "light", "extra": {"stat": "light_min", "ratio": 0.4}},
	{"en": "Toxic", "name": "剧毒的", "type": "prefix", "stat": "poison_max", "min": 6, "max": 18, "lvl": 5, "kinds": ["weapon"], "group": "poison", "extra": {"stat": "poison_min", "ratio": 0.4}},
	{"en": "Lucky", "name": "幸运的", "type": "prefix", "stat": "mf", "min": 5, "max": 15, "lvl": 2, "kinds": ["armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"], "group": "mf"},
	{"en": "Greedy", "name": "贪婪的", "type": "prefix", "stat": "gf", "min": 20, "max": 50, "lvl": 2, "kinds": ["armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"], "group": "gf"},
	{"en": "Healthful", "name": "健康的", "type": "prefix", "stat": "life", "min": 5, "max": 15, "lvl": 2, "kinds": ["armor", "helm", "shield", "belt", "ring", "amulet"], "group": "life"},
	{"en": "Vital", "name": "活力的", "type": "prefix", "stat": "life", "min": 15, "max": 35, "lvl": 9, "kinds": ["armor", "helm", "shield", "belt", "ring", "amulet"], "group": "life"},
	{"en": "Cobalt", "name": "钴蓝的", "type": "prefix", "stat": "mana", "min": 10, "max": 25, "lvl": 2, "kinds": ["armor", "helm", "shield", "ring", "amulet"], "group": "mana"},
	{"en": "Azure", "name": "天蓝的", "type": "prefix", "stat": "mana", "min": 25, "max": 50, "lvl": 9, "kinds": ["armor", "helm", "shield", "ring", "amulet"], "group": "mana"},
	{"en": "Ruby", "name": "红宝石的", "type": "prefix", "stat": "res_fire", "min": 8, "max": 16, "lvl": 4, "kinds": ["armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"], "group": "res"},
	{"en": "Sapphire", "name": "蓝宝石的", "type": "prefix", "stat": "res_cold", "min": 8, "max": 16, "lvl": 4, "kinds": ["armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"], "group": "res"},
	{"en": "Amber", "name": "琥珀的", "type": "prefix", "stat": "res_light", "min": 8, "max": 16, "lvl": 4, "kinds": ["armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"], "group": "res"},
	{"en": "Emerald", "name": "翡翠的", "type": "prefix", "stat": "res_poison", "min": 8, "max": 16, "lvl": 4, "kinds": ["armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"], "group": "res"},
	{"en": "Shimmering", "name": "微光的", "type": "prefix", "stat": "all_res", "min": 5, "max": 12, "lvl": 8, "kinds": ["armor", "helm", "shield", "ring", "amulet"], "group": "resall"},
	{"en": "of the Fox", "name": "之狐", "type": "suffix", "stat": "dex", "min": 1, "max": 3, "lvl": 1, "kinds": ["weapon", "armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"], "group": "dex"},
	{"en": "of Strength", "name": "之力", "type": "suffix", "stat": "str", "min": 1, "max": 3, "lvl": 1, "kinds": ["weapon", "armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"], "group": "str"},
	{"en": "of the Jackal", "name": "之豺狼", "type": "suffix", "stat": "life", "min": 1, "max": 5, "lvl": 1, "kinds": ["armor", "helm", "shield", "belt", "ring", "amulet", "weapon"], "group": "life"},
	{"en": "of the Apprentice", "name": "之学徒", "type": "suffix", "stat": "fcr", "min": 10, "max": 20, "lvl": 4, "kinds": ["armor", "helm", "shield", "ring", "amulet", "gloves"], "group": "fcr"},
	{"en": "of the Magus", "name": "之魔导", "type": "suffix", "stat": "fcr", "min": 20, "max": 30, "lvl": 14, "kinds": ["ring", "amulet", "armor", "helm"], "group": "fcr"},
	{"en": "of Measure", "name": "之精准", "type": "suffix", "stat": "ar", "min": 10, "max": 25, "lvl": 3, "kinds": ["weapon", "gloves", "ring", "amulet"], "group": "ar"},
	{"en": "of Performance", "name": "之技艺", "type": "suffix", "stat": "dmg_max", "min": 3, "max": 9, "lvl": 5, "kinds": ["weapon"], "group": "maxdmg"},
	{"en": "of Slaying", "name": "之杀戮", "type": "suffix", "stat": "dmg_max", "min": 8, "max": 18, "lvl": 12, "kinds": ["weapon"], "group": "maxdmg"},
	{"en": "of Speed", "name": "之速度", "type": "suffix", "stat": "ias", "min": 10, "max": 20, "lvl": 6, "kinds": ["weapon"], "group": "ias"},
	{"en": "of Haste", "name": "之迅捷", "type": "suffix", "stat": "ias", "min": 20, "max": 35, "lvl": 14, "kinds": ["weapon"], "group": "ias"},
	{"en": "of Defense", "name": "之防御", "type": "suffix", "stat": "def", "min": 8, "max": 20, "lvl": 3, "kinds": ["armor", "helm", "shield", "gloves", "boots", "belt"], "group": "def"},
	{"en": "of the Leech", "name": "之吸血", "type": "suffix", "stat": "life_leech", "min": 3, "max": 6, "lvl": 7, "kinds": ["weapon"], "group": "leech"},
	{"en": "of the Locust", "name": "之蝗虫", "type": "suffix", "stat": "life_leech", "min": 5, "max": 9, "lvl": 15, "kinds": ["weapon"], "group": "leech"},
	{"en": "of the Bat", "name": "之蝙蝠", "type": "suffix", "stat": "mana_leech", "min": 3, "max": 7, "lvl": 7, "kinds": ["weapon"], "group": "manaleech"},
	{"en": "of Regeneration", "name": "之再生", "type": "suffix", "stat": "life_regen", "min": 1, "max": 4, "lvl": 3, "kinds": ["armor", "helm", "shield", "ring", "amulet"], "group": "regen"},
	{"en": "of Fortune", "name": "之财富", "type": "suffix", "stat": "mf", "min": 10, "max": 25, "lvl": 8, "kinds": ["armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"], "group": "mf"},
	{"en": "of Balance", "name": "之平衡", "type": "suffix", "stat": "fhr", "min": 10, "max": 25, "lvl": 5, "kinds": ["armor", "helm", "shield", "belt", "boots", "gloves"], "group": "fhr"},
	{"en": "of the Titan", "name": "之泰坦", "type": "suffix", "stat": "str", "min": 8, "max": 16, "lvl": 14, "kinds": ["weapon", "armor", "helm", "shield", "ring", "amulet"], "group": "str"},
	{"en": "of Vitality", "name": "之活力", "type": "suffix", "stat": "vit", "min": 5, "max": 10, "lvl": 8, "kinds": ["weapon", "armor", "helm", "shield", "ring", "amulet"], "group": "vit"},
	{"en": "of Energy", "name": "之能量", "type": "suffix", "stat": "energy", "min": 3, "max": 8, "lvl": 5, "kinds": ["weapon", "armor", "helm", "shield", "ring", "amulet"], "group": "energy"},
	{"en": "of Frost", "name": "之霜", "type": "suffix", "stat": "cold_max", "min": 2, "max": 6, "lvl": 5, "kinds": ["weapon"], "group": "cold", "extra": {"stat": "cold_min", "ratio": 0.4}},
	{"en": "of Flame", "name": "之焰", "type": "suffix", "stat": "fire_max", "min": 2, "max": 8, "lvl": 5, "kinds": ["weapon"], "group": "fire", "extra": {"stat": "fire_min", "ratio": 0.4}},
	{"en": "of Shock", "name": "之电", "type": "suffix", "stat": "light_max", "min": 3, "max": 12, "lvl": 6, "kinds": ["weapon"], "group": "light", "extra": {"stat": "light_min", "ratio": 0.4}},
	{"en": "of Blight", "name": "之枯萎", "type": "suffix", "stat": "poison_max", "min": 8, "max": 24, "lvl": 8, "kinds": ["weapon"], "group": "poison", "extra": {"stat": "poison_min", "ratio": 0.4}},
	{"en": "of the Mind", "name": "之心智", "type": "suffix", "stat": "mana", "min": 5, "max": 15, "lvl": 2, "kinds": ["weapon", "armor", "helm", "shield", "ring", "amulet"], "group": "mana"},
	{"en": "of the Sun", "name": "之阳", "type": "suffix", "stat": "light_radius", "min": 1, "max": 3, "lvl": 1, "kinds": ["armor", "helm", "shield", "ring", "amulet", "weapon"], "group": "light"},
]

const RARE_PREFIX := ["灾祸", "暗影", "风暴", "血", "骸骨", "霜", "烈焰", "毒蛇", "暴君", "幽灵", "狂怒", "毁灭", "恶魔", "乌鸦", "绝望", "疾风", "死亡", "星辰", "荆棘", "燃烧"]
const RARE_SUFFIX := ["之刃", "之咬", "之歌", "之爪", "之怒", "之眼", "之心", "之魂", "之触", "之握", "之护", "之祸", "之击", "之牙", "之翼"]

const UNIQUES := {
	"the_gnasher": {"name": "咬骨之斧", "en": "The Gnasher", "base": "hand_axe", "lvl": 3, "mods": {"ed": 30, "dmg_max": 4, "str": 3}},
	"rixots_keen": {"name": "里可特的锋利", "en": "Rixot's Keen", "base": "short_sword", "lvl": 2, "mods": {"ed": 25, "ar": 20, "life": 5}},
	"gull": {"name": "海鸥", "en": "Gull", "base": "dagger", "lvl": 3, "mods": {"dmg_min": 2, "dmg_max": 6, "mana": 10, "mf": 30}},
	"biggins_bonnet": {"name": "毕金的兜帽", "en": "Biggin's Bonnet", "base": "cap", "lvl": 3, "mods": {"life": 15, "mana": 10, "ar": 15}},
	"pelta_lunata": {"name": "月神小盾", "en": "Pelta Lunata", "base": "buckler", "lvl": 3, "mods": {"def": 8, "block": 10, "life": 20, "energy": 5}},
	"hotspur": {"name": "热刺靴", "en": "Hotspur", "base": "leather_boots", "lvl": 5, "mods": {"def": 6, "res_fire": 20, "life": 10}},
	"bloodfist": {"name": "血拳", "en": "Bloodfist", "base": "heavy_gloves", "lvl": 6, "mods": {"life": 20, "ar": 10, "def": 5}},
	"greyform": {"name": "灰暗之形", "en": "Greyform", "base": "quilted_armor", "lvl": 6, "mods": {"def": 20, "res_cold": 20, "life": 10}},
	"umbral_disk": {"name": "暗影圆盘", "en": "Umbral Disk", "base": "small_shield", "lvl": 8, "mods": {"def": 18, "str": 5, "vit": 5, "life": 20}},
	"wormskull": {"name": "蠕虫头骨", "en": "Wormskull", "base": "mask", "lvl": 9, "mods": {"life": 20, "life_leech": 3, "poison_max": 10, "poison_min": 4}},
	"soulflay": {"name": "夺魂", "en": "Soulflay", "base": "claymore", "lvl": 10, "mods": {"ed": 50, "life_leech": 4, "res_fire": 10}},
	"nightsmoke": {"name": "夜烟", "en": "Nightsmoke", "base": "light_belt", "lvl": 10, "mods": {"def": 25, "all_res": 10, "mana": 20}},
	"the_patriarch": {"name": "族长", "en": "The Patriarch", "base": "great_axe", "lvl": 12, "mods": {"ed": 60, "str": 10, "life_leech": 3}},
	"darkglow": {"name": "暗光", "en": "Darkglow", "base": "ring_mail", "lvl": 13, "mods": {"def": 30, "all_res": 10, "light_radius": 2}},
	"hawkmail": {"name": "鹰甲", "en": "Hawkmail", "base": "scale_mail", "lvl": 15, "mods": {"def": 50, "res_cold": 15, "frw": 10}},
	"the_ward": {"name": "守护之塔", "en": "The Ward", "base": "tower_shield", "lvl": 18, "mods": {"def": 30, "all_res": 15, "str": 5}},
	"bloodrise": {"name": "血之升腾", "en": "Bloodrise", "base": "morning_star", "lvl": 12, "mods": {"ed": 50, "ias": 15, "life_leech": 4, "ar": 25}},
	"bonesnap": {"name": "碎骨", "en": "Bonesnap", "base": "maul", "lvl": 16, "mods": {"ed": 70, "res_fire": 20, "res_cold": 20}},
	"flashfire": {"name": "闪火", "en": "Flashfire", "base": "battle_staff", "lvl": 18, "mods": {"fire_max": 20, "fire_min": 8, "mana": 30, "ed": 30}},
	"war_traveler": {"name": "战争旅者", "en": "War Traveler", "base": "greaves", "lvl": 20, "mods": {"def": 25, "frw": 15, "str": 5, "mf": 20}},
	"stone_of_jordan": {"name": "乔丹之石", "en": "Stone of Jordan", "base": "ring", "lvl": 20, "mods": {"all_skills": 1, "mana": 40, "life": 20}, "icon": "ring_gold"},
	"mara_amulet": {"name": "马拉的万花筒", "en": "Mara's Kaleidoscope", "base": "amulet", "lvl": 24, "mods": {"all_skills": 2, "all_res": 25, "str": 5, "dex": 5, "vit": 5, "energy": 5}, "icon": "amulet_2"},
}

const SETS := {
	"hsarus": {
		"name": "赫拉鲁的防御", "lvl": 4,
		"pieces": {
			"boots_heavy": {"name": "赫拉鲁的铁踵", "mods": {"def": 20, "res_cold": 10}},
			"belt_heavy": {"name": "赫拉鲁的铁箍", "mods": {"str": 5, "ar": 20}},
			"buckler": {"name": "赫拉鲁的铁盾", "mods": {"def": 15, "block": 10}},
		},
		"bonuses": [
			{"count": 2, "text": "命中率提高 20%", "mods": {"ar_pct": 20}},
			{"count": 3, "text": "所有抗性 +10，移动速度 +10%", "mods": {"all_res": 10, "frw": 10}},
		],
	},
	"berserker": {
		"name": "狂战士的军火", "lvl": 5,
		"pieces": {
			"skull_cap": {"name": "狂战士的头盔", "mods": {"life": 15, "ar": 10}},
			"axe_hand": {"name": "狂战士的斧", "mods": {"ed": 30, "ias": 10}},
			"ring_mail": {"name": "狂战士的锁环甲", "mods": {"def": 20, "str": 5}},
		},
		"bonuses": [
			{"count": 2, "text": "生命 +25", "mods": {"life": 25}},
			{"count": 3, "text": "伤害提高 20%，攻击速度 +10%", "mods": {"ed": 20, "ias": 10}},
		],
	},
	"civerbs": {
		"name": "西维布的遗物", "lvl": 4,
		"pieces": {
			"amulet": {"name": "西维布的护符", "mods": {"str": 5, "res_fire": 10}},
			"spiked_club": {"name": "西维布的权杖", "mods": {"ed": 40, "ar": 30}},
			"small_shield": {"name": "西维布的饰盾", "mods": {"def": 20, "res_cold": 15}},
		},
		"bonuses": [
			{"count": 2, "text": "命中率提高 30%", "mods": {"ar_pct": 30}},
			{"count": 3, "text": "所有抗性 +15，生命 +20", "mods": {"all_res": 15, "life": 20}},
		],
	},
}

const STAT_TEXT := {
	"ed": "增强伤害 +%s%%", "dmg_min": "最小伤害 +%s", "dmg_max": "最大伤害 +%s",
	"ar": "命中率 +%s", "ar_pct": "命中率 +%s%%", "def": "防御 +%s", "def_pct": "防御 +%s%%",
	"str": "力量 +%s", "dex": "敏捷 +%s", "vit": "体力 +%s", "energy": "精力 +%s",
	"life": "生命 +%s", "mana": "法力 +%s", "res_fire": "火焰抗性 +%s%%", "res_cold": "冰冷抗性 +%s%%",
	"res_light": "闪电抗性 +%s%%", "res_poison": "毒素抗性 +%s%%", "all_res": "所有抗性 +%s%%",
	"ias": "攻击速度 +%s%%", "fcr": "快速施法 +%s%%", "frw": "移动速度 +%s%%", "fhr": "快速打击恢复 +%s%%",
	"life_leech": "%s%% 生命偷取", "mana_leech": "%s%% 法力偷取", "mf": "更佳机会取得魔法装备 +%s%%",
	"gf": "额外金币 +%s%%", "light_radius": "光照范围 +%s", "life_regen": "生命回复 +%s",
	"block": "格挡率 +%s%%", "all_skills": "所有技能 +%s",
	"fire_min": "火焰伤害 +%s", "fire_max": "火焰伤害 +%s", "cold_min": "冰冷伤害 +%s", "cold_max": "冰冷伤害 +%s",
	"light_min": "闪电伤害 +%s", "light_max": "闪电伤害 +%s", "poison_min": "毒素伤害 +%s", "poison_max": "毒素伤害 +%s",
}

const RARITY_COLORS := {
	"normal": Color(0.90, 0.88, 0.84), "magic": Color(0.42, 0.55, 1.0), "rare": Color(1.0, 0.90, 0.35),
	"unique": Color(0.78, 0.62, 0.36), "set": Color(0.30, 0.90, 0.35), "quest": Color(0.9, 0.9, 0.9),
}

const SLOT_NAMES := {
	"helm": "头部", "amulet": "项链", "armor": "护甲", "weapon": "武器", "shield": "盾牌",
	"gloves": "手套", "belt": "腰带", "boots": "靴子", "ring1": "戒指", "ring2": "戒指",
}

static func get_base(id: String) -> Dictionary:
	return BASES.get(id, {})

static func base_slot(base: Dictionary) -> String:
	var k: String = base.get("kind", "")
	if k == "weapon":
		return "weapon"
	return k
