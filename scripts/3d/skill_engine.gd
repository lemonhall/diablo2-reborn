class_name SkillEngine
## Executes hero skills. World provides the combat primitives.

const RADIUS_DIV := 40.0
const RANGE_DIV := 30.0


static func execute(world: World3DGame, _caster: Actor, skill_id: String, lvl: int, vals: Dictionary, at: Vector3, target) -> void:
	var sk: Dictionary = SkillsDB.SKILLS.get(skill_id, {})
	if sk.is_empty():
		return
	var hero: Actor = world.hero
	if hero == null or hero.is_dead:
		return
	var target_actor: Actor = null
	if target != null and is_instance_valid(target) and target is Actor:
		target_actor = target as Actor
	match str(sk["type"]):
		"projectile":
			_projectile(world, hero, skill_id, lvl, vals, at, target_actor)
		"melee":
			_melee(world, hero, skill_id, lvl, vals, at, target_actor)
		"nova":
			_nova(world, hero, skill_id, lvl, vals, at, target_actor)
		"beam":
			_beam(world, hero, skill_id, lvl, vals, at, target_actor)
		"ground":
			_ground(world, hero, skill_id, lvl, vals, at, target_actor)
		"corpse_explode":
			_corpse_explode(world, hero, skill_id, lvl, vals, at, target_actor)
		"buff":
			_buff(world, hero, skill_id, lvl, vals, at, target_actor)
		"curse":
			_curse(world, hero, skill_id, lvl, vals, at, target_actor)
		"summon":
			_summon(world, hero, skill_id, lvl, vals, at, target_actor)
		"teleport":
			_teleport(world, hero, skill_id, lvl, vals, at, target_actor)
		"leap":
			_leap(world, hero, skill_id, lvl, vals, at, target_actor)
		"charge":
			_charge(world, hero, skill_id, lvl, vals, at, target_actor)
		"whirlwind":
			_whirlwind(world, hero, skill_id, lvl, vals, at, target_actor)
		"fear":
			_fear(world, hero, skill_id, lvl, vals, at, target_actor)
		_:
			pass


static func _elem_of(vals: Dictionary) -> String:
	return str(vals.get("element", "magic"))


static func _hero_dmg(world: World3DGame, mult: float, element: String, dmin: float, dmax: float, ed_bonus: float = 0.0) -> Dictionary:
	var dmg: Dictionary = world._hero_outgoing_damage(mult, [])
	if element != "" and element != "phys" and element != "none" and (dmax > 0.0 or dmin > 0.0):
		var ex: Array = dmg.get(element, [0.0, 0.0])
		dmg[element] = [float(ex[0]) + dmin, float(ex[1]) + dmax]
	if ed_bonus != 0.0:
		pass
	return dmg


static func _nearest_enemy(world: World3DGame, to: Vector3, max_dist: float) -> Actor:
	var best: Actor = null
	var bd := max_dist
	for a in world.actors:
		if a == null or not is_instance_valid(a) or a.is_dead or a.team != 2:
			continue
		var d: float = a.dist_to(to)
		if d < bd:
			bd = d
			best = a
	return best


static func _projectile(world: World3DGame, hero: Actor, skill_id: String, _lvl: int, vals: Dictionary, at: Vector3, _target: Actor) -> void:
	var sk: Dictionary = SkillsDB.SKILLS[skill_id]
	var p: Dictionary = sk["params"]
	var element: String = str(vals.get("element", "phys"))
	var dmin: float = float(vals.get("dmg_min", 0.0))
	var dmax: float = float(vals.get("dmg_max", 0.0))
	var mult: float = float(vals.get("mult", 0.0))
	# casters don't use weapon damage: mult == 0.0
	var count: int = int(round(vals.get("count", 1.0)))
	if vals.has("max_count"):
		count = mini(count, int(vals["max_count"]))
	count = clampi(count, 1, 24)
	var proj_fx: String = str(p.get("proj", "arrow"))
	var speed: float = float(p.get("speed", 540.0)) / 17.0
	var max_dist: float = float(p.get("range", 520.0)) / RANGE_DIV
	var spread_deg: float = float(p.get("spread", 0.0))
	var dmg: Dictionary = _hero_dmg(world, mult, element if mult == 0.0 or element in ["magic", "fire", "cold", "lightning", "poison"] else element, dmin, dmax)
	if mult > 0.0:
		# weapon-based projectile (amazon): combine weapon dmg + elemental add
		dmg = world._hero_outgoing_damage(mult, [])
		if element in ["magic", "fire", "cold", "lightning", "poison"] and (dmax > 0.0 or dmin > 0.0):
			var ex: Array = dmg.get(element, [0.0, 0.0])
			dmg[element] = [float(ex[0]) + dmin * (1.0 + world.hero_mastery_bonus(element) / 100.0), float(ex[1]) + dmax * (1.0 + world.hero_mastery_bonus(element) / 100.0)]
	else:
		if element in ["fire", "lightning"]:
			var m: float = 1.0 + world.hero_mastery_bonus(element) / 100.0
			dmin *= m; dmax *= m
		if element == "poison" and float(vals.get("poison_dur", 0.0)) > 0.0:
			var m2: float = 1.0 + world.hero_mastery_bonus("poison") / 100.0
			dmin *= m2; dmax *= m2
		dmg = _hero_dmg(world, 0.0, element, dmin, dmax)
	# 12 vs mult 0 handling: _hero_dmg with mult 0 returns zero phys; remove it
	if mult <= 0.0:
		dmg.erase("phys")
	var explode_radius: float = float(vals.get("explode_radius", 0.0)) / RADIUS_DIV
	var pierce: int = 0
	if vals.has("pierce"):
		var pv = p.get("pierce", 0)
		if pv is Array:
			pierce = int(round(float(vals["pierce"])))
		else:
			pierce = int(round(float(vals["pierce"])))
	if sk["type"] == "projectile" and proj_fx.begins_with("arrow"):
		var pass_pierce: float = float(Game.character["derived"].get("pierce", 0.0))
		if pass_pierce > 0.0 and randf() * 100.0 < pass_pierce:
			pierce += 1
	var opts: Dictionary = {"attack": mult > 0.0, "crit": float(Game.character["derived"].get("crit", 5.0)) if mult > 0.0 else 0.0}
	if vals.get("element", "") == "cold" or str(sk["params"].get("proj", "")).contains("ice"):
		opts["chill"] = float(vals.get("chill", 30.0))
		opts["chill_dur"] = float(vals.get("cold_dur", 2.5))
	if float(vals.get("freeze_dur", 0.0)) > 0.0:
		opts["freeze_dur"] = float(vals["freeze_dur"])
	if float(vals.get("poison_dur", 0.0)) > 0.0:
		opts["poison_dur"] = float(vals["poison_dur"])
	if float(vals.get("slow_pct", 0.0)) > 0.0:
		opts["slow"] = float(vals["slow_pct"])
		opts["slow_dur"] = 2.5
	var from_base: Vector3 = hero.position + Vector3(0, hero.height * 0.62, 0)
	var dir_to: Vector3 = at - hero.position
	dir_to.y = 0.0
	if dir_to.length() < 0.2:
		dir_to = Vector3(0, 0, 1)
	dir_to = dir_to.normalized()
	var base_angle: float = atan2(dir_to.x, dir_to.z)
	var scatter: bool = bool(p.get("scatter", false))
	for i in count:
		var ang: float = base_angle
		if count > 1:
			if scatter:
				ang = base_angle + deg_to_rad(randf_range(-spread_deg * 0.5, spread_deg * 0.5))
			else:
				ang = base_angle + deg_to_rad(lerpf(-spread_deg * 0.5, spread_deg * 0.5, float(i) / float(count - 1)))
		var dirv := Vector3(sin(ang), 0, cos(ang))
		if bool(p.get("spiral", false)):
			ang += deg_to_rad(55.0)
			dirv = Vector3(sin(ang), 0, cos(ang))
		var spawn_delay: float = 0.0
		if scatter and count > 3:
			spawn_delay = 0.03 * i
		if spawn_delay > 0.0:
			var sp_proj := proj_fx; var sp_dir := dirv; var sp_dmg := dmg.duplicate(true); var sp_opts := opts.duplicate(true)
			var sp_from := from_base
			world._schedule(spawn_delay, func():
				world._spawn_projectile(hero, sp_proj, sp_from, null, sp_dmg, sp_opts, sp_dir, max_dist, pierce, explode_radius, bool(vals.get("homing", false)), speed)
			)
		else:
			world._spawn_projectile(hero, proj_fx, from_base, null, dmg, opts, dirv, max_dist, pierce, explode_radius, bool(vals.get("homing", false)), speed)
	# frozen orb shards
	if bool(p.get("shard", false)):
		var shard_n: int = int(round(vals.get("shard_count", 8.0)))
		var shard_min: float = float(vals.get("shard_min", 0.0))
		var shard_max: float = float(vals.get("shard_max", 0.0))
		var interval: float = float(p.get("shard_interval", 0.12))
		var sdmg_base: Dictionary = _hero_dmg(world, 0.0, "cold", shard_min, shard_max)
		sdmg_base.erase("phys")
		var sopts: Dictionary = {"attack": false, "chill": float(vals.get("chill", 50.0)) if false else 50.0, "chill_dur": float(vals.get("cold_dur", 3.0)) if false else float(vals.get("cold_dur", 3.0))}
		for k in shard_n:
			var delay: float = interval * (k + 1)
			world._schedule(delay, func():
				if hero == null or hero.is_dead:
					return
				var a2: float = (base_angle + float(k) * 1.9) + randf_range(-0.2, 0.2)
				var from2: Vector3 = hero.position + dir_to * minf(float(k) * 1.1 + 1.4, 8.0) + Vector3(0, hero.height * 0.6, 0)
				world._spawn_projectile(hero, "ice_orb", from2, null, sdmg_base, sopts, Vector3(sin(a2), 0, cos(a2)), 5.0, 0, 0.0, false, 26.0)
			)
	var sfx := "cast_fire"
	if proj_fx.begins_with("arrow"):
		sfx = "arrow"
	elif proj_fx == "javelin":
		sfx = "swing2"
	elif proj_fx == "ice_orb":
		sfx = "cast_ice"
	elif proj_fx == "lightning_bolt":
		sfx = "cast_light"
	elif proj_fx == "bone_spear" or proj_fx == "tooth":
		sfx = "cast_dark"
	elif proj_fx == "holy_bolt":
		sfx = "cast_holy"
	elif proj_fx == "magic_orb" or proj_fx == "quill":
		sfx = "cast_fire"
	Audio.sfx(sfx, 0.08)


static func _melee(world: World3DGame, hero: Actor, skill_id: String, lvl: int, vals: Dictionary, at: Vector3, target: Actor) -> void:
	if target == null or not is_instance_valid(target) or target.is_dead:
		target = _nearest_enemy(world, at, 3.0)
	if target == null:
		target = _nearest_enemy(world, hero.position, 3.2)
	if target == null:
		world.message.emit("没有目标")
		return
	if hero.dist_to(target.position) > 3.4:
		hero.target = target
		world._hero_move_towards(target.position, true)
		return
	var hits: int = int(round(vals.get("hits", 1.0)))
	hits = clampi(hits, 1, 8)
	for i in hits:
		var hit_target: Actor = target
		if i == 0:
			_melee_hit(world, hero, skill_id, lvl, vals, hit_target)
		else:
			var hit_id: int = hit_target.get_instance_id() if hit_target != null and is_instance_valid(hit_target) else 0
			world._schedule(0.09 * i, func():
				if hero == null or hero.is_dead:
					return
				var tgt: Actor = world._actor_by_id(hit_id)
				if tgt == null or tgt.is_dead:
					tgt = _nearest_enemy(world, at, 3.0)
				if tgt != null:
					hero.face_point(tgt.position)
					if hero.dist_to(tgt.position) < 3.6:
						_melee_hit(world, hero, skill_id, lvl, vals, tgt)
			)


static func _melee_hit(world: World3DGame, hero: Actor, skill_id: String, _lvl: int, vals: Dictionary, target: Actor) -> void:
	if target == null or not is_instance_valid(target) or target.is_dead:
		return
	if hero.dist_to(target.position) > 3.6:
		return
	var _sk: Dictionary = SkillsDB.SKILLS[skill_id]
	var mult: float = float(vals.get("mult", 1.0))
	var element: String = str(vals.get("element", ""))
	var extra: Array = []
	if element == "all3":
		var wd: Array = world.hero_weapon_dmg(mult)
		var add_pct: float = float(vals.get("add_pct", 0.0)) / 100.0
		for el in ["fire", "cold", "lightning"]:
			extra.append([el, float(wd[0]) * add_pct, float(wd[1]) * add_pct])
	elif element in ["fire", "cold", "lightning", "magic", "poison"]:
		if vals.has("add_min") or vals.has("add_max"):
			extra.append([element, float(vals.get("add_min", 0.0)), float(vals.get("add_max", 0.0))])
	var dmg: Dictionary = world._hero_outgoing_damage(mult, extra)
	# add masteries for elemental parts from equipment/skills
	for el2 in ["fire", "lightning"]:
		if dmg.has(el2):
			var mm: float = 1.0 + world.hero_mastery_bonus(el2) / 100.0
			dmg[el2] = [float(dmg[el2][0]) * mm, float(dmg[el2][1]) * mm]
	# berserk: convert physical to magic
	if float(vals.get("magic_pct", 0.0)) > 0.0:
		var pct: float = clampf(float(vals["magic_pct"]), 0.0, 100.0) / 100.0
		if dmg.has("phys"):
			var ph: Array = dmg["phys"]
			var conv: Array = [float(ph[0]) * pct, float(ph[1]) * pct]
			dmg["phys"] = [float(ph[0]) * (1.0 - pct), float(ph[1]) * (1.0 - pct)]
			var mg: Array = dmg.get("magic", [0.0, 0.0])
			dmg["magic"] = [float(mg[0]) + conv[0], float(mg[1]) + conv[1]]
		world._skill_apply_buff("berserk_penalty", {"def_pct": -1000.0}, 2.5)
	if float(vals.get("def_zero", 0.0)) > 0.0 and not vals.has("magic_pct"):
		world._skill_apply_buff("berserk_penalty", {"def_pct": -1000.0}, 2.5)
	var opts: Dictionary = {"attack": true, "crit": float(Game.character["derived"].get("crit", 5.0)), "ar_pct": float(vals.get("ar_pct", 0.0))}
	if float(vals.get("knockback", 0.0)) > 0.0:
		opts["knockback"] = 1.0
	if float(vals.get("self_dmg_pct", 0.0)) > 0.0:
		var self_dmg: float = maxf(1.0, hero.max_hp * float(vals["self_dmg_pct"]) / 100.0)
		world._raw_damage(null, hero, self_dmg, "phys", {"silent": true})
		world._floating_text(hero, "-%d" % int(self_dmg), Color(1.0, 0.3, 0.3), 0.8)
	if float(vals.get("def_pct", 0.0)) > 0.0 and float(vals.get("buff_duration", 0.0)) > 0.0:
		world._skill_apply_buff("concentrate", {"def_pct": float(vals["def_pct"])}, float(vals["buff_duration"]))
	# cold/freeze/poison extras
	if dmg.has("cold") or element == "cold":
		opts["chill"] = 30.0
		opts["chill_dur"] = 2.0
	if element == "poison" and float(vals.get("poison_dur", 0.0)) > 0.0:
		opts["poison_dur"] = float(vals["poison_dur"])
	world._apply_damage(hero, target, dmg, opts)
	# on-hit AoE lightning (charged strike / lightning strike)
	if float(vals.get("aoe_radius", 0.0)) > 0.0 and not target.is_dead:
		var ar: float = float(vals["aoe_radius"]) / RADIUS_DIV
		var am_in: float = float(vals.get("aoe_min", 0.0)); var am_ax: float = float(vals.get("aoe_max", 0.0))
		var mm2: float = 1.0 + world.hero_mastery_bonus("lightning") / 100.0
		world._fx_nova_visual(target.position, ar, Color(1.0, 0.95, 0.5), "lightning")
		world._aoe_damage(hero, target.position, ar, {"lightning": [am_in * mm2, am_ax * mm2]}, {"attack": false, "auto_hit": true}, [2])
		# exclude main target double-dip? harmless
		Audio.sfx("lightning", 0.1, -10.0)


static func _nova(world: World3DGame, hero: Actor, skill_id: String, _lvl: int, vals: Dictionary, _at: Vector3, _target: Actor) -> void:
	var element: String = str(vals.get("element", "lightning"))
	if skill_id == "static_field":
		world._fx_nova_visual(hero.position, float(vals["radius"]) / RADIUS_DIV, Color(0.6, 0.75, 1.0), "lightning")
		world._add_ground_fx({"pos": hero.position, "radius": float(vals["radius"]) / RADIUS_DIV, "duration": 0.12, "tick": 0.1, "first_tick": 0.0,
			"dmg": {}, "src": hero, "team": 0, "element": "lightning", "mode": "static", "pct_hp": float(vals["pct_hp"]), "pulse_fx": false})
		Audio.sfx("lightning", 0.08, -8.0)
		return
	var radius_m: float = float(vals["radius"]) / RADIUS_DIV
	var dmin: float = float(vals.get("dmg_min", 0.0)); var dmax: float = float(vals.get("dmg_max", 0.0))
	var mm: float = 1.0 + world.hero_mastery_bonus(element) / 100.0
	if skill_id == "war_cry":
		mm = 1.0
	var dmg: Dictionary = {element: [dmin * mm, dmax * mm]}
	var opts: Dictionary = {"attack": false, "auto_hit": true}
	if element == "cold":
		opts["chill"] = float(vals.get("slow_pct", 35.0))
		opts["chill_dur"] = float(vals.get("cold_dur", 2.5))
	if element == "poison":
		opts["poison_dur"] = float(vals.get("poison_dur", 3.0))
	if float(vals.get("stun", 0.0)) > 0.0:
		opts["stun_dur"] = float(vals["stun"])
	world._fx_nova_visual(hero.position, radius_m, world._element_color(element), element)
	world._aoe_damage(hero, hero.position, radius_m, dmg, opts, [2])
	Audio.sfx("frost" if element == "cold" else ("lightning" if element == "lightning" else ("cast_dark" if element == "poison" else "cast_fire")), 0.08)


static func _beam(world: World3DGame, hero: Actor, skill_id: String, _lvl: int, vals: Dictionary, at: Vector3, target: Actor) -> void:
	var max_range: float = float(vals.get("range", 500.0)) / RANGE_DIV
	if target == null or not is_instance_valid(target) or target.is_dead:
		target = _nearest_enemy(world, at, 3.0)
	if target == null:
		world.message.emit("没有目标")
		return
	if hero.dist_to(target.position) > max_range + 1.0:
		world.message.emit("目标太远")
		return
	var element: String = str(vals.get("element", "lightning"))
	var dmin: float = float(vals.get("dmg_min", 0.0)); var dmax: float = float(vals.get("dmg_max", 0.0))
	var mm: float = 1.0 + world.hero_mastery_bonus(element) / 100.0
	var dmg: Dictionary = {element: [dmin * mm, dmax * mm]}
	var chain: int = 1 + int(round(vals.get("chain", 0.0)))
	if skill_id == "fist_of_heavens":
		chain = 1
	var hit_set: Dictionary = {}
	var cur: Actor = target
	var fromv: Vector3 = hero.position + Vector3(0, hero.height * 0.7, 0)
	for _i in chain:
		if cur == null or not is_instance_valid(cur) or cur.is_dead:
			break
		hit_set[cur.get_instance_id()] = true
		var tov: Vector3 = cur.position + Vector3(0, cur.height * 0.55, 0)
		world._draw_beam(fromv, tov, world._element_color(element), 0.16)
		# zigzag extra
		if element == "lightning":
			var mid: Vector3 = (fromv + tov) * 0.5 + Vector3(randf_range(-0.6, 0.6), 0.3, randf_range(-0.6, 0.6))
			world._draw_beam(fromv, mid, world._element_color(element), 0.09)
			world._draw_beam(mid, tov, world._element_color(element), 0.09)
		world._apply_damage(hero, cur, dmg, {"attack": false, "auto_hit": true})
		if skill_id == "fist_of_heavens" or float(vals.get("explode_radius", 0.0)) > 0.0:
			var er: float = float(vals.get("explode_radius", 160.0)) / RADIUS_DIV
			var bmin: float = float(vals.get("bolt_min", 0.0)) * mm; var bmax: float = float(vals.get("bolt_max", 0.0)) * mm
			world._fx_nova_visual(cur.position, er, Color(1.0, 0.92, 0.5), "holy")
			world._aoe_damage(hero, cur.position, er, {"lightning": [bmin, bmax]}, {"attack": false, "auto_hit": true}, [2])
		fromv = tov
		# next chain target
		var next: Actor = null
		var bd := 6.5
		for a in world.actors:
			if a == null or not is_instance_valid(a) or a.is_dead or a.team != 2 or hit_set.has(a.get_instance_id()):
				continue
			var d: float = a.dist_to(cur.position)
			if d < bd:
				bd = d; next = a
		cur = next
	Audio.sfx("lightning", 0.08, -4.0)
	world._shake(0.2, 0.2)


static func _ground(world: World3DGame, hero: Actor, skill_id: String, _lvl: int, vals: Dictionary, at: Vector3, _target: Actor) -> void:
	var element: String = str(vals.get("element", "fire"))
	var mm: float = 1.0 + world.hero_mastery_bonus(element) / 100.0
	var dmin: float = float(vals.get("dmg_min", 0.0)) * mm; var dmax: float = float(vals.get("dmg_max", 0.0)) * mm
	var opts: Dictionary = {"attack": false, "auto_hit": true}
	if element == "cold":
		opts["chill"] = float(vals.get("slow_pct", 40.0))
		opts["chill_dur"] = float(vals.get("cold_dur", 2.0))
	if skill_id == "fire_wall":
		# line of fire in front of the caster toward cursor
		var dirv: Vector3 = at - hero.position
		dirv.y = 0.0
		if dirv.length() < 0.5:
			dirv = -hero.transform.basis.z
		dirv = dirv.normalized()
		var perp := Vector3(-dirv.z, 0, dirv.x)
		var radius_m: float = maxf(1.0, float(vals.get("radius", 46.0)) / RADIUS_DIV)
		var _length_m: float = float(vals.get("growth", 150.0)) / RADIUS_DIV
		for k in 4:
			var off_t: float = (float(k) - 1.5) * radius_m * 1.15
			var gpos: Vector3 = hero.position + dirv * (radius_m + 1.4) + perp * off_t
			if not world._tile_free(int(gpos.x / world.CELL), int(gpos.z / world.CELL)):
				continue
			var node: Node3D = world._fx_ground_visual("fire_patch", gpos, radius_m, Color(1.0, 0.45, 0.15), float(vals["duration"]))
			world._add_ground_fx({"pos": gpos, "radius": radius_m, "duration": float(vals["duration"]), "tick": float(vals["tick"]), "first_tick": 0.15,
				"dmg": {"fire": [dmin, dmax]}, "opts": opts, "src": hero, "team": 0, "element": "fire", "node": node, "pulse_fx": false})
		Audio.sfx("cast_fire", 0.08)
		return
	if skill_id == "meteor":
		var radius2: float = float(vals["radius"]) / RADIUS_DIV
		var delay: float = float(vals.get("delay", 1.0))
		# telegraph ring
		var ring_mi := MeshInstance3D.new()
		ring_mi.mesh = MeshKit.ring_mesh(radius2 * 0.94, radius2, 48)
		ring_mi.material_override = MatLib.additive(Color(1.0, 0.4, 0.1, 0.6), 1.2)
		world.fx_root.add_child(ring_mi)
		ring_mi.position = at + Vector3(0, 0.1, 0)
		var ring_id: int = ring_mi.get_instance_id()
		world._schedule(delay, func():
			var rm = instance_from_id(ring_id)
			if rm != null and is_instance_valid(rm):
				rm.queue_free()
			var dmg2: Dictionary = {"fire": [dmin, dmax]}
			world._fx_explosion(at, radius2, Color(1.0, 0.5, 0.15), "fire")
			world._aoe_damage(hero, at, radius2, dmg2, opts, [2])
			Audio.sfx("explosion", 0.08)
			world._shake(0.4, 0.3)
			var burn_min: float = float(vals.get("burn_min", 0.0)) * mm; var burn_max: float = float(vals.get("burn_max", 0.0)) * mm
			var node3: Node3D = world._fx_ground_visual("fire_patch", at, radius2 * 0.8, Color(1.0, 0.45, 0.15), float(vals.get("burn_dur", 2.0)))
			world._add_ground_fx({"pos": at, "radius": radius2 * 0.85, "duration": float(vals.get("burn_dur", 2.0)), "tick": 0.35, "first_tick": 0.2,
				"dmg": {"fire": [burn_min, burn_max]}, "opts": opts, "src": hero, "team": 0, "element": "fire", "node": node3, "pulse_fx": false})
		)
		Audio.sfx("cast_fire", 0.08)
		return
	if skill_id == "blizzard":
		var radius3: float = float(vals["radius"]) / RADIUS_DIV
		var dur: float = float(vals.get("duration", 4.0))
		var node4: Node3D = world._fx_ground_visual("blizzard", at, radius3, Color(0.6, 0.85, 1.0), dur)
		world._add_ground_fx({"pos": at, "radius": radius3, "duration": dur, "tick": float(vals.get("tick", 0.25)), "first_tick": 0.1,
			"dmg": {"cold": [dmin, dmax]}, "opts": opts, "src": hero, "team": 0, "element": "cold", "node": node4, "pulse_fx": true})
		Audio.sfx("frost", 0.08)
		return


static func _corpse_explode(world: World3DGame, hero: Actor, _skill_id: String, _lvl: int, vals: Dictionary, at: Vector3, _target: Actor) -> void:
	var corpse: Actor = null
	var bd := 3.2
	for c in world.corpses:
		if c == null or not is_instance_valid(c) or not c.is_dead:
			continue
		var d: float = c.dist_to(at)
		if d < bd and c.team == 2:
			bd = d; corpse = c
	if corpse == null:
		world.message.emit("附近没有可引爆的尸体")
		return
	var cpos: Vector3 = corpse.position
	var radius_m: float = float(vals["radius"]) / RADIUS_DIV
	var pct: float = float(vals["pct_hp"])
	world.corpses.erase(corpse)
	world.actors.erase(corpse)
	world._fx_explosion(cpos, radius_m, Color(1.0, 0.5, 0.15), "fire")
	world._add_ground_fx({"pos": cpos, "radius": radius_m, "duration": 0.12, "tick": 0.1, "first_tick": 0.0,
		"dmg": {"fire": [float(vals.get("dmg_min", 0.0)) * 1.0, float(vals.get("dmg_max", 0.0)) * 1.0]}, "opts": {}, "src": hero, "team": 0,
		"element": "fire", "mode": "corpse", "pct_hp": pct, "pulse_fx": false})
	Audio.sfx("explosion", 0.06)
	world._shake(0.35, 0.25)
	corpse.queue_free()


static func _buff(world: World3DGame, hero: Actor, skill_id: String, _lvl: int, vals: Dictionary, _at: Vector3, _target: Actor) -> void:
	var mods: Dictionary = {}
	for k in ["def_pct", "def_flat", "block", "ar_pct", "ias", "dmg_pct"]:
		if vals.has(k) and float(vals[k]) != 0.0:
			mods[k] = float(vals[k])
	if float(vals.get("def_flat", 0.0)) != 0.0:
		mods["def"] = float(vals["def_flat"])
	if float(vals.get("life_pct", 0.0)) > 0.0:
		mods["life_pct"] = float(vals["life_pct"])
	if float(vals.get("mana_pct", 0.0)) > 0.0:
		mods["mana_pct"] = float(vals["mana_pct"])
	var duration: float = float(vals.get("duration", 30.0))
	var absorb: float = float(vals.get("absorb", 0.0))
	world._skill_apply_buff(skill_id, mods, duration, absorb)
	# chill attackers for frozen armor: store a flag via statuses on hero for attackers? simple: add "frozen_armor" buff marker
	if float(vals.get("chill_attackers", 0.0)) > 0.0:
		hero.buffs[skill_id]["chill_attackers"] = float(vals["chill_attackers"])
	var col := Color(0.55, 0.8, 1.0)
	if skill_id in ["shout", "battle_orders", "battle_command"]:
		col = Color(1.0, 0.8, 0.45)
	elif skill_id == "holy_shield":
		col = Color(1.0, 0.88, 0.5)
	world._fx_nova_visual(hero.position, 1.8, col, "holy" if col.r > 0.9 else "cold")
	Audio.sfx("shout" if skill_id in ["shout", "battle_orders"] else ("cast_holy" if skill_id == "holy_shield" else "cast_ice"), 0.06, -6.0)
	if skill_id == "battle_orders":
		# refresh hp/mana to new max
		Game.recalc_stats()
		hero.max_hp = float(Game.character["derived"]["life"])
		hero.max_mana = float(Game.character["derived"]["mana"])
		world._heal_hero(hero.max_hp * 0.12)
	elif skill_id == "bone_armor":
		pass


static func _curse(world: World3DGame, _hero: Actor, skill_id: String, _lvl: int, vals: Dictionary, at: Vector3, _target: Actor) -> void:
	var radius_m: float = float(vals.get("radius", 360.0)) / RADIUS_DIV
	var dur: float = float(vals.get("duration", 10.0))
	var hit := 0
	var col := Color(0.6, 0.3, 0.8)
	for a in world.actors:
		if a == null or not is_instance_valid(a) or a.is_dead or a.team != 2:
			continue
		if a.dist_to(at) > radius_m + a.radius:
			continue
		hit += 1
		if skill_id == "inner_sight":
			world._apply_status(a, "sight", dur, float(vals.get("enemy_def_pct", 0.0)))
		elif skill_id == "amplify_damage":
			world._apply_status(a, "amp", dur, float(vals.get("dmg_taken_pct", 0.0))); col = Color(0.8, 0.2, 0.2)
		elif skill_id == "weaken":
			world._apply_status(a, "weaken", dur, float(vals.get("enemy_dmg_pct", 0.0))); col = Color(0.6, 0.5, 0.75)
		elif skill_id == "iron_maiden":
			world._apply_status(a, "iron", dur, float(vals.get("thorns_pct", 0.0))); col = Color(0.8, 0.3, 0.4)
		elif skill_id == "life_tap":
			world._apply_status(a, "lifetap", dur, float(vals.get("life_leech_pct", 0.0))); col = Color(0.8, 0.15, 0.2)
		elif skill_id == "decrepify":
			world._apply_status(a, "decrepify", dur, float(vals.get("slow_pct", 0.0)))
			world._apply_status(a, "decrepify_dmg", dur, float(vals.get("enemy_dmg_pct", 0.0)))
			world._apply_status(a, "decrepify_taken", dur, float(vals.get("dmg_taken_pct", 0.0)))
			col = Color(0.5, 0.55, 0.3)
		elif skill_id == "lower_resist":
			world._apply_status(a, "lowerres", dur, float(vals.get("res_reduce", 0.0)))
			world._apply_status(a, "sight", dur, float(vals.get("enemy_def_pct", 0.0)))
			col = Color(0.6, 0.25, 0.85)
		elif skill_id == "battle_cry":
			world._apply_status(a, "weaken", dur, float(vals.get("enemy_dmg_pct", 0.0)))
			world._apply_status(a, "sight", dur, float(vals.get("enemy_def_pct", 0.0)))
			col = Color(0.5, 0.55, 0.9)
	world._fx_nova_visual(at, radius_m, col, "magic")
	Audio.sfx("cast_dark" if skill_id != "battle_cry" else "shout", 0.08, -5.0)
	if hit == 0:
		world.message.emit("诅咒没有影响任何敌人")


static func _summon(world: World3DGame, hero: Actor, _skill_id: String, lvl: int, vals: Dictionary, _at: Vector3, _target: Actor) -> void:
	var kind: String = str(vals.get("kind", "skeleton"))
	var max_count: int = int(round(vals.get("max_count", 1.0)))
	if kind == "revive":
		max_count = int(round(vals.get("count", 1.0)))
	if kind == "valkyrie":
		max_count = 1
	if kind == "golem":
		max_count = 1
	var current := 0
	for a in world.actors:
		if a != null and is_instance_valid(a) and a.team == 1 and a.ally_kind == kind and not a.is_dead:
			current += 1
	if current >= max_count:
		world.message.emit("召唤物已达上限")
		return
	var pos: Vector3 = world._find_nearby_free(hero.position, 1.9)
	var a2: Actor = world._make_ally(kind, pos, lvl)
	if a2 == null:
		return
	var hp: float = float(vals.get("hp", 40.0))
	var dmin: float = float(vals.get("dmg_min", 3.0))
	var dmax: float = float(vals.get("dmg_max", 7.0))
	if kind == "skeleton":
		var m: float = 1.0 + float(Game.character["derived"].get("skeleton_mastery", 0.0)) / 100.0
		hp *= m; dmin *= m; dmax *= m
	elif kind == "golem":
		var m2: float = 1.0 + float(Game.character["derived"].get("golem_mastery", 0.0)) / 100.0
		hp *= m2; dmin *= m2; dmax *= m2
	a2.max_hp = hp * (1.0 + 0.12 * float(lvl - 1))
	a2.hp = a2.max_hp
	a2.dmg = [dmin * (1.0 + 0.08 * float(lvl - 1)), dmax * (1.0 + 0.08 * float(lvl - 1))]
	a2.defense = float(vals.get("def", 20.0))
	a2.ar = float(vals.get("ar", 40.0)) + float(lvl) * 10.0
	a2.level = hero.level
	a2.ally_expire = float(vals.get("duration", 90.0))
	a2.base_speed = float(vals.get("speed", 135.0)) / 40.0
	a2.speed = a2.base_speed
	a2.attack_cd_base = 1.25
	if kind == "revive":
		a2.attack_cd_base = 1.1
	if kind == "golem":
		a2.set_meta("slow_hit", float(vals.get("slow_pct", 20.0)))
	world._fx_nova_visual(pos, 1.5, Color(0.5, 0.85, 0.55) if kind == "skeleton" else Color(0.75, 0.65, 0.5), "poison")
	Audio.sfx("cast_dark", 0.08, -6.0)


static func _teleport(world: World3DGame, hero: Actor, _skill_id: String, _lvl: int, vals: Dictionary, at: Vector3, _target: Actor) -> void:
	var max_r: float = float(vals.get("range", 1000.0)) / RANGE_DIV
	var d: Vector3 = at - hero.position
	d.y = 0.0
	if d.length() > max_r:
		d = d.normalized() * max_r
	var dest: Vector3 = hero.position + d
	var t: Vector2i = world.world_to_tile(dest)
	if not world._tile_free(t.x, t.y):
		t = world._nearest_free_tile(t, 20)
	dest = world.tile_center(t.x, t.y)
	world._fx_explosion(hero.position, 1.2, Color(0.6, 0.45, 1.0), "magic")
	hero.position = dest
	hero.path.clear()
	world._fx_explosion(dest, 1.4, Color(0.6, 0.45, 1.0), "magic")
	Audio.sfx("levitate", 0.06, -4.0)


static func _leap(world: World3DGame, hero: Actor, _skill_id: String, _lvl: int, vals: Dictionary, at: Vector3, _target: Actor) -> void:
	var max_r: float = float(vals.get("max_range", 440.0)) / 22.0
	var d: Vector3 = at - hero.position
	d.y = 0.0
	if d.length() > max_r:
		d = d.normalized() * max_r
	var dest: Vector3 = hero.position + d
	var t: Vector2i = world.world_to_tile(dest)
	if not world._tile_free(t.x, t.y):
		t = world._nearest_free_tile(t, 12)
	dest = world.tile_center(t.x, t.y)
	hero.path.clear()
	Audio.sfx("swing3", 0.05)
	world._schedule(0.18, func():
		if hero == null or hero.is_dead:
			return
		hero.position = dest
		var radius_m: float = float(vals.get("radius", 160.0)) / RADIUS_DIV
		world._fx_explosion(dest, radius_m, Color(0.9, 0.75, 0.5), "fire")
		world._aoe_damage(hero, dest, radius_m, {"phys": [1.0, 3.0]}, {"attack": false, "auto_hit": true, "knockback": 1.2, "stun_dur": 0.7}, [2])
		world._shake(0.35, 0.25)
		Audio.sfx("hit3", 0.08)
	)


static func _charge(world: World3DGame, hero: Actor, skill_id: String, _lvl: int, vals: Dictionary, at: Vector3, target: Actor) -> void:
	if target == null or not is_instance_valid(target) or target.is_dead:
		target = _nearest_enemy(world, at, 4.0)
	if target == null:
		world.message.emit("没有目标")
		return
	if hero.dist_to(target.position) > float(vals.get("max_range", 520.0)) / RANGE_DIV + 2.0:
		world.message.emit("目标太远")
		return
	world.start_hero_charge(target, vals, skill_id)


static func _whirlwind(world: World3DGame, hero: Actor, skill_id: String, lvl: int, vals: Dictionary, at: Vector3, _target: Actor) -> void:
	var d: Vector3 = at - hero.position
	d.y = 0.0
	if d.length() < 0.2:
		d = -hero.transform.basis.z
	world.start_hero_whirlwind(vals, skill_id, lvl, d.normalized())
	Audio.sfx("whirl", 0.08, -3.0)


static func _fear(world: World3DGame, hero: Actor, _skill_id: String, _lvl: int, vals: Dictionary, _at: Vector3, _target: Actor) -> void:
	var radius_m: float = float(vals.get("radius", 260.0)) / RADIUS_DIV
	var dur: float = float(vals.get("duration", 4.0))
	for a in world.actors:
		if a == null or not is_instance_valid(a) or a.is_dead or a.team != 2:
			continue
		if a.dist_to(hero.position) <= radius_m + a.radius:
			if a.boss or a.unique:
				continue
			world._apply_status(a, "fear", dur, 0.0)
			a.flee_t = maxf(a.flee_t, dur)
			a.path.clear()
	world._fx_nova_visual(hero.position, radius_m, Color(0.85, 0.85, 0.95), "magic")
	Audio.sfx("shout", 0.08, -4.0)
