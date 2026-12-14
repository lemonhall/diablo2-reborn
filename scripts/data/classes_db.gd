class_name ClassesDB
## Playable classes: base stats, growth and skill tree layout.

const ORDER := ["amazon", "sorceress", "necromancer", "paladin", "barbarian"]

const CLASSES := {
	"amazon": {
		"name": "亚马逊", "en": "Amazon", "sprite": "hero_amazon", "portrait": "portrait_hero_amazon.png",
		"desc": "来自天堂之岛的女战士，精通标枪、长矛与弓弩。身手敏捷，远近皆能。",
		"str": 20, "dex": 25, "vit": 20, "energy": 15,
		"life": 50, "mana": 15, "stamina": 84,
		"life_per_level": 2, "mana_per_level": 1, "stamina_per_level": 1,
		"mana_per_energy": 1.5, "life_per_vit": 2.0,
		"start_weapon": "javelin", "start_shield": "buckler", "start_armor": "leather_armor",
		"trees": [
			{"id": "bow", "name": "弓与弩", "skills": ["magic_arrow", "cold_arrow", "multiple_shot", "exploding_arrow", "ice_arrow", "strafe"]},
			{"id": "passive", "name": "被动与魔法", "skills": ["inner_sight", "critical_strike", "penetrate", "dodge", "pierce", "valkyrie"]},
			{"id": "javelin", "name": "标枪与长矛", "skills": ["jab", "poison_javelin", "power_strike", "lightning_bolt", "charged_strike", "lightning_strike"]},
		],
		"binds": {"left": "attack", "right": "jab", "q": "magic_arrow", "w": "multiple_shot", "e": "cold_arrow", "r": "power_strike"},
		"color": Color(0.80, 0.62, 0.42),
	},
	"sorceress": {
		"name": "法师", "en": "Sorceress", "sprite": "hero_sorceress", "portrait": "portrait_hero_sorceress.png",
		"desc": "来自泽雷克的魔法天才，操纵火焰、闪电与寒冰。肉身脆弱，但元素之力足以毁天灭地。",
		"str": 10, "dex": 25, "vit": 10, "energy": 35,
		"life": 40, "mana": 35, "stamina": 74,
		"life_per_level": 1.5, "mana_per_level": 2, "stamina_per_level": 1,
		"mana_per_energy": 2.0, "life_per_vit": 2.0,
		"start_weapon": "short_staff", "start_shield": "", "start_armor": "robe_cloth",
		"trees": [
			{"id": "fire", "name": "火焰", "skills": ["fire_bolt", "warmth", "fireball", "fire_wall", "meteor", "fire_mastery"]},
			{"id": "lightning", "name": "闪电", "skills": ["charged_bolt", "static_field", "nova", "lightning", "teleport", "chain_lightning", "lightning_mastery"]},
			{"id": "cold", "name": "寒冰", "skills": ["ice_bolt", "frozen_armor", "frost_nova", "ice_blast", "glacial_spike", "blizzard", "frozen_orb"]},
		],
		"binds": {"left": "attack", "right": "fire_bolt", "q": "charged_bolt", "w": "ice_bolt", "e": "frost_nova", "r": "fireball"},
		"color": Color(0.45, 0.55, 0.95),
	},
	"necromancer": {
		"name": "死灵法师", "en": "Necromancer", "sprite": "hero_necro", "portrait": "portrait_hero_necro.png",
		"desc": "来自东部丛林的黑暗祭司，驱使骸骨与诅咒。不亲自冲锋陷阵，却令敌人从内部崩溃。",
		"str": 15, "dex": 25, "vit": 15, "energy": 25,
		"life": 45, "mana": 25, "stamina": 79,
		"life_per_level": 1.5, "mana_per_level": 2, "stamina_per_level": 1,
		"mana_per_energy": 2.0, "life_per_vit": 2.0,
		"start_weapon": "wand", "start_shield": "buckler", "start_armor": "robe_cloth",
		"trees": [
			{"id": "curses", "name": "诅咒", "skills": ["amplify_damage", "weaken", "iron_maiden", "life_tap", "decrepify", "lower_resist"]},
			{"id": "summoning", "name": "召唤", "skills": ["raise_skeleton", "skeleton_mastery", "clay_golem", "golem_mastery", "summon_resist", "revive"]},
			{"id": "poison_bone", "name": "毒素与白骨", "skills": ["teeth", "bone_armor", "corpse_explosion", "bone_spear", "bone_spirit", "poison_nova"]},
		],
		"binds": {"left": "attack", "right": "teeth", "q": "raise_skeleton", "w": "bone_spear", "e": "amplify_damage", "r": "clay_golem"},
		"color": Color(0.55, 0.72, 0.55),
	},
	"paladin": {
		"name": "圣骑士", "en": "Paladin", "sprite": "hero_paladin", "portrait": "portrait_hero_paladin.png",
		"desc": "萨卡兰姆教团的圣光武士，以光环庇护同伴、削弱敌人，并用盾牌与战锤粉碎黑暗。",
		"str": 25, "dex": 20, "vit": 25, "energy": 15,
		"life": 55, "mana": 15, "stamina": 89,
		"life_per_level": 2, "mana_per_level": 1, "stamina_per_level": 1,
		"mana_per_energy": 1.5, "life_per_vit": 2.0,
		"start_weapon": "short_sword", "start_shield": "small_shield", "start_armor": "leather_armor",
		"trees": [
			{"id": "combat", "name": "作战", "skills": ["sacrifice", "zeal", "charge", "vengeance", "blessed_hammer", "fist_of_heavens"]},
			{"id": "defensive", "name": "防御光环", "skills": ["prayer", "resist_fire", "defiance", "holy_shield", "resist_lightning", "salvation"]},
			{"id": "offensive", "name": "攻击光环", "skills": ["might", "holy_fire", "holy_shock", "holy_freeze", "fanaticism", "conviction"]},
		],
		"binds": {"left": "attack", "right": "zeal", "q": "might", "w": "holy_fire", "e": "blessed_hammer", "r": "holy_shield"},
		"color": Color(0.88, 0.80, 0.55),
	},
	"barbarian": {
		"name": "野蛮人", "en": "Barbarian", "sprite": "hero_barbarian", "portrait": "portrait_hero_barbarian.png",
		"desc": "来自亚瑞特山的战士，以肉身与巨剑立威。怒吼激励同伴，旋风斩撕裂成群的敌人。",
		"str": 30, "dex": 20, "vit": 25, "energy": 10,
		"life": 55, "mana": 10, "stamina": 92,
		"life_per_level": 2, "mana_per_level": 1, "stamina_per_level": 1,
		"mana_per_energy": 1.0, "life_per_vit": 2.0,
		"start_weapon": "hand_axe", "start_shield": "buckler", "start_armor": "leather_armor",
		"trees": [
			{"id": "combat", "name": "作战技能", "skills": ["bash", "double_swing", "leap", "concentrate", "whirlwind", "berserk"]},
			{"id": "masteries", "name": "战斗掌握", "skills": ["sword_mastery", "axe_mastery", "mace_mastery", "iron_skin", "increased_stamina", "increased_speed"]},
			{"id": "warcries", "name": "战吼", "skills": ["howl", "find_potion", "shout", "battle_cry", "battle_orders", "war_cry"]},
		],
		"binds": {"left": "attack", "right": "bash", "q": "shout", "w": "double_swing", "e": "leap", "r": "battle_orders"},
		"color": Color(0.72, 0.5, 0.38),
	},
}
