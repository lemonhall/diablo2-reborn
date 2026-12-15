class_name CharBuilder
## Builds procedural 3D character models (heroes, NPCs, monsters) with rigid-part rigs.

const SPECS := {
	"hero_amazon": {"type": "humanoid", "height": 1.74, "bulk": 0.92, "outfit": "leather", "skin": Color(0.84, 0.65, 0.5), "hair": Color(0.6, 0.21, 0.12), "primary": Color(0.45, 0.19, 0.14), "secondary": Color(0.3, 0.2, 0.13), "metal": Color(0.68, 0.62, 0.48), "trim": Color(0.8, 0.68, 0.38), "hair_style": "ponytail", "weapon": "spear", "offhand": "shield_round"},
	"hero_sorceress": {"type": "humanoid", "height": 1.7, "bulk": 0.84, "outfit": "robe", "skin": Color(0.88, 0.71, 0.58), "hair": Color(0.14, 0.1, 0.12), "primary": Color(0.16, 0.2, 0.45), "secondary": Color(0.12, 0.1, 0.2), "trim": Color(0.78, 0.66, 0.36), "metal": Color(0.6, 0.62, 0.7), "hair_style": "long", "weapon": "staff", "offhand": "none", "glow": Color(0.45, 0.75, 1.0)},
	"hero_necro": {"type": "humanoid", "height": 1.78, "bulk": 0.9, "outfit": "robe", "skin": Color(0.7, 0.66, 0.56), "hair": Color(0.08, 0.08, 0.08), "primary": Color(0.1, 0.11, 0.11), "secondary": Color(0.25, 0.24, 0.2), "trim": Color(0.45, 0.5, 0.36), "metal": Color(0.48, 0.48, 0.46), "hair_style": "short", "head": "hood", "weapon": "staff", "offhand": "none", "glow": Color(0.4, 0.95, 0.55), "eye_glow": Color(0.5, 1.0, 0.6)},
	"hero_paladin": {"type": "humanoid", "height": 1.84, "bulk": 1.08, "outfit": "plate", "skin": Color(0.86, 0.68, 0.55), "hair": Color(0.36, 0.27, 0.17), "primary": Color(0.8, 0.78, 0.72), "secondary": Color(0.24, 0.21, 0.19), "metal": Color(0.62, 0.64, 0.72), "trim": Color(0.82, 0.66, 0.32), "hair_style": "short", "weapon": "sword", "offhand": "shield_kite"},
	"hero_barbarian": {"type": "humanoid", "height": 1.92, "bulk": 1.24, "outfit": "bare", "skin": Color(0.8, 0.58, 0.42), "hair": Color(0.16, 0.11, 0.08), "primary": Color(0.36, 0.24, 0.15), "secondary": Color(0.28, 0.2, 0.13), "metal": Color(0.55, 0.56, 0.6), "trim": Color(0.6, 0.5, 0.3), "hair_style": "long", "weapon": "greatsword", "offhand": "none", "hunch": 0.08},
	"npc_priestess": {"type": "humanoid", "height": 1.72, "bulk": 0.9, "outfit": "robe", "skin": Color(0.83, 0.66, 0.53), "hair": Color(0.22, 0.14, 0.12), "primary": Color(0.42, 0.14, 0.16), "secondary": Color(0.2, 0.13, 0.12), "trim": Color(0.82, 0.68, 0.38), "metal": Color(0.7, 0.62, 0.42), "hair_style": "long", "head": "hood", "weapon": "none", "offhand": "none"},
	"npc_rogue": {"type": "humanoid", "height": 1.74, "bulk": 0.92, "outfit": "leather", "skin": Color(0.82, 0.64, 0.5), "hair": Color(0.12, 0.09, 0.09), "primary": Color(0.24, 0.2, 0.17), "secondary": Color(0.18, 0.15, 0.13), "metal": Color(0.55, 0.55, 0.56), "trim": Color(0.62, 0.52, 0.32), "hair_style": "ponytail", "weapon": "sword", "offhand": "shield_round", "cape": Color(0.28, 0.1, 0.11)},
	"npc_smith": {"type": "humanoid", "height": 1.86, "bulk": 1.22, "outfit": "leather", "skin": Color(0.79, 0.61, 0.46), "hair": Color(0.3, 0.2, 0.13), "primary": Color(0.34, 0.24, 0.16), "secondary": Color(0.24, 0.17, 0.11), "metal": Color(0.5, 0.5, 0.53), "trim": Color(0.6, 0.5, 0.3), "hair_style": "short", "weapon": "hammer", "offhand": "none"},
	"npc_merchant": {"type": "humanoid", "height": 1.76, "bulk": 1.2, "outfit": "leather", "skin": Color(0.82, 0.63, 0.48), "hair": Color(0.45, 0.42, 0.38), "primary": Color(0.3, 0.4, 0.24), "secondary": Color(0.32, 0.22, 0.14), "metal": Color(0.6, 0.52, 0.32), "trim": Color(0.72, 0.6, 0.34), "hair_style": "short", "head": "hat", "weapon": "none", "offhand": "none"},
	"npc_oldman": {"type": "humanoid", "height": 1.74, "bulk": 0.95, "outfit": "robe", "skin": Color(0.78, 0.66, 0.54), "hair": Color(0.8, 0.78, 0.74), "primary": Color(0.16, 0.17, 0.3), "secondary": Color(0.2, 0.17, 0.15), "trim": Color(0.7, 0.62, 0.4), "metal": Color(0.6, 0.56, 0.4), "hair_style": "beard_long", "head": "cowl", "weapon": "staff", "offhand": "none", "glow": Color(0.5, 0.7, 1.0), "hunch": 0.12},
	"npc_guard": {"type": "humanoid", "height": 1.86, "bulk": 1.08, "outfit": "plate", "skin": Color(0.82, 0.64, 0.5), "hair": Color(0.2, 0.15, 0.1), "primary": Color(0.55, 0.14, 0.13), "secondary": Color(0.2, 0.18, 0.17), "metal": Color(0.6, 0.62, 0.68), "trim": Color(0.82, 0.66, 0.32), "head": "helm", "hair_style": "short", "weapon": "spear", "offhand": "shield_kite", "cape": Color(0.45, 0.1, 0.1)},
	"npc_angel": {"type": "humanoid", "height": 1.92, "bulk": 1.0, "outfit": "robe", "skin": Color(0.92, 0.88, 0.76), "hair": Color(0.9, 0.88, 0.8), "primary": Color(0.86, 0.84, 0.78), "secondary": Color(0.7, 0.68, 0.6), "trim": Color(0.95, 0.82, 0.5), "metal": Color(0.95, 0.86, 0.6), "head": "cowl", "hair_style": "none", "weapon": "none", "offhand": "none", "wings": {"color": Color(0.82, 0.84, 0.9), "size": 1.7}, "glow": Color(1.0, 0.9, 0.62), "eye_glow": Color(1.0, 0.92, 0.6), "emissive": 0.35},
	# ------------------------------- monsters --------------------------------
	"fallen": {"type": "humanoid", "height": 1.05, "bulk": 0.82, "outfit": "demon", "skin": Color(0.55, 0.26, 0.18), "primary": Color(0.36, 0.26, 0.16), "secondary": Color(0.3, 0.22, 0.14), "metal": Color(0.5, 0.46, 0.4), "trim": Color(0.5, 0.4, 0.25), "hair_style": "none", "weapon": "dagger", "offhand": "none", "horns": 0.6, "hunch": 0.2, "eye_glow": Color(1.0, 0.72, 0.2), "tail": true, "ears": true},
	"shaman": {"type": "humanoid", "height": 1.45, "bulk": 0.95, "outfit": "robe", "skin": Color(0.4, 0.48, 0.3), "hair": Color(0.14, 0.1, 0.08), "primary": Color(0.34, 0.25, 0.15), "secondary": Color(0.2, 0.15, 0.1), "trim": Color(0.5, 0.2, 0.12), "metal": Color(0.45, 0.4, 0.32), "head": "hood", "hair_style": "none", "weapon": "staff", "offhand": "none", "glow": Color(1.0, 0.45, 0.12), "hunch": 0.25, "eye_glow": Color(1.0, 0.4, 0.1), "horns": 0.45, "ears": true},
	"zombie": {"type": "humanoid", "height": 1.76, "bulk": 1.0, "outfit": "rags", "skin": Color(0.38, 0.46, 0.3), "hair": Color(0.12, 0.13, 0.1), "primary": Color(0.28, 0.26, 0.22), "secondary": Color(0.3, 0.28, 0.24), "metal": Color(0.4, 0.4, 0.38), "trim": Color(0.4, 0.36, 0.28), "hair_style": "bald", "weapon": "none", "offhand": "none", "hunch": 0.42, "eye_glow": Color(0.7, 1.0, 0.4)},
	"mummy": {"type": "humanoid", "height": 1.76, "bulk": 1.0, "outfit": "rags", "skin": Color(0.5, 0.46, 0.36), "hair": Color(0.3, 0.27, 0.2), "primary": Color(0.66, 0.62, 0.5), "secondary": Color(0.54, 0.5, 0.4), "metal": Color(0.42, 0.4, 0.34), "trim": Color(0.5, 0.44, 0.3), "hair_style": "none", "weapon": "none", "offhand": "none", "hunch": 0.4, "eye_glow": Color(0.4, 1.0, 0.7)},
	"skeleton": {"type": "humanoid", "height": 1.78, "bulk": 0.95, "outfit": "skeleton", "skin": Color(0.74, 0.7, 0.62), "primary": Color(0.26, 0.22, 0.19), "secondary": Color(0.22, 0.19, 0.17), "metal": Color(0.44, 0.38, 0.3), "trim": Color(0.4, 0.34, 0.26), "hair_style": "none", "weapon": "sword", "offhand": "shield_round", "eye_glow": Color(0.6, 0.85, 1.0), "rusty": true},
	"skeleton_archer": {"type": "humanoid", "height": 1.78, "bulk": 0.9, "outfit": "skeleton", "skin": Color(0.74, 0.7, 0.62), "primary": Color(0.26, 0.22, 0.19), "secondary": Color(0.22, 0.19, 0.17), "metal": Color(0.44, 0.38, 0.3), "trim": Color(0.4, 0.34, 0.26), "hair_style": "none", "weapon": "bow", "offhand": "none", "eye_glow": Color(1.0, 0.55, 0.25), "rusty": true, "quiver": true},
	"rogue_archer": {"type": "humanoid", "height": 1.72, "bulk": 0.88, "outfit": "leather", "skin": Color(0.75, 0.6, 0.48), "hair": Color(0.1, 0.08, 0.08), "primary": Color(0.2, 0.17, 0.17), "secondary": Color(0.17, 0.14, 0.14), "metal": Color(0.42, 0.4, 0.38), "trim": Color(0.4, 0.32, 0.24), "head": "hood", "hair_style": "ponytail", "weapon": "bow", "offhand": "none", "cape": Color(0.28, 0.1, 0.11), "eye_glow": Color(1.0, 0.55, 0.2), "quiver": true},
	"goatman": {"type": "humanoid", "height": 1.86, "bulk": 1.15, "outfit": "furs", "skin": Color(0.48, 0.38, 0.28), "hair": Color(0.2, 0.15, 0.1), "primary": Color(0.38, 0.3, 0.22), "secondary": Color(0.26, 0.2, 0.14), "metal": Color(0.45, 0.42, 0.38), "trim": Color(0.5, 0.4, 0.26), "hair_style": "none", "weapon": "axe", "offhand": "none", "horns": 1.25, "hunch": 0.2, "eye_glow": Color(1.0, 0.7, 0.2), "tail": true, "beast_legs": true},
	"brute": {"type": "humanoid", "height": 2.25, "bulk": 1.45, "outfit": "bare", "skin": Color(0.5, 0.4, 0.33), "hair": Color(0.12, 0.09, 0.07), "primary": Color(0.36, 0.26, 0.18), "secondary": Color(0.26, 0.19, 0.13), "metal": Color(0.45, 0.42, 0.38), "trim": Color(0.5, 0.4, 0.26), "hair_style": "bald", "weapon": "club", "offhand": "none", "hunch": 0.25, "eye_glow": Color(1.0, 0.6, 0.2)},
	"bandit": {"type": "humanoid", "height": 1.8, "bulk": 1.05, "outfit": "leather", "skin": Color(0.74, 0.58, 0.44), "hair": Color(0.12, 0.09, 0.07), "primary": Color(0.28, 0.24, 0.19), "secondary": Color(0.25, 0.2, 0.15), "metal": Color(0.52, 0.5, 0.46), "trim": Color(0.55, 0.45, 0.3), "hair_style": "short", "head": "mask", "weapon": "sword", "offhand": "shield_small"},
	"knight": {"type": "humanoid", "height": 1.95, "bulk": 1.2, "outfit": "plate", "skin": Color(0.12, 0.12, 0.14), "hair": Color(0.1, 0.1, 0.1), "primary": Color(0.3, 0.11, 0.12), "secondary": Color(0.13, 0.12, 0.14), "metal": Color(0.22, 0.22, 0.27), "trim": Color(0.5, 0.38, 0.2), "head": "horned_helm", "horns": 0.8, "hair_style": "none", "weapon": "greatsword", "offhand": "shield_kite", "cape": Color(0.16, 0.08, 0.09), "eye_glow": Color(1.0, 0.35, 0.2), "hunch": 0.06},
	"succubus": {"type": "humanoid", "height": 1.78, "bulk": 0.92, "outfit": "demon", "skin": Color(0.62, 0.28, 0.38), "hair": Color(0.14, 0.09, 0.14), "primary": Color(0.28, 0.12, 0.24), "secondary": Color(0.35, 0.15, 0.28), "metal": Color(0.5, 0.4, 0.36), "trim": Color(0.75, 0.6, 0.36), "hair_style": "long", "weapon": "none", "offhand": "none", "horns": 0.55, "wings": {"color": Color(0.3, 0.13, 0.25), "size": 1.3}, "eye_glow": Color(1.0, 0.45, 0.85), "glow": Color(1.0, 0.4, 0.85), "tail": true},
	"quillrat": {"type": "quad", "height": 1.0, "body": Color(0.4, 0.3, 0.22), "spike": Color(0.82, 0.76, 0.6), "eye_glow": Color(1.0, 0.72, 0.25)},
	"hawk": {"type": "bird", "height": 1.0, "body": Color(0.36, 0.23, 0.16), "wing": Color(0.42, 0.26, 0.18), "beak": Color(0.82, 0.68, 0.3), "eye_glow": Color(1.0, 0.75, 0.28)},
	"maggot": {"type": "worm", "height": 1.0, "body": Color(0.52, 0.46, 0.32), "belly": Color(0.66, 0.6, 0.44), "fang": Color(0.86, 0.82, 0.72), "eye_glow": Color(1.0, 0.82, 0.4)},
	"spider": {"type": "spider", "height": 1.0, "body": Color(0.16, 0.14, 0.17), "mark": Color(0.75, 0.26, 0.15), "eye_glow": Color(1.0, 0.35, 0.25), "leg_pairs": 4},
	"scarab": {"type": "spider", "height": 1.0, "body": Color(0.42, 0.36, 0.18), "mark": Color(0.7, 0.6, 0.3), "eye_glow": Color(1.0, 0.78, 0.3), "leg_pairs": 3, "shell": true},
	# ------------------------- bestiary v3 (new monsters) ---------------------
	"rogue_melee": {"type": "humanoid", "height": 1.74, "bulk": 0.98, "outfit": "leather", "skin": Color(0.72, 0.58, 0.46), "hair": Color(0.1, 0.08, 0.08), "primary": Color(0.22, 0.18, 0.18), "secondary": Color(0.18, 0.15, 0.15), "metal": Color(0.44, 0.42, 0.4), "trim": Color(0.42, 0.34, 0.26), "head": "hood", "hair_style": "ponytail", "weapon": "sword", "offhand": "shield_small", "cape": Color(0.28, 0.1, 0.11), "eye_glow": Color(1.0, 0.55, 0.2)},
	"skeleton_mage": {"type": "humanoid", "height": 1.8, "bulk": 0.9, "outfit": "skeleton", "skin": Color(0.74, 0.7, 0.62), "primary": Color(0.24, 0.2, 0.26), "secondary": Color(0.2, 0.17, 0.22), "metal": Color(0.42, 0.36, 0.3), "trim": Color(0.46, 0.34, 0.24), "head": "hood", "hair_style": "none", "weapon": "staff", "offhand": "none", "glow": Color(0.4, 0.7, 1.0), "eye_glow": Color(0.5, 0.8, 1.0), "rusty": true},
	"wraith": {"type": "humanoid", "height": 1.86, "bulk": 0.8, "outfit": "robe", "skin": Color(0.3, 0.36, 0.5), "hair": Color(0.08, 0.09, 0.12), "primary": Color(0.1, 0.13, 0.22), "secondary": Color(0.08, 0.1, 0.16), "metal": Color(0.4, 0.45, 0.55), "trim": Color(0.45, 0.6, 0.85), "head": "cowl", "hair_style": "none", "weapon": "none", "offhand": "none", "glow": Color(0.5, 0.7, 1.0), "eye_glow": Color(0.55, 0.85, 1.0), "hunch": 0.18, "emissive": 0.25},
	"gloam": {"type": "humanoid", "height": 1.7, "bulk": 0.82, "outfit": "robe", "skin": Color(0.24, 0.28, 0.46), "hair": Color(0.06, 0.07, 0.12), "primary": Color(0.12, 0.14, 0.28), "secondary": Color(0.1, 0.12, 0.24), "metal": Color(0.42, 0.5, 0.72), "trim": Color(0.5, 0.68, 0.95), "head": "hood", "hair_style": "none", "weapon": "none", "offhand": "none", "wings": {"color": Color(0.14, 0.16, 0.32), "size": 1.5}, "glow": Color(0.45, 0.7, 1.0), "eye_glow": Color(0.55, 0.85, 1.0), "hunch": 0.15, "emissive": 0.2},
	"gargoyle": {"type": "humanoid", "height": 2.0, "bulk": 1.45, "outfit": "demon", "skin": Color(0.42, 0.42, 0.46), "hair": Color(0.2, 0.2, 0.22), "primary": Color(0.35, 0.35, 0.4), "secondary": Color(0.3, 0.3, 0.34), "metal": Color(0.5, 0.5, 0.56), "trim": Color(0.55, 0.55, 0.6), "hair_style": "none", "weapon": "none", "offhand": "none", "horns": 0.9, "wings": {"color": Color(0.34, 0.34, 0.4), "size": 1.6}, "tail": true, "ears": true, "hunch": 0.2, "eye_glow": Color(1.0, 0.45, 0.2)},
	"death_lord": {"type": "humanoid", "height": 2.1, "bulk": 1.4, "outfit": "plate", "skin": Color(0.1, 0.1, 0.12), "hair": Color(0.08, 0.08, 0.08), "primary": Color(0.14, 0.1, 0.14), "secondary": Color(0.08, 0.08, 0.1), "metal": Color(0.18, 0.17, 0.22), "trim": Color(0.45, 0.3, 0.2), "head": "horned_helm", "horns": 0.9, "hair_style": "none", "weapon": "greatsword", "offhand": "shield_kite", "cape": Color(0.12, 0.05, 0.06), "eye_glow": Color(1.0, 0.35, 0.2), "hunch": 0.06},
	"hell_lord": {"type": "humanoid", "height": 2.45, "bulk": 1.65, "outfit": "demon", "skin": Color(0.5, 0.2, 0.15), "hair": Color(0.12, 0.08, 0.06), "primary": Color(0.3, 0.1, 0.08), "secondary": Color(0.2, 0.08, 0.06), "metal": Color(0.3, 0.2, 0.16), "trim": Color(0.6, 0.4, 0.2), "hair_style": "none", "weapon": "axe2h", "offhand": "none", "horns": 1.2, "wings": {"color": Color(0.25, 0.08, 0.06), "size": 1.7}, "tail": true, "eye_glow": Color(1.0, 0.5, 0.15), "glow": Color(1.0, 0.4, 0.1), "emissive": 0.2, "hunch": 0.15},
	"minion": {"type": "humanoid", "height": 2.6, "bulk": 1.8, "outfit": "demon", "skin": Color(0.28, 0.2, 0.26), "hair": Color(0.1, 0.08, 0.1), "primary": Color(0.16, 0.12, 0.16), "secondary": Color(0.12, 0.09, 0.12), "metal": Color(0.28, 0.22, 0.28), "trim": Color(0.55, 0.35, 0.5), "hair_style": "none", "weapon": "greatsword", "offhand": "none", "horns": 1.3, "tail": true, "wings": {"color": Color(0.14, 0.1, 0.16), "size": 1.5}, "eye_glow": Color(0.85, 0.25, 1.0), "glow": Color(0.55, 0.2, 0.85), "emissive": 0.18, "hunch": 0.2},
	"magma_golem": {"type": "humanoid", "height": 2.5, "bulk": 1.85, "outfit": "bare", "skin": Color(0.24, 0.16, 0.12), "hair": Color(0.1, 0.08, 0.06), "primary": Color(0.3, 0.15, 0.1), "secondary": Color(0.2, 0.1, 0.08), "metal": Color(0.3, 0.2, 0.16), "trim": Color(0.5, 0.25, 0.1), "hair_style": "bald", "weapon": "club", "offhand": "none", "glow": Color(1.0, 0.45, 0.12), "eye_glow": Color(1.0, 0.5, 0.15), "emissive": 0.45, "hunch": 0.2},
	"bog_lurker": {"type": "humanoid", "height": 2.0, "bulk": 1.35, "outfit": "rags", "skin": Color(0.3, 0.42, 0.28), "hair": Color(0.14, 0.2, 0.1), "primary": Color(0.2, 0.28, 0.16), "secondary": Color(0.16, 0.22, 0.12), "metal": Color(0.35, 0.4, 0.3), "trim": Color(0.45, 0.5, 0.3), "hair_style": "none", "weapon": "club", "offhand": "none", "horns": 0.4, "tail": true, "ears": true, "hunch": 0.3, "eye_glow": Color(0.7, 1.0, 0.3), "glow": Color(0.4, 0.8, 0.3)},
	"bone_warlord": {"type": "humanoid", "height": 2.05, "bulk": 1.15, "outfit": "skeleton", "skin": Color(0.72, 0.68, 0.58), "primary": Color(0.2, 0.16, 0.14), "secondary": Color(0.16, 0.12, 0.1), "metal": Color(0.35, 0.3, 0.24), "trim": Color(0.5, 0.4, 0.24), "hair_style": "none", "weapon": "greatsword", "offhand": "none", "eye_glow": Color(0.5, 0.9, 0.5), "rusty": true, "hunch": 0.05},
	"hound": {"type": "humanoid", "height": 1.45, "bulk": 1.25, "outfit": "bare", "skin": Color(0.24, 0.18, 0.16), "hair": Color(0.1, 0.08, 0.06), "primary": Color(0.2, 0.15, 0.13), "secondary": Color(0.16, 0.12, 0.1), "metal": Color(0.3, 0.26, 0.22), "trim": Color(0.35, 0.26, 0.18), "hair_style": "none", "weapon": "none", "offhand": "none", "horns": 0.35, "tail": true, "ears": true, "beast_legs": true, "hunch": 0.5, "eye_glow": Color(1.0, 0.42, 0.2)},
	"bat": {"type": "bird", "height": 0.7, "body": Color(0.18, 0.14, 0.16), "wing": Color(0.22, 0.16, 0.18), "beak": Color(0.5, 0.4, 0.3), "eye_glow": Color(1.0, 0.5, 0.25)},
	"viper": {"type": "worm", "height": 1.15, "body": Color(0.34, 0.42, 0.24), "belly": Color(0.62, 0.6, 0.38), "fang": Color(0.9, 0.86, 0.7), "eye_glow": Color(0.8, 1.0, 0.3)},
}


static func _tc(c: Color, tint: Color) -> Color:
	return Color(c.r * tint.r, c.g * tint.g, c.b * tint.b, 1.0)


static func _register_joint(parent: Node3D, jname: String, pos: Vector3, rig: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.name = jname
	n.position = pos
	parent.add_child(n)
	rig[jname] = n
	return n


static func build(actor_kind: String, tint: Color = Color.WHITE, scale_override: float = 0.0) -> ActorModel:
	var spec: Dictionary = SPECS.get(actor_kind, SPECS["zombie"])
	match str(spec.get("type", "humanoid")):
		"quad":
			return CharCreatures2.build_quad(spec, tint, scale_override)
		"spider":
			return CharCreatures2.build_spider(spec, tint, scale_override)
		"worm":
			return CharCreatures2.build_worm(spec, tint, scale_override)
		"bird":
			return CharCreatures2.build_bird(spec, tint, scale_override)
		_:
			return CharBuilder2.build_humanoid(spec, tint, scale_override, actor_kind)


static func _build_humanoid(spec: Dictionary, tint: Color, scale_override: float) -> ActorModel:
	var model := ActorModel.new()
	model.kind = "humanoid"
	var h: float = float(spec.get("height", 1.82))
	var base_scale: float = h / 1.82
	if scale_override > 0.0:
		base_scale *= scale_override
	model.scale = Vector3(base_scale, base_scale, base_scale)
	var bw: float = float(spec.get("bulk", 1.0))
	var outfit: String = str(spec.get("outfit", "leather"))
	var is_skel := outfit == "skeleton"
	var emissive: float = float(spec.get("emissive", 0.0))
	# ---------------- materials
	var skin_c: Color = spec.get("skin", Color(0.82, 0.64, 0.5))
	var skin_m := MatLib.detail("skin", _tc(skin_c, tint), 0.72, 0.0, 1.5, 0.9)
	var hair_c: Color = spec.get("hair", Color(0.16, 0.11, 0.08))
	var hair_m := MatLib.detail("cloth", _tc(hair_c, tint), 0.82, 0.0, 2.0, 1.0)
	var primary_c: Color = spec.get("primary", Color(0.35, 0.25, 0.16))
	var secondary_c: Color = spec.get("secondary", Color(0.25, 0.2, 0.14))
	var metal_c: Color = _tc(spec.get("metal", Color(0.6, 0.62, 0.7)), tint)
	var trim_c: Color = _tc(spec.get("trim", Color(0.8, 0.66, 0.34)), tint)
	var cloth_m := MatLib.detail("cloth", _tc(primary_c, tint), 0.9, 0.0, 2.2, 1.1, emissive)
	var cloth_dark_m := MatLib.detail("cloth", _tc(secondary_c, tint), 0.88, 0.0, 2.2, 1.1, emissive)
	var leather_m := MatLib.detail("leather", _tc(secondary_c, tint), 0.78, 0.0, 2.0, 1.1)
	var metal_m := MatLib.detail("metal", metal_c, 0.42, 0.72, 1.8, 1.1, emissive * 0.5)
	var trim_m := MatLib.detail("gold", trim_c, 0.38, 0.78, 2.0)
	if bool(spec.get("rusty", false)):
		metal_m = MatLib.detail("rust", Color(0.45, 0.36, 0.28), 0.82, 0.35, 2.0, 1.3)
		trim_m = metal_m
	var bone_c: Color = spec.get("skin", Color(0.74, 0.7, 0.62))
	var bone_m := MatLib.detail("bone", _tc(bone_c, tint), 0.72, 0.0, 1.5, 1.0)
	var glow_c: Color = spec.get("glow", Color(0.6, 0.8, 1.0))
	var _glow_m := MatLib.glow(glow_c, 3.2)
	var eye_c: Color = spec.get("eye_glow", Color(0.03, 0.025, 0.02))
	var eye_m: Material = MatLib.glow(eye_c, 2.6) if spec.has("eye_glow") else MatLib.solid(Color(0.035, 0.03, 0.03), 0.4)
	# ---------------- rig
	var rig: Dictionary = model.rig
	var shoulder_x: float = 0.255 * bw + 0.015
	var hip_x: float = 0.1 * (0.8 + 0.25 * bw)
	var hips := _register_joint(model, "hips", Vector3(0, 0.96, 0), rig)
	var torso := _register_joint(hips, "torso", Vector3(0, 0.1, 0), rig)
	var head := _register_joint(torso, "head", Vector3(0, 0.55, 0), rig)
	var arm_l := _register_joint(torso, "arm_l", Vector3(-shoulder_x, 0.4, 0), rig)
	var arm_r := _register_joint(torso, "arm_r", Vector3(shoulder_x, 0.4, 0), rig)
	var fore_l := _register_joint(arm_l, "fore_l", Vector3(0, -0.3, 0), rig)
	var fore_r := _register_joint(arm_r, "fore_r", Vector3(0, -0.3, 0), rig)
	var hand_l := _register_joint(fore_l, "hand_l", Vector3(0, -0.31, 0), rig)
	var hand_r := _register_joint(fore_r, "hand_r", Vector3(0, -0.31, 0), rig)
	var leg_l := _register_joint(hips, "leg_l", Vector3(-hip_x, -0.02, 0), rig)
	var leg_r := _register_joint(hips, "leg_r", Vector3(hip_x, -0.02, 0), rig)
	var shin_l := _register_joint(leg_l, "shin_l", Vector3(0, -0.45, 0), rig)
	var shin_r := _register_joint(leg_r, "shin_r", Vector3(0, -0.45, 0), rig)
	var foot_l := _register_joint(shin_l, "foot_l", Vector3(0, -0.45, 0), rig)
	var foot_r := _register_joint(shin_r, "foot_r", Vector3(0, -0.45, 0), rig)
	model.base = {"hips_y": 0.96, "hunch": float(spec.get("hunch", 0.0)), "scale": base_scale, "phase": randf_range(0.0, 6.0)}
	model.weapon_type = str(spec.get("weapon", "none"))
	# ---------------- legs
	for pair in [[leg_l, shin_l, foot_l], [leg_r, shin_r, foot_r]]:
		var leg: Node3D = pair[0]; var shin: Node3D = pair[1]; var foot: Node3D = pair[2]
		var thigh_m: Material = leather_m
		var shin_m: Material = leather_m
		var boot_m: Material = leather_m
		var tr_w: float = 0.085 * bw
		if is_skel:
			thigh_m = bone_m; shin_m = bone_m; boot_m = bone_m; tr_w = 0.036
			leg.add_child(MeshKit.capsule(tr_w, 0.46, bone_m, Vector3(0, -0.22, 0)))
			leg.add_child(MeshKit.sphere(tr_w * 1.35, bone_m, Vector3(0, -0.45, 0)))
			shin.add_child(MeshKit.capsule(0.032, 0.46, bone_m, Vector3(0, -0.22, 0)))
			shin.add_child(MeshKit.sphere(0.045, bone_m, Vector3(0, -0.45, 0)))
			foot.add_child(MeshKit.box(Vector3(0.1, 0.06, 0.24), bone_m, Vector3(0, 0.0, 0.07)))
			continue
		if outfit in ["plate", "furs"]:
			thigh_m = metal_m if outfit == "plate" else leather_m
			shin_m = metal_m if outfit == "plate" else leather_m
			boot_m = metal_m if outfit == "plate" else leather_m
		elif outfit == "bare":
			thigh_m = skin_m; shin_m = skin_m; boot_m = leather_m
		elif outfit == "demon":
			thigh_m = skin_m; shin_m = skin_m; boot_m = leather_m
		elif outfit == "robe":
			thigh_m = cloth_dark_m; shin_m = leather_m; boot_m = leather_m
		leg.add_child(MeshKit.capsule(tr_w * 1.1, 0.48, thigh_m, Vector3(0, -0.22, 0)))
		shin.add_child(MeshKit.capsule(tr_w * 0.92, 0.46, shin_m, Vector3(0, -0.22, 0)))
		if outfit == "plate":
			shin.add_child(MeshKit.torus(tr_w * 0.95, tr_w * 1.25, trim_m, Vector3(0, -0.05, 0)))
			shin.add_child(MeshKit.sphere(tr_w * 1.15, metal_m, Vector3(0, -0.32, 0.05), Vector3.ZERO, Vector3(1, 0.9, 1.3)))
		foot.add_child(MeshKit.box(Vector3(0.145 * (0.8 + 0.3 * bw), 0.09, 0.28), boot_m, Vector3(0, 0.0, 0.06)))
		if outfit == "bare" or outfit == "furs" or outfit == "demon":
			shin.add_child(MeshKit.cylinder(tr_w * 1.15, tr_w * 1.25, 0.2, leather_m, Vector3(0, -0.3, 0), Vector3.ZERO, 10))
	# ---------------- hips/pelvis
	if is_skel:
		hips.add_child(MeshKit.box(Vector3(0.26, 0.1, 0.15), bone_m, Vector3(0, 0.0, 0)))
		hips.add_child(MeshKit.box(Vector3(0.3, 0.24, 0.2), cloth_dark_m, Vector3(0, -0.12, 0)))
	else:
		hips.add_child(MeshKit.sphere(0.19 * bw + 0.03, cloth_m if outfit == "robe" else (leather_m if outfit in ["leather", "rags", "furs"] else (skin_m if outfit in ["bare", "demon"] else metal_m)), Vector3(0, -0.01, 0), Vector3.ZERO, Vector3(1.0, 0.7, 0.72)))
		# belt
		hips.add_child(MeshKit.cylinder(0.19 * bw + 0.045, 0.2 * bw + 0.045, 0.085, leather_m, Vector3(0, 0.06, 0), Vector3.ZERO, 14))
		hips.add_child(MeshKit.box(Vector3(0.075, 0.075, 0.03), trim_m, Vector3(0, 0.06, 0.16 * bw + 0.05)))
		if outfit in ["plate", "leather"]:
			# tabard / loin cloth
			var tab_m: Material = cloth_m
			var tab_h: float = 0.5 if outfit == "plate" else 0.34
			hips.add_child(MeshKit.box(Vector3(0.2 + 0.05 * bw, tab_h, 0.025), tab_m, Vector3(0, -tab_h * 0.5 - 0.04, 0.145 * bw + 0.045), Vector3(6, 0, 0)))
			if outfit == "plate":
				hips.add_child(MeshKit.box(Vector3(0.05, tab_h * 0.85, 0.03), trim_m, Vector3(0, -tab_h * 0.5 - 0.04, 0.148 * bw + 0.06), Vector3(6, 0, 0)))
				hips.add_child(MeshKit.box(Vector3(0.16, 0.045, 0.03), trim_m, Vector3(0, -tab_h * 0.28, 0.148 * bw + 0.062), Vector3(6, 0, 0)))
		elif outfit in ["bare", "furs", "demon", "rags"]:
			var kilt_c: Color = _tc(primary_c, tint)
			var kilt_m := MatLib.detail("cloth", kilt_c, 0.95, 0.0, 2.0, 1.4)
			hips.add_child(MeshKit.loft([{"y": -0.02, "rx": 0.2 * bw + 0.03, "rz": 0.15 * bw + 0.03}, {"y": -0.2, "rx": 0.235 * bw + 0.04, "rz": 0.18 * bw + 0.04}, {"y": -0.36, "rx": 0.27 * bw + 0.05, "rz": 0.21 * bw + 0.05}], kilt_m, Vector3.ZERO, Vector3.ZERO, 12, false, true, 2.5, 1.0))
			if outfit == "rags":
				hips.add_child(MeshKit.box(Vector3(0.3, 0.18, 0.2), cloth_dark_m, Vector3(0, -0.08, 0)))
		elif outfit == "robe":
			# skirt (long robe) attached to hips
			hips.add_child(MeshKit.loft([
				{"y": 0.0, "rx": 0.2 * bw + 0.03, "rz": 0.16 * bw + 0.03},
				{"y": -0.3, "rx": 0.26 * bw + 0.05, "rz": 0.21 * bw + 0.04},
				{"y": -0.62, "rx": 0.31 * bw + 0.06, "rz": 0.26 * bw + 0.05},
				{"y": -0.9, "rx": 0.36 * bw + 0.07, "rz": 0.31 * bw + 0.06}], cloth_m, Vector3.ZERO, Vector3.ZERO, 14, false, true, 3.0, 0.8))
			hips.add_child(MeshKit.torus(0.35, 0.37, trim_m, Vector3(0, -0.89, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.86)))
			hips.add_child(MeshKit.box(Vector3(0.03, 0.75, 0.02), trim_m, Vector3(0, -0.48, 0.26 * bw + 0.055), Vector3(-3, 0, 0)))
	# ---------------- torso
	if is_skel:
		torso.add_child(MeshKit.capsule(0.04, 0.5, bone_m, Vector3(0, 0.24, 0)))
		for k in 4:
			var ry: float = 0.1 + k * 0.075
			var rr: float = 0.15 - k * 0.008
			torso.add_child(MeshKit.torus(rr * 0.72, rr, bone_m, Vector3(0, ry, 0.01), Vector3.ZERO, Vector3(1.05, 1.0, 0.68)))
			torso.add_child(MeshKit.sphere(0.05, bone_m, Vector3(0, ry, 0.13)))
		torso.add_child(MeshKit.box(Vector3(0.06, 0.34, 0.04), bone_m, Vector3(0, 0.22, 0.13)))
		torso.add_child(MeshKit.box(Vector3(0.34, 0.06, 0.18), bone_m, Vector3(0, 0.43, 0)))
		# ragged chest cloth / shoulder cloth
		torso.add_child(MeshKit.box(Vector3(0.36, 0.1, 0.2), cloth_dark_m, Vector3(0, 0.44, 0.0)))
		torso.add_child(MeshKit.box(Vector3(0.2, 0.28, 0.03), cloth_dark_m, Vector3(-0.06, 0.24, 0.154), Vector3(0, 0, 12)))
	else:
		var torso_mat: Material = cloth_m
		if outfit == "plate":
			torso_mat = metal_m
		elif outfit in ["bare", "demon", "furs"]:
			torso_mat = skin_m
		elif outfit == "leather":
			torso_mat = leather_m
		elif outfit == "rags":
			torso_mat = cloth_dark_m
		var rr_waist: float = 0.18 * bw + 0.02
		var rr_chest: float = 0.255 * bw + 0.02
		var rr_sh: float = 0.26 * bw + 0.015
		torso.add_child(MeshKit.loft([
			{"y": 0.0, "rx": rr_waist, "rz": rr_waist * 0.72}, {"y": 0.14, "rx": rr_waist + 0.02, "rz": rr_waist * 0.76 + 0.01},
			{"y": 0.32, "rx": rr_chest, "rz": rr_chest * 0.66}, {"y": 0.44, "rx": rr_sh, "rz": rr_sh * 0.58},
			{"y": 0.5, "rx": 0.14 * bw + 0.02, "rz": 0.11 * bw + 0.02}], torso_mat, Vector3.ZERO, Vector3.ZERO, 14, true, false, 2.0, 0.7))
		if outfit == "bare" or outfit == "demon" or outfit == "furs":
			# chest straps / fur vest
			if outfit == "furs":
				torso.add_child(MeshKit.loft([{"y": 0.08, "rx": rr_waist + 0.03, "rz": rr_waist * 0.74 + 0.03}, {"y": 0.34, "rx": rr_chest + 0.03, "rz": rr_chest * 0.68 + 0.03}, {"y": 0.47, "rx": rr_sh + 0.02, "rz": rr_sh * 0.6 + 0.03}], MatLib.detail("cloth", _tc(primary_c, tint), 0.95, 0.0, 2.2, 1.5), Vector3.ZERO, Vector3.ZERO, 12, false, false, 2.0, 0.7))
			torso.add_child(MeshKit.box(Vector3(0.07, 0.6, 0.02), leather_m, Vector3(0, 0.26, rr_chest * 0.68 + 0.01), Vector3(0, 0, 35)))
			torso.add_child(MeshKit.torus(rr_waist + 0.005, rr_waist + 0.035, leather_m, Vector3(0, 0.07, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.78)))
		if outfit == "plate":
			# breastplate highlight & gorget
			torso.add_child(MeshKit.box(Vector3(0.2 * bw, 0.03, 0.02), trim_m, Vector3(0, 0.36, rr_chest * 0.68 + 0.02)))
			torso.add_child(MeshKit.box(Vector3(0.03, 0.22, 0.02), trim_m, Vector3(0, 0.25, rr_chest * 0.68 + 0.022)))
			torso.add_child(MeshKit.torus(0.1, 0.14, trim_m, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.8)))
			# pauldrons
			for s in [-1, 1]:
				torso.add_child(MeshKit.sphere(0.135 * bw + 0.02, metal_m, Vector3(s * (shoulder_x + 0.02), 0.44, 0), Vector3(0, 0, s * -18), Vector3(1.1, 0.82, 1.05)))
				torso.add_child(MeshKit.torus(0.1, 0.125, trim_m, Vector3(s * (shoulder_x + 0.02), 0.48, 0), Vector3(0, 0, s * -18), Vector3(1, 1, 1)))
		elif outfit == "leather":
			for s in [-1, 1]:
				torso.add_child(MeshKit.sphere(0.1 * bw + 0.02, leather_m, Vector3(s * (shoulder_x + 0.005), 0.44, 0), Vector3(0, 0, s * -18), Vector3(1.05, 0.7, 1.0)))
		elif outfit == "robe":
			# shoulder mantle + trim
			torso.add_child(MeshKit.loft([{"y": 0.38, "rx": rr_sh + 0.035, "rz": rr_sh * 0.62 + 0.03}, {"y": 0.48, "rx": 0.17 * bw + 0.03, "rz": 0.13 * bw + 0.03}], cloth_dark_m, Vector3.ZERO, Vector3.ZERO, 12, true, false, 2.0, 0.7))
			torso.add_child(MeshKit.box(Vector3(0.035, 0.42, 0.02), trim_m, Vector3(0, 0.25, rr_chest * 0.68 + 0.012)))
			torso.add_child(MeshKit.sphere(0.05, trim_m, Vector3(0, 0.4, rr_chest * 0.68 + 0.03), Vector3.ZERO, Vector3(1, 1.2, 0.4)))
		if outfit == "demon":
			torso.add_child(MeshKit.torus(rr_waist + 0.02, rr_waist + 0.045, leather_m, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.72)))
			torso.add_child(MeshKit.torus(rr_chest + 0.0, rr_chest + 0.03, trim_m, Vector3(0, 0.34, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.68)))
	# ---------------- arms
	for sideinfo in [[arm_l, fore_l, hand_l, -1], [arm_r, fore_r, hand_r, 1]]:
		var arm: Node3D = sideinfo[0]; var fore: Node3D = sideinfo[1]; var hand: Node3D = sideinfo[2]; var _side: int = sideinfo[3]
		if is_skel:
			arm.add_child(MeshKit.capsule(0.032, 0.32, bone_m, Vector3(0, -0.15, 0)))
			arm.add_child(MeshKit.sphere(0.045, bone_m, Vector3(0, -0.3, 0)))
			fore.add_child(MeshKit.capsule(0.03, 0.32, bone_m, Vector3(0, -0.15, 0)))
			hand.add_child(MeshKit.sphere(0.05, bone_m, Vector3(0, -0.01, 0)))
			continue
		var sleeve_m: Material = cloth_m
		if outfit == "plate" or outfit == "furs":
			sleeve_m = metal_m if outfit == "plate" else leather_m
		elif outfit in ["bare", "demon"]:
			sleeve_m = skin_m
		elif outfit in ["leather", "rags"]:
			sleeve_m = leather_m if outfit == "leather" else cloth_dark_m
		arm.add_child(MeshKit.capsule(0.062 * bw + 0.008, 0.34, sleeve_m, Vector3(0, -0.15, 0)))
		arm.add_child(MeshKit.sphere(0.06 * bw + 0.01, sleeve_m, Vector3(0, -0.3, 0)))
		fore.add_child(MeshKit.capsule(0.052 * bw + 0.006, 0.32, sleeve_m, Vector3(0, -0.15, 0)))
		# bracer / gauntlet
		fore.add_child(MeshKit.cylinder(0.058 * bw + 0.008, 0.066 * bw + 0.01, 0.18, (metal_m if outfit in ["plate", "leather", "furs"] else leather_m), Vector3(0, -0.2, 0)))
		hand.add_child(MeshKit.sphere(0.058 * bw + 0.012, skin_m if outfit in ["bare", "demon", "robe", "furs"] else (metal_m if outfit == "plate" else leather_m), Vector3(0, -0.01, 0)))
	# ---------------- head
	var hs: String = str(spec.get("hair_style", "short"))
	var hd: String = str(spec.get("head", "none"))
	if is_skel:
		head.add_child(MeshKit.sphere(0.135, bone_m, Vector3(0, 0.13, 0.0), Vector3.ZERO, Vector3(0.95, 1.0, 1.0)))
		head.add_child(MeshKit.box(Vector3(0.13, 0.085, 0.12), bone_m, Vector3(0, 0.02, 0.055)))
		head.add_child(MeshKit.sphere(0.036, MatLib.solid(Color(0.02, 0.015, 0.015), 0.5), Vector3(-0.052, 0.14, 0.105)))
		head.add_child(MeshKit.sphere(0.036, MatLib.solid(Color(0.02, 0.015, 0.015), 0.5), Vector3(0.052, 0.14, 0.105)))
		if spec.has("eye_glow"):
			head.add_child(MeshKit.sphere(0.017, eye_m, Vector3(-0.052, 0.14, 0.132)))
			head.add_child(MeshKit.sphere(0.017, eye_m, Vector3(0.052, 0.14, 0.132)))
		head.add_child(MeshKit.box(Vector3(0.03, 0.035, 0.02), MatLib.solid(Color(0.02, 0.015, 0.015), 0.5), Vector3(0, 0.09, 0.125)))
		for k in 4:
			head.add_child(MeshKit.box(Vector3(0.02, 0.045, 0.02), bone_m, Vector3(-0.036 + k * 0.024, 0.0, 0.115)))
	else:
		head.add_child(MeshKit.sphere(0.135, skin_m, Vector3(0, 0.12, 0.0), Vector3.ZERO, Vector3(0.92, 1.02, 0.96)))
		head.add_child(MeshKit.sphere(0.085, skin_m, Vector3(0, 0.035, 0.055), Vector3.ZERO, Vector3(1.0, 0.85, 0.9)))
		for s in [-1, 1]:
			head.add_child(MeshKit.sphere(0.028, skin_m, Vector3(s * 0.125, 0.12, 0.0)))
		# eyes
		if not hd in ["helm", "horned_helm", "hood", "cowl", "hat"]:
			for s in [-1, 1]:
				head.add_child(MeshKit.sphere(0.021, eye_m, Vector3(s * 0.05, 0.14, 0.108)))
			head.add_child(MeshKit.box(Vector3(0.032, 0.05, 0.045), skin_m, Vector3(0, 0.105, 0.128)))  # nose
			head.add_child(MeshKit.box(Vector3(0.07, 0.014, 0.02), skin_m, Vector3(0, 0.035, 0.12)))
		if str(spec.get("ears", false)):
			for s in [-1, 1]:
				head.add_child(MeshKit.cylinder(0.005, 0.045, 0.16, skin_m, Vector3(s * 0.135, 0.2, 0.0), Vector3(0, 0, s * -35), 6))
		# ---- hair
		if hs in ["short", "long", "ponytail", "beard_long"] and not hd in ["helm", "horned_helm", "hood", "cowl", "hat"]:
			head.add_child(MeshKit.sphere(0.148, hair_m, Vector3(0, 0.165, -0.022), Vector3.ZERO, Vector3(1.0, 0.86, 1.02)))
			head.add_child(MeshKit.box(Vector3(0.22, 0.05, 0.14), hair_m, Vector3(0, 0.235, 0.045), Vector3(-12, 0, 0)))
			if hs in ["long", "beard_long"]:
				head.add_child(MeshKit.box(Vector3(0.27, 0.52, 0.13), hair_m, Vector3(0, -0.08, -0.11)))
				for s in [-1, 1]:
					head.add_child(MeshKit.capsule(0.045, 0.42, hair_m, Vector3(s * 0.125, 0.0, -0.02)))
			if hs == "ponytail":
				head.add_child(MeshKit.capsule(0.045, 0.42, hair_m, Vector3(0, 0.02, -0.2), Vector3(20, 0, 0)))
				head.add_child(MeshKit.sphere(0.06, leather_m, Vector3(0, 0.18, -0.14)))
			if hs == "beard_long":
				head.add_child(MeshKit.cylinder(0.02, 0.13, 0.38, hair_m, Vector3(0, -0.13, 0.075), Vector3(8, 0, 0), 8))
				head.add_child(MeshKit.box(Vector3(0.15, 0.035, 0.04), hair_m, Vector3(0, 0.06, 0.125)))
		if hs == "beard_long" and hd in ["hood", "cowl"]:
			head.add_child(MeshKit.cylinder(0.02, 0.12, 0.34, hair_m, Vector3(0, -0.08, 0.08), Vector3(10, 0, 0), 8))
		# ---- headgear
		match hd:
			"hood", "cowl":
				var hood_m: Material = cloth_m if hd == "hood" else cloth_dark_m
				if spec.get("outfit") == "robe" and str(spec.get("primary", "")) == "":
					hood_m = cloth_m
				head.add_child(MeshKit.sphere(0.172, hood_m, Vector3(0, 0.17, -0.025), Vector3.ZERO, Vector3(1.0, 1.08, 1.0)))
				head.add_child(MeshKit.cylinder(0.01, 0.2, 0.3, hood_m, Vector3(0, 0.08, -0.06), Vector3(0, 0, 0), 4))
				head.add_child(MeshKit.cone(0.11, 0.26, hood_m, Vector3(0, 0.36, -0.08), Vector3(-20, 0, 0), 8))
				head.add_child(MeshKit.sphere(0.115, skin_m, Vector3(0, 0.115, 0.052), Vector3.ZERO, Vector3(0.92, 1.0, 0.95)))
				for s in [-1, 1]:
					head.add_child(MeshKit.sphere(0.02, eye_m, Vector3(s * 0.045, 0.135, 0.136)))
				head.add_child(MeshKit.box(Vector3(0.026, 0.04, 0.04), skin_m, Vector3(0, 0.1, 0.148)))
			"helm", "horned_helm":
				head.add_child(MeshKit.sphere(0.158, metal_m, Vector3(0, 0.165, 0.0), Vector3.ZERO, Vector3(0.98, 1.0, 1.04)))
				head.add_child(MeshKit.box(Vector3(0.23, 0.055, 0.05), MatLib.solid(Color(0.01, 0.01, 0.012), 0.4), Vector3(0, 0.13, 0.125)))
				for s in [-1, 1]:
					head.add_child(MeshKit.sphere(0.022, eye_m, Vector3(s * 0.05, 0.14, 0.132)))
				head.add_child(MeshKit.box(Vector3(0.035, 0.2, 0.04), metal_m, Vector3(0, 0.12, 0.145)))
				head.add_child(MeshKit.box(Vector3(0.035, 0.03, 0.26), trim_m, Vector3(0, 0.31, 0.0)))
				head.add_child(MeshKit.torus(0.15, 0.165, trim_m, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.02)))
				if hd == "horned_helm" or spec.has("horns"):
					var hsz: float = float(spec.get("horns", 0.7))
					for s in [-1, 1]:
						head.add_child(MeshKit.cylinder(0.01, 0.055, 0.36 * hsz + 0.16, trim_m, Vector3(s * (0.17 + 0.06 * hsz), 0.3 + 0.08 * hsz, 0.0), Vector3(0, 0, s * -(40 + 20 * hsz)), 8))
			"hat":
				head.add_child(MeshKit.sphere(0.15, hair_m, Vector3(0, 0.165, -0.02), Vector3.ZERO, Vector3(1.0, 0.86, 1.0)))
				head.add_child(MeshKit.cylinder(0.3, 0.3, 0.025, cloth_dark_m, Vector3(0, 0.26, 0), Vector3.ZERO, 16))
				head.add_child(MeshKit.cone(0.14, 0.3, cloth_dark_m, Vector3(0, 0.4, 0), Vector3(0, 0, 0), 12))
				head.add_child(MeshKit.torus(0.14, 0.165, trim_m, Vector3(0, 0.29, 0)))
				for s in [-1, 1]:
					head.add_child(MeshKit.sphere(0.02, eye_m, Vector3(s * 0.05, 0.14, 0.112)))
			"mask":
				head.add_child(MeshKit.sphere(0.15, hair_m, Vector3(0, 0.165, -0.02), Vector3.ZERO, Vector3(1.0, 0.86, 1.0)))
				head.add_child(MeshKit.box(Vector3(0.25, 0.12, 0.14), cloth_dark_m, Vector3(0, 0.05, 0.05)))
				for s in [-1, 1]:
					head.add_child(MeshKit.sphere(0.022, eye_m, Vector3(s * 0.05, 0.15, 0.115)))
		# ---- horns (non-helm)
		if spec.has("horns") and not hd in ["helm", "horned_helm"]:
			var hz: float = float(spec.get("horns", 0.6))
			var horn_c: Color = _tc(spec.get("skin", Color(0.6, 0.55, 0.45)), tint).lightened(0.25)
			var horn_m := MatLib.detail("bone", horn_c, 0.7, 0.0, 1.5, 1.0)
			for s in [-1, 1]:
				head.add_child(MeshKit.cylinder(0.012, 0.05, 0.2 + 0.26 * hz, horn_m, Vector3(s * (0.1 + 0.03 * hz), 0.28 + 0.06 * hz, 0.0), Vector3(0, 0, s * -(30 + 30 * hz)), 8))
	# ---------------- cloak / wings / tail
	if spec.has("cape"):
		var cape_m := MatLib.detail("cloth", _tc(spec["cape"], tint), 0.92, 0.0, 2.0, 1.3)
		var cape := _register_joint(torso, "cape", Vector3(0, 0.46, -0.13), rig)
		cape.add_child(MeshKit.box(Vector3(0.5 * bw + 0.06, 0.95, 0.035), cape_m, Vector3(0, -0.48, -0.02)))
		cape.add_child(MeshKit.box(Vector3(0.56 * bw + 0.08, 0.1, 0.12), cape_m, Vector3(0, 0.02, 0.0)))
	if spec.has("wings"):
		var wc: Color = _tc(spec["wings"]["color"], tint)
		var ws: float = float(spec["wings"]["size"])
		var wmat := MatLib.detail("cloth", wc, 0.85, 0.05, 2.0, 1.2, 0.25 if spec.get("outfit") == "robe" else 1.0)
		for s in [-1, 1]:
			var wing := _register_joint(torso, "wings_l" if s < 0 else "wings_r", Vector3(s * 0.12, 0.42, -0.16), rig)
			# wing: 3 feather segments fanning outwards/up
			for k in 3:
				var ang: float = (0.15 + k * 0.42)
				var ln: float = (1.0 - k * 0.16) * ws
				var base_p := Vector3(s * 0.05, 0.06, -0.02)
				var tip_p := base_p + Vector3(s * cos(ang) * ln, sin(ang) * ln * 0.9, -0.12 * k)
				wing.add_child(MeshKit.limb(base_p, tip_p, 0.025, 0.09, wmat, 6))
			wing.add_child(MeshKit.box(Vector3(ws * 0.9, ws * 0.5, 0.03), wmat, Vector3(s * ws * 0.5, 0.1, -0.08), Vector3(0, 0, s * 28)))
	if spec.has("tail"):
		var tail := _register_joint(hips, "tail", Vector3(0, 0.04, -0.15), rig)
		var tm := MatLib.detail("skin", _tc(spec.get("skin", Color(0.5, 0.3, 0.2)), tint), 0.72, 0.0, 1.5, 1.0)
		tail.add_child(MeshKit.cylinder(0.012, 0.045, 0.7, tm, Vector3(0, -0.15, -0.32), Vector3(55, 0, 0), 7))
		tail.add_child(MeshKit.cone(0.06, 0.16, tm, Vector3(0, -0.46, -0.62), Vector3(150, 0, 0), 6))
	# ---------------- weapons & shields
	_build_weapon(model, spec, hand_r, hand_l)
	_build_offhand(model, spec, fore_l, hand_l, metal_m, trim_m, cloth_m, leather_m, wood_mat())
	if bool(spec.get("quiver", false)):
		var q_m := MatLib.detail("leather", _tc(Color(0.3, 0.22, 0.14), tint), 0.8, 0.0, 1.8, 1.0)
		torso.add_child(MeshKit.cylinder(0.055, 0.045, 0.5, q_m, Vector3(0.12, 0.3, -0.19), Vector3(12, 0, -18), 8))
		for k in 3:
			torso.add_child(MeshKit.cylinder(0.01, 0.01, 0.28, wood_mat(), Vector3(0.16 + k * 0.025, 0.5, -0.24), Vector3(12, 0, -18), 5))
	model.register_meshes(model)
	return model


static func wood_mat() -> StandardMaterial3D:
	return MatLib.detail("leather", Color(0.36, 0.26, 0.16), 0.85, 0.0, 1.6, 1.2)


static func _build_weapon(_model: ActorModel, spec: Dictionary, hand_r: Node3D, hand_l: Node3D) -> void:
	var w: String = str(spec.get("weapon", "none"))
	if w == "none":
		return
	var _tint := Color.WHITE
	var metal_c: Color = spec.get("metal", Color(0.62, 0.64, 0.72))
	var trim_c: Color = spec.get("trim", Color(0.8, 0.66, 0.34))
	var rusty := bool(spec.get("rusty", false))
	var steel := MatLib.detail("rust", Color(0.46, 0.37, 0.3), 0.82, 0.35, 2.0, 1.3) if rusty else MatLib.detail("metal", Color(0.66, 0.68, 0.76).lerp(metal_c, 0.3), 0.32, 0.85, 2.0, 1.0)
	var dark := MatLib.detail("metal", Color(0.2, 0.2, 0.24), 0.5, 0.7, 2.0)
	var gold := MatLib.detail("gold", trim_c, 0.36, 0.85, 2.0)
	var wood := MatLib.detail("leather", Color(0.32, 0.22, 0.13), 0.85, 0.0, 1.8, 1.2)
	var glow_c: Color = spec.get("glow", Color(0.5, 0.75, 1.0))
	var hand := hand_r
	var _bs := 1.0
	if w == "bow":
		hand = hand_l
	if w == "staff" or w == "wand":
		hand = hand_r
	match w:
		"sword", "greatsword", "dagger":
			var L: float = 0.95 if w == "sword" else (1.35 if w == "greatsword" else 0.38)
			var W: float = 0.075 if w == "sword" else (0.1 if w == "greatsword" else 0.055)
			hand.add_child(MeshKit.cylinder(0.024, 0.026, 0.2, wood, Vector3(0, 0.0, 0), Vector3.ZERO, 8))
			hand.add_child(MeshKit.sphere(0.038, gold, Vector3(0, 0.11, 0)))
			hand.add_child(MeshKit.box(Vector3((0.2 if w != "dagger" else 0.15), 0.04, 0.055), gold, Vector3(0, -0.1, 0)))
			hand.add_child(MeshKit.box(Vector3(W, L, 0.022), steel, Vector3(0, -0.12 - L * 0.5, 0)))
			hand.add_child(MeshKit.box(Vector3(W * 0.3, L * 0.86, 0.03), dark, Vector3(0, -0.12 - L * 0.47, 0)))
			hand.add_child(MeshKit.prism(Vector3(W, 0.16, 0.022), steel, Vector3(0, -0.12 - L - 0.08, 0), Vector3(180, 0, 0)))
		"axe", "axe2h":
			var L2: float = 0.8 if w == "axe" else 1.25
			hand.add_child(MeshKit.cylinder(0.024, 0.03, L2, wood, Vector3(0, -L2 * 0.42, 0), Vector3.ZERO, 8))
			var hy: float = -L2 * 0.82
			hand.add_child(MeshKit.box(Vector3(0.05, 0.26, 0.34), steel, Vector3(0, hy, 0.14)))
			hand.add_child(MeshKit.prism(Vector3(0.05, 0.32, 0.14), steel, Vector3(0, hy, 0.32), Vector3(0, 0, 0), 0.5))
			hand.add_child(MeshKit.box(Vector3(0.07, 0.12, 0.09), dark, Vector3(0, hy, 0.0)))
		"mace", "club", "hammer":
			var L3: float = 0.72 if w == "mace" else (0.68 if w == "club" else 0.78)
			hand.add_child(MeshKit.cylinder(0.026, 0.032, L3, wood, Vector3(0, -L3 * 0.42, 0), Vector3.ZERO, 8))
			var hy2: float = -L3 * 0.86
			if w == "mace":
				hand.add_child(MeshKit.sphere(0.085, steel, Vector3(0, hy2, 0)))
				for k in 4:
					var a := k * PI * 0.5
					hand.add_child(MeshKit.cone(0.035, 0.1, steel, Vector3(cos(a) * 0.1, hy2, sin(a) * 0.1), Vector3(sin(a) * 90, 0, -cos(a) * 90), 6))
			elif w == "club":
				hand.add_child(MeshKit.cylinder(0.06, 0.045, 0.34, wood, Vector3(0, hy2, 0), Vector3.ZERO, 8))
				hand.add_child(MeshKit.sphere(0.07, wood, Vector3(0, hy2 - 0.14, 0)))
			else:
				hand.add_child(MeshKit.box(Vector3(0.14, 0.17, 0.34), steel, Vector3(0, hy2, 0)))
				hand.add_child(MeshKit.box(Vector3(0.16, 0.19, 0.05), dark, Vector3(0, hy2, 0.17)))
				hand.add_child(MeshKit.box(Vector3(0.16, 0.19, 0.05), dark, Vector3(0, hy2, -0.17)))
		"spear", "javelin":
			var L4: float = 1.95 if w == "spear" else 1.15
			hand.add_child(MeshKit.cylinder(0.018, 0.02, L4, wood, Vector3(0, L4 * 0.5 - 0.55, 0), Vector3.ZERO, 8))
			hand.add_child(MeshKit.box(Vector3(0.055, 0.26, 0.014), steel, Vector3(0, L4 - 0.45, 0)))
			hand.add_child(MeshKit.prism(Vector3(0.055, 0.16, 0.014), steel, Vector3(0, L4 - 0.24, 0)))
			hand.add_child(MeshKit.box(Vector3(0.045, 0.05, 0.03), gold, Vector3(0, L4 - 0.6, 0)))
		"staff":
			hand.add_child(MeshKit.cylinder(0.026, 0.032, 2.05, wood, Vector3(0, 0.35, 0), Vector3.ZERO, 8))
			hand.add_child(MeshKit.sphere(0.085, MatLib.glow(glow_c, 3.0), Vector3(0, 1.46, 0)))
			hand.add_child(MeshKit.sphere(0.11, MatLib.glow(glow_c, 1.0), Vector3(0, 1.46, 0), Vector3.ZERO, Vector3(1, 1, 1)))
			for s in [-1, 1]:
				hand.add_child(MeshKit.cylinder(0.008, 0.03, 0.22, gold, Vector3(s * 0.07, 1.38, 0), Vector3(0, 0, s * -25), 7))
			hand.add_child(MeshKit.torus(0.03, 0.055, gold, Vector3(0, 1.33, 0)))
			hand.add_child(MeshKit.cone(0.035, 0.12, dark, Vector3(0, -0.72, 0), Vector3(180, 0, 0), 7))
		"wand":
			hand.add_child(MeshKit.cylinder(0.018, 0.024, 0.5, wood, Vector3(0, 0.12, 0), Vector3.ZERO, 8))
			hand.add_child(MeshKit.sphere(0.055, MatLib.glow(glow_c, 3.0), Vector3(0, 0.4, 0)))
			hand.add_child(MeshKit.torus(0.03, 0.05, gold, Vector3(0, 0.33, 0)))
		"bow":
			var wood2 := MatLib.detail("leather", Color(0.3, 0.2, 0.12), 0.8, 0.0, 1.8, 1.2)
			var pts := [Vector3(0, -0.62, -0.14), Vector3(0, -0.34, 0.03), Vector3(0, 0.0, 0.07), Vector3(0, 0.34, 0.03), Vector3(0, 0.62, -0.14)]
			for k in range(4):
				hand.add_child(MeshKit.limb(pts[k], pts[k + 1], 0.022, 0.026, wood2, 6))
			hand.add_child(MeshKit.cylinder(0.006, 0.006, 1.28, MatLib.solid(Color(0.75, 0.72, 0.62), 0.7), Vector3(0, 0.0, -0.14), Vector3.ZERO, 5))
			hand.add_child(MeshKit.cylinder(0.032, 0.034, 0.14, MatLib.detail("leather", Color(0.2, 0.14, 0.1), 0.8), Vector3(0, 0, 0.07)))
		"crossbow":
			hand.add_child(MeshKit.box(Vector3(0.05, 0.7, 0.06), wood, Vector3(0, -0.1, 0.0)))
			hand.add_child(MeshKit.box(Vector3(0.56, 0.05, 0.05), steel, Vector3(0, 0.2, 0.05)))
			hand.add_child(MeshKit.cylinder(0.008, 0.008, 0.56, MatLib.solid(Color(0.75, 0.72, 0.62), 0.7), Vector3(0, 0.0, 0.22), Vector3(0, 0, 90), 5))
		_:
			pass


static func _build_offhand(_model: ActorModel, spec: Dictionary, fore_l: Node3D, _hand_l: Node3D, _metal_m: Material, trim_m: Material, _cloth_m: Material, _leather_m: Material, _wood: Material) -> void:
	var off: String = str(spec.get("offhand", "none"))
	if off == "none" or off == "":
		return
	var tint := Color.WHITE
	var _shield_c: Color = spec.get("primary", Color(0.4, 0.25, 0.15))
	var metal_c: Color = spec.get("metal", Color(0.62, 0.64, 0.72))
	var steel := MatLib.detail("metal", metal_c, 0.4, 0.78, 2.0)
	var rusty := bool(spec.get("rusty", false))
	if rusty:
		steel = MatLib.detail("rust", Color(0.45, 0.36, 0.28), 0.82, 0.35, 2.0, 1.3)
	var face_m := MatLib.detail("leather", _tc(spec.get("primary", Color(0.3, 0.2, 0.14)), tint), 0.85, 0.0, 2.0, 1.2)
	var root := Node3D.new()
	root.position = Vector3(-0.05, -0.2, 0.02)
	root.rotation_degrees = Vector3(90, 0, 0)
	fore_l.add_child(root)
	match off:
		"shield_round":
			root.add_child(MeshKit.cylinder(0.3, 0.3, 0.045, face_m, Vector3.ZERO, Vector3.ZERO, 20))
			root.add_child(MeshKit.torus(0.28, 0.32, steel, Vector3(0, 0.01, 0)))
			root.add_child(MeshKit.sphere(0.08, steel, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1, 0.5, 1)))
			root.add_child(MeshKit.box(Vector3(0.05, 0.02, 0.5), trim_m, Vector3(0, 0.035, 0)))
			root.add_child(MeshKit.box(Vector3(0.5, 0.02, 0.05), trim_m, Vector3(0, 0.035, 0)))
		"shield_small":
			root.add_child(MeshKit.cylinder(0.24, 0.26, 0.045, face_m, Vector3.ZERO, Vector3.ZERO, 16))
			root.add_child(MeshKit.torus(0.23, 0.26, steel, Vector3(0, 0.01, 0)))
			root.add_child(MeshKit.sphere(0.06, steel, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1, 0.5, 1)))
		"shield_kite":
			# kite shield built in XZ plane (since root is rotated): use x width / z height -> map to boxes
			root.add_child(MeshKit.box(Vector3(0.5, 0.05, 0.66), face_m, Vector3(0, 0, 0.12)))
			root.add_child(MeshKit.prism(Vector3(0.5, 0.05, 0.36), face_m, Vector3(0, 0, 0.63), Vector3(0, 90, 0), 0.5))
			root.add_child(MeshKit.box(Vector3(0.54, 0.06, 0.06), steel, Vector3(0, 0.01, -0.16)))
			root.add_child(MeshKit.box(Vector3(0.06, 0.06, 0.86), trim_m, Vector3(0, 0.02, 0.1)))
			root.add_child(MeshKit.box(Vector3(0.42, 0.06, 0.06), trim_m, Vector3(0, 0.02, 0.05)))
			root.add_child(MeshKit.sphere(0.07, steel, Vector3(0, 0.05, 0.05), Vector3.ZERO, Vector3(1, 0.5, 1)))
	# alias model.weapon_type so bow arm logic still works
	pass


# ===========================================================================
# non-humanoid creatures
# ===========================================================================
static func _build_quad(spec: Dictionary, tint: Color, scale_override: float) -> ActorModel:
	var model := ActorModel.new()
	model.kind = "quad"
	var s: float = (float(spec.get("height", 1.0)) * (scale_override if scale_override > 0.0 else 1.0))
	model.scale = Vector3(s, s, s)
	var rig: Dictionary = model.rig
	var body_c: Color = _tc(spec.get("body", Color(0.4, 0.3, 0.22)), tint)
	var fur_m := MatLib.detail("leather", body_c, 0.88, 0.0, 2.0, 1.4)
	var spike_m := MatLib.detail("bone", _tc(spec.get("spike", Color(0.8, 0.76, 0.6)), tint), 0.7, 0.0, 1.5)
	var eye_m := MatLib.glow(spec.get("eye_glow", Color(1, 0.7, 0.3)), 2.4)
	var dark_m := MatLib.detail("leather", body_c.darkened(0.45), 0.88, 0.0, 2.0, 1.4)
	var body := _register_joint(model, "body", Vector3(0, 0.62, 0), rig)
	model.base = {"body_y": 0.62, "scale": s}
	model.extra = {"legs": []}
	body.add_child(MeshKit.sphere(0.36, fur_m, Vector3(0, 0.02, -0.05), Vector3.ZERO, Vector3(0.9, 0.86, 1.4)))
	body.add_child(MeshKit.sphere(0.3, fur_m, Vector3(0, -0.08, -0.02), Vector3.ZERO, Vector3(0.85, 0.6, 1.2)))
	var head := _register_joint(body, "head", Vector3(0, 0.16, 0.42), rig)
	head.add_child(MeshKit.sphere(0.2, fur_m, Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 0.9, 1.1)))
	head.add_child(MeshKit.cone(0.12, 0.26, fur_m, Vector3(0, -0.03, 0.24), Vector3(85, 0, 0), 8))
	for side in [-1, 1]:
		head.add_child(MeshKit.cone(0.075, 0.2, fur_m, Vector3(side * 0.13, 0.18, -0.02), Vector3(0, 0, side * -25), 7))
		head.add_child(MeshKit.sphere(0.035, eye_m, Vector3(side * 0.085, 0.07, 0.17)))
		head.add_child(MeshKit.sphere(0.04, MatLib.solid(Color(0.05, 0.03, 0.03), 0.4), Vector3(side * 0.04, 0.0, 0.3)))
	for k in 8:
		var fx := (k % 2 - 0.5) * 0.32
		var fz := -0.45 + (float(k) / 2.0) * 0.3
		body.add_child(MeshKit.cone(0.055, 0.36, spike_m, Vector3(fx, 0.3, fz), Vector3(fz * -35, 0, fx * -50), 6))
	var tail := _register_joint(body, "tail", Vector3(0, 0.05, -0.5), rig)
	tail.add_child(MeshKit.cylinder(0.02, 0.07, 0.5, dark_m, Vector3(0, 0.05, -0.25), Vector3(70, 0, 0), 6))
	for side in [-1, 1]:
		for fr in [-1, 1]:
			var leg := _register_joint(body, "leg_%d_%d" % [side, fr], Vector3(side * 0.22, -0.18, fr * 0.3), rig)
			leg.add_child(MeshKit.capsule(0.07, 0.42, dark_m, Vector3(0, -0.14, 0)))
			leg.add_child(MeshKit.sphere(0.085, dark_m, Vector3(0, -0.34, 0.02)))
			model.extra.legs.append([leg, 0, fr, side])
	model.register_meshes(model)
	return model


static func _build_spider(spec: Dictionary, tint: Color, scale_override: float) -> ActorModel:
	var model := ActorModel.new()
	model.kind = "spider"
	var s: float = (scale_override if scale_override > 0.0 else 1.0)
	model.scale = Vector3(s, s, s)
	var rig: Dictionary = model.rig
	var body_c: Color = _tc(spec.get("body", Color(0.16, 0.14, 0.17)), tint)
	var shell := bool(spec.get("shell", false))
	var chitin := MatLib.detail("leather", body_c, 0.42 if shell else 0.5, 0.25, 2.2, 1.4)
	var dark := MatLib.detail("leather", body_c.darkened(0.4), 0.45, 0.3, 2.2, 1.4)
	var mark_m := MatLib.glow(spec.get("mark", Color(0.7, 0.25, 0.15)), 0.6)
	var eye_m := MatLib.glow(spec.get("eye_glow", Color(1, 0.4, 0.25)), 2.6)
	var body := _register_joint(model, "body", Vector3(0, 0.78, 0), rig)
	model.base = {"body_y": 0.78, "leg_yaw": 0.3, "leg_spread": 0.95, "scale": s}
	model.extra = {"legs": []}
	var scale_b: float = 1.2 if shell else 1.0
	body.add_child(MeshKit.sphere(0.36 * scale_b, chitin, Vector3(0, 0.08, -0.38 * scale_b), Vector3.ZERO, Vector3(1.15, 0.86, 1.25)))
	body.add_child(MeshKit.sphere(0.24 * scale_b, dark, Vector3(0, 0.0, 0.16), Vector3.ZERO, Vector3(1.0, 0.8, 1.0)))
	if shell:
		body.add_child(MeshKit.box(Vector3(0.05, 0.06, 0.9), dark, Vector3(0, 0.4, -0.38), Vector3(-4, 0, 0)))
	for k in 3:
		body.add_child(MeshKit.sphere(0.045, mark_m, Vector3(0, 0.4 - k * 0.03, -0.1 - k * 0.18)))
	for k in 4:
		var a := (k - 1.5) * 0.09
		body.add_child(MeshKit.sphere(0.026, eye_m, Vector3(a, 0.12, 0.36 * scale_b)))
	for side in [-1, 1]:
		body.add_child(MeshKit.cone(0.035, 0.26, dark, Vector3(side * 0.08, -0.1, 0.32), Vector3(100, 0, side * -15), 6))
	var pairs: int = int(spec.get("leg_pairs", 4))
	for side in [-1, 1]:
		for k in pairs:
			var t := float(k) / float(max(1, pairs - 1)) - 0.5
			var rootp := Vector3(side * 0.16, 0.0, 0.14 + t * 0.5 * (1.0 if not shell else 0.7))
			var j1 := _register_joint(body, "leg_%d_%d" % [side, k], rootp, rig)
			j1.add_child(MeshKit.capsule(0.05, 0.62, dark, Vector3(0, -0.29, 0)))
			var j2 := _register_joint(j1, "leg2_%d_%d" % [side, k], Vector3(0, -0.58, 0), rig)
			j2.add_child(MeshKit.capsule(0.035, 0.72, dark, Vector3(0, -0.34, 0)))
			model.extra.legs.append([j1, j2, side, k])
	model.register_meshes(model)
	return model


static func _build_worm(spec: Dictionary, tint: Color, scale_override: float) -> ActorModel:
	var model := ActorModel.new()
	model.kind = "worm"
	var s: float = (scale_override if scale_override > 0.0 else 1.0) * 1.1
	model.scale = Vector3(s, s, s)
	var body_c: Color = _tc(spec.get("body", Color(0.52, 0.46, 0.32)), tint)
	var belly_c: Color = _tc(spec.get("belly", Color(0.66, 0.6, 0.44)), tint)
	var flesh := MatLib.detail("skin", body_c, 0.7, 0.0, 1.6, 1.3)
	var belly := MatLib.detail("skin", belly_c, 0.7, 0.0, 1.6, 1.3)
	var fang := MatLib.detail("bone", _tc(spec.get("fang", Color(0.86, 0.82, 0.72)), tint), 0.55, 0.0, 1.6)
	var eye_m := MatLib.glow(spec.get("eye_glow", Color(1, 0.8, 0.4)), 2.4)
	var dark := MatLib.solid(Color(0.2, 0.06, 0.06), 0.5)
	model.base = {"scale": s}
	model.extra = {"segments": []}
	for i in 9:
		var seg := Node3D.new()
		seg.name = "seg%d" % i
		model.add_child(seg)
		var f := float(i) / 8.0
		var r: float = 0.2 + 0.12 * sin(f * PI)
		seg.add_child(MeshKit.sphere(r, flesh, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.82, 0.9)))
		seg.add_child(MeshKit.sphere(r * 0.8, belly, Vector3(0, -r * 0.3, 0), Vector3.ZERO, Vector3(0.9, 0.5, 0.86)))
		if i >= 7:
			seg.add_child(MeshKit.box(Vector3(0.1, 0.1, 0.04), dark, Vector3(0, 0.03, r * 0.86)))
		model.extra.segments.append(seg)
	var head_seg: Node3D = model.extra.segments[8]
	head_seg.add_child(MeshKit.sphere(0.035, eye_m, Vector3(-0.1, 0.14, 0.12)))
	head_seg.add_child(MeshKit.sphere(0.035, eye_m, Vector3(0.1, 0.14, 0.12)))
	for side in [-1, 1]:
		head_seg.add_child(MeshKit.cone(0.055, 0.34, fang, Vector3(side * 0.14, -0.05, 0.24), Vector3(95, 0, side * -45), 7))
	model.register_meshes(model)
	return model


static func _build_bird(spec: Dictionary, tint: Color, scale_override: float) -> ActorModel:
	var model := ActorModel.new()
	model.kind = "bird"
	var s: float = (scale_override if scale_override > 0.0 else 1.0) * 1.15
	model.scale = Vector3(s, s, s)
	var rig: Dictionary = model.rig
	var body_c: Color = _tc(spec.get("body", Color(0.36, 0.23, 0.16)), tint)
	var wing_c: Color = _tc(spec.get("wing", Color(0.42, 0.26, 0.18)), tint)
	var feather := MatLib.detail("cloth", body_c, 0.85, 0.0, 3.0, 1.5)
	var wing_m := MatLib.detail("cloth", wing_c, 0.85, 0.0, 3.0, 1.5)
	var dark := MatLib.detail("cloth", body_c.darkened(0.4), 0.85, 0.0, 3.0, 1.5)
	var beak_m := MatLib.detail("bone", _tc(spec.get("beak", Color(0.82, 0.68, 0.3)), tint), 0.45, 0.0, 1.5)
	var eye_m := MatLib.glow(spec.get("eye_glow", Color(1, 0.75, 0.3)), 2.2)
	var body := _register_joint(model, "body", Vector3(0, 2.1, 0), rig)
	model.base = {"body_y": 2.1, "scale": s}
	body.add_child(MeshKit.sphere(0.17, feather, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(0.85, 0.8, 1.4)))
	var head := _register_joint(body, "head", Vector3(0, 0.11, 0.3), rig)
	head.add_child(MeshKit.sphere(0.105, feather, Vector3.ZERO))
	head.add_child(MeshKit.cone(0.055, 0.22, beak_m, Vector3(0, -0.01, 0.16), Vector3(90, 0, 0), 7))
	for side in [-1, 1]:
		head.add_child(MeshKit.sphere(0.022, eye_m, Vector3(side * 0.07, 0.03, 0.06)))
	var tail := _register_joint(body, "tail", Vector3(0, 0.0, -0.22), rig)
	for k in 3:
		tail.add_child(MeshKit.box(Vector3(0.09, 0.025, 0.42), dark, Vector3((k - 1) * 0.06, 0.0, -0.2), Vector3(0, (k - 1) * 16, 0)))
	for side in [-1, 1]:
		var wing := _register_joint(body, "wing_l" if side < 0 else "wing_r", Vector3(side * 0.11, 0.06, 0.02), rig)
		for k in 3:
			wing.add_child(MeshKit.box(Vector3(0.55 - k * 0.08, 0.035, 0.2), wing_m if k < 2 else dark, Vector3(side * (0.34 - k * 0.04), 0.0, -0.12 * k), Vector3(0, side * (k - 1) * 22, 0)))
	model.register_meshes(model)
	return model
