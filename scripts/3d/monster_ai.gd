class_name MonsterAI
## Enemy AI + special abilities.

const SPECIAL_ACTIVE := ["fire_nova", "cold_nova", "poison_nova", "lightning_beam", "poison_bolt", "summon_zombies", "summon_spiders",
	"summon_mummies", "summon_ghosts", "summon_doom_knights", "summon_succubi", "summon_enslaved", "summon_rogues", "teleport",
	"charge", "fire_arrows", "skull_projectiles", "mana_burn_nova", "resurrect"]
const SUMMON_MAP := {"summon_zombies": "zombie", "summon_spiders": "giant_spider", "summon_mummies": "mummy", "summon_ghosts": "ghost",
	"summon_doom_knights": "doom_knight", "summon_succubi": "succubus", "summon_enslaved": "enslaved", "summon_rogues": "rogue_hunter"}


static func update(world: World3DGame, a: Actor, delta: float) -> void:
	var hero: Actor = world.hero
	if hero == null or world.in_town:
		a.path.clear()
		return
	# cooldown bookkeeping
	for k in a.cooldowns.keys():
		a.cooldowns[k] = float(a.cooldowns[k]) - delta
		if float(a.cooldowns[k]) <= 0.0:
			a.cooldowns.erase(k)
	# frozen aura style passive: chills the hero and any nearby ally
	if a.abilities.has("freeze_aura"):
		a.cooldowns["fa"] = float(a.cooldowns.get("fa", 0.0)) - delta
		if float(a.cooldowns["fa"]) <= 0.0:
			a.cooldowns["fa"] = 1.0
			for o in _targets_of(world):
				if a.dist_to(o.position) < 6.5:
					world._apply_status(o, "chill", 1.4, 25.0)
	# current threat (hero is the fallback for flee / fear directions)
	var cur: Actor = _valid_target(a.target)
	if cur == null:
		cur = hero
	# fear / fleeing
	if a.has_status("fear") or a.flee_t > 0.0:
		var away: Vector3 = a.position - cur.position
		away.y = 0.0
		if away.length() < 0.5:
			away = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
		var dest: Vector3 = a.position + away.normalized() * 6.0
		var t := world.world_to_tile(dest)
		if not world._tile_free(t.x, t.y):
			t = world._nearest_free_tile(t, 12)
		a.repath_t -= delta
		if a.repath_t <= 0.0 or a.path.is_empty():
			a.repath_t = 0.45
			world._move_actor_to(a, world.tile_center(t.x, t.y), true)
		return
	# fallen flee when hurt
	if a.abilities.has("flee") and a.hp < a.max_hp * 0.35 and a.flee_t <= 0.0 and not a.boss and not a.unique:
		if randf() < 0.5 * delta:
			a.flee_t = 2.6
	elif a.abilities.has("flee") and a.flee_t <= 0.0 and a.target == null and hero.dist_to(a.position) < 3.0:
		if randf() < 0.4 * delta:
			a.flee_t = 1.5
	if a.aggro_cd > 0.0:
		a.aggro_cd -= delta
	# validate the current target, otherwise pick the nearest enemy (hero / allies)
	var tgt: Actor = _valid_target(a.target)
	if tgt == null:
		a.target = null
		if a.aggro_cd <= 0.0:
			var cand: Actor = _nearest_target(world, a, a.aggro_range)
			if cand != null and (a.boss or _has_los(world, a.position, cand.position)):
				tgt = cand
				a.target = tgt
				if a.state == "idle":
					a.state = "chase"
					_alert_pack(world, a, tgt)
					if a.model and a.model.kind == "humanoid":
						Audio.sfx("growl1" if randf() < 0.5 else "growl2", 0.15, -16.0)
	if tgt == null:
		a.path.clear()
		if a.state != "idle":
			a.state = "idle"
		return
	if a.state == "idle":
		a.state = "chase"
	var dh: float = a.dist_to(tgt.position)
	# give up once lured too far from home, then calm down before re-aggroing
	var leash: float = 20.0
	if a.boss:
		leash = 80.0
	elif a.unique or a.champion:
		leash = 26.0
	if a.dist_to(a.home) > leash:
		a.state = "idle"
		a.target = null
		a.path.clear()
		a.repath_t = 0.0
		a.aggro_cd = 2.5
		return
	# specials
	a.special_t -= delta
	if a.special_t <= 0.0 and not a.abilities.is_empty() and dh < 15.0 and a.can_act():
		a.special_t = randf_range(1.8, 3.6)
		_try_special(world, a, tgt)
	# normal attack AI
	if not a.can_act():
		if a.model:
			a.model.set_move(0.0)
		return
	if a.is_ranged:
		var ideal: float = minf(a.attack_range * 0.85, 10.0)
		if dh > ideal or not _has_los(world, a.position, tgt.position):
			a.repath_t -= delta
			if a.repath_t <= 0.0 or a.path.is_empty():
				a.repath_t = 0.45
				world._move_actor_to(a, tgt.position, true)
		else:
			a.path.clear()
			a.face_point(tgt.position)
			if a.attack_cd <= 0.0:
				_monster_ranged_attack(world, a, tgt)
	else:
		var reach: float = 1.7 + (a.radius) * 0.6
		if a.boss:
			reach += 1.2
		if dh > reach:
			a.repath_t -= delta
			if a.repath_t <= 0.0 or a.path.is_empty():
				a.repath_t = 0.36
				world._move_actor_to(a, tgt.position, true)
		else:
			a.path.clear()
			a.face_point(tgt.position)
			if a.attack_cd <= 0.0:
				_monster_melee_attack(world, a, tgt)


static func _valid_target(t) -> Actor:
	if t != null and t is Actor and is_instance_valid(t) and not t.is_dead and (t.team == 0 or t.team == 1):
		return t
	return null


static func _targets_of(world: World3DGame) -> Array:
	# the hero plus every living friendly actor (summons, mercenary)
	var out: Array = []
	var h: Actor = world.hero
	if h != null and is_instance_valid(h) and not h.is_dead:
		out.append(h)
	for o in world.actors:
		if o != null and is_instance_valid(o) and not o.is_dead and o.team == 1 and o != h:
			out.append(o)
	return out


static func _nearest_target(world: World3DGame, a: Actor, max_range: float) -> Actor:
	var best: Actor = null
	var best_d: float = max_range
	for o in _targets_of(world):
		var d: float = a.dist_to(o.position)
		if d < best_d:
			best_d = d
			best = o
	return best


static func on_attacked(world: World3DGame, a: Actor, attacker: Actor) -> void:
	# a monster that gets hit turns on whoever hit it (hero, summon or mercenary)
	if a == null or not is_instance_valid(a) or a.is_dead or a.team != 2:
		return
	if attacker == null or not is_instance_valid(attacker) or attacker.is_dead:
		return
	if attacker.team != 0 and attacker.team != 1:
		return
	if world.in_town:
		return
	a.target = attacker
	if a.state == "idle" or a.state == "" or a.state == "dead":
		a.state = "chase"
		a.aggro_cd = 0.0
		if a.model and a.model.kind == "humanoid":
			Audio.sfx("growl1" if randf() < 0.5 else "growl2", 0.15, -16.0)
	_alert_pack(world, a, attacker)


static func _alert_pack(world: World3DGame, a: Actor, tgt: Actor = null) -> void:
	var _fam: String = str(a.type_def.get("family", a.id))
	if tgt == null or not is_instance_valid(tgt) or tgt.is_dead:
		tgt = world.hero
	for o in world.actors:
		if o == null or not is_instance_valid(o) or o.is_dead or o.team != 2 or o == a:
			continue
		if o.state != "idle":
			continue
		if _same_family(a, o) and o.dist_to(a.position) < 4.0:
			o.state = "chase"
			o.target = tgt


static func _same_family(a: Actor, b: Actor) -> bool:
	var fa: String = str(a.type_def.get("family", a.id))
	var fb: String = str(b.type_def.get("family", b.id))
	if a.type_def.has("family") or b.type_def.has("family"):
		return fa == fb
	# group fallens, skeletons, zombies, etc. by base name prefix
	var na: String = a.id.split("_")[0]
	var nb: String = b.id.split("_")[0]
	return na == nb


static func _has_los(world: World3DGame, from: Vector3, to: Vector3) -> bool:
	var d: Vector3 = to - from
	d.y = 0.0
	var dist: float = d.length()
	if dist < 1.0:
		return true
	var steps: int = int(dist / 1.4)
	for i in range(1, steps + 1):
		var p: Vector3 = from + d * (float(i) / float(steps + 1))
		var t: Vector2i = world.world_to_tile(p)
		if not world._tile_free(t.x, t.y):
			return false
	return true


static func _monster_dmg(a: Actor) -> Dictionary:
	var dmg: Dictionary = {"phys": [a.dmg[0], a.dmg[1]]}
	for ab in a.abilities:
		if ab == "fire_hit":
			dmg["fire"] = [a.dmg[0] * 0.25, a.dmg[1] * 0.45]
		elif ab == "cold_hit":
			dmg["cold"] = [a.dmg[0] * 0.25, a.dmg[1] * 0.45]
		elif ab == "poison_hit":
			dmg["poison"] = [a.dmg[0] * 0.2, a.dmg[1] * 0.35]
		elif ab == "lightning_hit":
			dmg["lightning"] = [a.dmg[0] * 0.25, a.dmg[1] * 0.5]
	for aff in a.affixes:
		var ad: Dictionary = MonstersDB.AFFIXES.get(aff, {})
		if ad.has("elem"):
			var el: String = str(ad["elem"])
			var ex: Array = dmg.get(el, [0.0, 0.0])
			dmg[el] = [float(ex[0]) + a.dmg[0] * 0.3, float(ex[1]) + a.dmg[1] * 0.5]
	return dmg


static func _monster_melee_attack(world: World3DGame, a: Actor, tgt: Actor) -> void:
	a.attack_cd = a.attack_cd_base * a.attack_interval_mult() * randf_range(0.9, 1.12)
	a.model.play_action("attack", minf(0.45, a.attack_cd_base * 0.75), "melee")
	var reach: float = 2.8 + a.radius * 0.5 + (0.8 if a.boss else 0.0)
	Audio.sfx("swing%d" % randi_range(1, 3), 0.12, -14.0)
	var dmg: Dictionary = _monster_dmg(a)
	var opts: Dictionary = {"attack": true, "ar_pct": 0.0}
	if a.abilities.has("poison_hit"):
		opts["poison_dur"] = 3.0
	if a.abilities.has("cold_hit"):
		opts["chill"] = 30.0
		opts["chill_dur"] = 2.0
	if a.abilities.has("stun_hit"):
		opts["stun_dur"] = 0.7
	if a.abilities.has("life_leech"):
		opts["life_leech"] = 20.0
	if a.affixes.has("mana_burn"):
		opts["mana_burn"] = 1.0
	if a.affixes.has("cursed"):
		opts["curse_hit"] = 1.0
	if a.affixes.has("vampiric"):
		opts["monster_leech"] = 20.0
	var delay: float = 0.16
	var a_id := a.get_instance_id()
	var t_id := tgt.get_instance_id() if tgt != null and is_instance_valid(tgt) else 0
	world._schedule(delay, func():
		var aa: Actor = world._actor_by_id(a_id)
		if aa == null or aa.is_dead:
			return
		var tt: Actor = world._actor_by_id(t_id)
		if tt == null or tt.is_dead:
			return
		if aa.dist_to(tt.position) > reach + 0.6:
			return
		aa.face_point(tt.position)
		var res: Dictionary = world._apply_damage(aa, tt, dmg, opts)
		if res.get("hit", false) and float(res.get("total", 0.0)) > 0.0:
			if opts.has("monster_leech"):
				aa.hp = minf(aa.max_hp, aa.hp + float(res["total"]) * float(opts["monster_leech"]) / 100.0)
				aa.flash_bars()
			if opts.has("mana_burn") and world.hero != null and tt == world.hero:
				world._hero_lose_mana(float(res["total"]) * 0.6)
			if opts.has("curse_hit") and world.hero != null and tt == world.hero:
				world._apply_status(world.hero, "weaken", 5.0, 20.0)
	)


static func _monster_ranged_attack(world: World3DGame, a: Actor, tgt: Actor) -> void:
	a.attack_cd = a.attack_cd_base * a.attack_interval_mult() * randf_range(0.9, 1.12)
	a.model.play_action("attack", minf(0.45, a.attack_cd_base * 0.7), "bow" if a.proj_fx.begins_with("arrow") else "cast")
	var fx: String = a.proj_fx if a.proj_fx != "" else "arrow"
	var count: int = 1
	if a.affixes.has("multishot"):
		count = 3
	var dmg: Dictionary = _monster_dmg(a)
	var opts: Dictionary = {"attack": true}
	var is_cold: bool = "cold" in dmg or a.abilities.has("cold_hit")
	var is_poison: bool = "poison" in dmg or a.abilities.has("poison_hit")
	var a_id := a.get_instance_id()
	var t_id := tgt.get_instance_id() if tgt != null and is_instance_valid(tgt) else 0
	world._schedule(0.18, func():
		var aa: Actor = world._actor_by_id(a_id)
		if aa == null or aa.is_dead:
			return
		var tt: Actor = world._actor_by_id(t_id)
		if tt == null or tt.is_dead:
			return
		if not _has_los(world, aa.position, tt.position):
			return
		var fromv: Vector3 = aa.position + Vector3(0, aa.height * 0.62, 0)
		var dir_to: Vector3 = tt.position - aa.position
		dir_to.y = 0.0
		dir_to = dir_to.normalized()
		var base_ang: float = atan2(dir_to.x, dir_to.z)
		for i in count:
			var ang: float = base_ang + deg_to_rad(lerpf(-18.0, 18.0, float(i) / float(max(1, count - 1)))) if count > 1 else base_ang
			var dirv := Vector3(sin(ang), 0, cos(ang))
			var o: Dictionary = opts.duplicate()
			if fx.begins_with("arrow"):
				if aa.proj_fx == "arrow_fire":
					o["chill_dur"] = 0.0
				if is_cold:
					o["chill"] = 30.0
					o["chill_dur"] = 2.0
				if is_poison:
					o["poison_dur"] = 3.0
			else:
				o["attack"] = false
				o["auto_hit"] = true
				if is_cold:
					o["chill"] = 30.0
					o["chill_dur"] = 2.0
				if is_poison:
					o["poison_dur"] = 3.0
			world._spawn_projectile(aa, fx, fromv, null, dmg, o, dirv, 0.0, 0, 0.0, false, aa.proj_speed)
		Audio.sfx("arrow" if fx.begins_with("arrow") else ("cast_fire" if fx == "fireball" else ("cast_dark" if fx == "magic_orb" else "cast_fire")), 0.1, -12.0)
	)


static func _try_special(world: World3DGame, a: Actor, tgt: Actor) -> void:
	var dh: float = a.dist_to(tgt.position)
	var cands: Array = []
	for ab in a.abilities:
		if ab in SPECIAL_ACTIVE and not a.cooldowns.has(ab):
			cands.append(ab)
	if cands.is_empty():
		return
	var ab2: String = str(cands[randi_range(0, cands.size() - 1)])
	var cd := 6.0
	var a_id := a.get_instance_id()
	var t_id := tgt.get_instance_id() if tgt != null and is_instance_valid(tgt) else 0
	match ab2:
		"fire_nova":
			if dh > 7.0:
				return
			world.monster_nova(a, "fire", 4.2, 1.15)
			cd = 6.0
		"cold_nova":
			if dh > 7.0:
				return
			world.monster_nova(a, "cold", 4.0, 1.05)
			cd = 6.0
		"poison_nova":
			if dh > 7.0:
				return
			world.monster_nova(a, "poison", 4.4, 0.9)
			cd = 7.0
		"lightning_beam":
			if dh > 13.0:
				return
			world.monster_beam(a, tgt, "lightning", 1.25)
			cd = 4.5
		"poison_bolt":
			if dh > 14.0:
				return
			var dmg: Dictionary = {"poison": [a.dmg[0] * 0.6, a.dmg[1] * 0.9]}
			world._schedule(0.2, func():
				var aa: Actor = world._actor_by_id(a_id)
				var tt: Actor = world._actor_by_id(t_id)
				if aa == null or aa.is_dead or tt == null or tt.is_dead:
					return
				world._spawn_projectile(aa, "poison_orb", aa.position + Vector3(0, aa.height * 0.6, 0), tt, dmg, {"attack": false, "auto_hit": true, "poison_dur": 4.0}, null, 0.0, 0, 0.0, false, 20.0)
			)
			cd = 3.5
		"fire_arrows":
			if dh > 15.0:
				return
			world.monster_fire_projectile(a, "arrow_fire", tgt, 0.9, "fire", [a.dmg[0] * 0.5, a.dmg[1] * 0.8])
			for k in 2:
				world._schedule(0.25 * (k + 1), func():
					var aa: Actor = world._actor_by_id(a_id)
					var tt: Actor = world._actor_by_id(t_id)
					if aa != null and not aa.is_dead and tt != null and not tt.is_dead:
						world.monster_fire_projectile(aa, "arrow_fire", tt, 0.9, "fire", [aa.dmg[0] * 0.5, aa.dmg[1] * 0.8])
				)
			cd = 5.0
		"skull_projectiles":
			if dh > 15.0:
				return
			world.monster_summon(a, "", 0)
			for k in 5:
				world._schedule(0.08 * k, func():
					var aa: Actor = world._actor_by_id(a_id)
					var tt: Actor = world._actor_by_id(t_id)
					if aa == null or aa.is_dead or tt == null or tt.is_dead:
						return
					var d2: Dictionary = {"magic": [aa.dmg[0] * 0.5, aa.dmg[1] * 0.8]}
					world._spawn_projectile(aa, "magic_orb", aa.position + Vector3(0, aa.height * 0.62, 0), tt, d2, {"attack": false, "auto_hit": true}, null, 0.0, 0, 0.0, false, 22.0)
				)
			cd = 5.0
		"mana_burn_nova":
			if dh > 7.0:
				return
			world.monster_nova(a, "magic", 4.2, 0.7)
			if tgt == world.hero and world.hero != null:
				world._hero_lose_mana(world.hero.max_mana * 0.3)
			cd = 7.0
		"teleport":
			if dh < 5.0 or dh > 16.0:
				return
			world.monster_teleport_near(a)
			cd = 8.0
		"charge":
			if dh < 4.5 or dh > 13.0:
				return
			var dest: Vector3 = world._find_nearby_free(tgt.position, 2.0)
			world._fx_explosion(a.position, 1.4, Color(1.0, 0.5, 0.2), "fire")
			a.position = dest
			a.path.clear()
			a.face_point(tgt.position)
			world._fx_explosion(dest, 1.6, Color(1.0, 0.5, 0.2), "fire")
			world._apply_damage(a, tgt, _monster_dmg(a), {"attack": true, "knockback": 0.0})
			world._shake(0.35, 0.25)
			cd = 7.0
		"summon_zombies", "summon_spiders", "summon_mummies", "summon_ghosts", "summon_doom_knights", "summon_succubi", "summon_enslaved", "summon_rogues":
			var alive_minions := 0
			for x in world.actors:
				if x != null and is_instance_valid(x) and x.team == 2 and not x.is_dead and (x.id == SUMMON_MAP[ab2] or x.get_meta("summoned_by", -1) == a.get_instance_id()):
					alive_minions += 1
			if alive_minions >= 4:
				return
			world.monster_summon(a, str(SUMMON_MAP[ab2]), 2)
			cd = 13.0
		"resurrect":
			if a.type_def.get("kind", "") != "caster":
				return
			var fam: String = str(a.type_def.get("family", ""))
			var done := false
			for c in world.corpses.duplicate():
				if c == null or not is_instance_valid(c) or not c.is_dead or c.team != 2:
					continue
				if fam == "" or str(c.type_def.get("family", "")) != fam:
					continue
				if c.dist_to(a.position) > 12.0:
					continue
				var tile: Vector2i = world.world_to_tile(c.position)
				var revived: Actor = world._spawn_monster(c.id, tile)
				if revived:
					revived.hp = revived.max_hp * 0.6
					revived.state = "chase"
					revived.target = tgt
					revived.aggro_range = 20.0
					world._fx_nova_visual(c.position, 1.3, Color(0.6, 0.35, 0.9), "magic")
					Audio.sfx("cast_dark", 0.1, -12.0)
				world.corpses.erase(c)
				world.actors.erase(c)
				c.queue_free()
				done = true
				break
			if done:
				cd = 4.5
			else:
				return
	if cd > 0.0:
		a.cooldowns[ab2] = cd
