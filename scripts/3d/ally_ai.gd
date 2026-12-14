class_name AllyAI
## AI for mercenaries and summoned allies.


static func update(world: World3DGame, a: Actor, delta: float) -> void:
	if a.ally_expire > 0.0:
		a.ally_expire -= delta
		if a.ally_expire <= 0.0:
			world._fx_nova_visual(a.position, 1.2, Color(0.6, 0.5, 0.9), "magic")
			world.actors.erase(a)
			a.queue_free()
			return
	var hero: Actor = world.hero
	if hero == null or hero.is_dead:
		a.path.clear()
		return
	# target selection
	a.retarget_t -= delta
	if a.retarget_t <= 0.0 or a.target == null or not is_instance_valid(a.target) or a.target.is_dead:
		a.retarget_t = 0.5
		var best: Actor = null
		var bd := 13.0
		for e in world.actors:
			if e == null or not is_instance_valid(e) or e.is_dead or e.team != 2:
				continue
			if e.has_meta("dummy"):
				continue
			var d: float = e.dist_to(hero.position)
			if d < bd and e.dist_to(a.position) < 16.0:
				bd = d
				best = e
		a.target = best
	var tgt: Actor = a.target
	if tgt != null and is_instance_valid(tgt) and not tgt.is_dead:
		var dist: float = a.dist_to(tgt.position)
		if a.is_ranged:
			var ideal: float = minf(a.attack_range * 0.82, 8.5)
			if dist > ideal:
				a.repath_t -= delta
				if a.repath_t <= 0.0 or a.path.is_empty():
					a.repath_t = 0.4
					world._move_actor_to(a, tgt.position, true)
			else:
				a.path.clear()
				a.face_point(tgt.position)
				if a.attack_cd <= 0.0 and a.can_act():
					_ally_attack(world, a, tgt)
		else:
			if dist > 2.0:
				a.repath_t -= delta
				if a.repath_t <= 0.0 or a.path.is_empty():
					a.repath_t = 0.35
					world._move_actor_to(a, tgt.position, true)
			else:
				a.path.clear()
				a.face_point(tgt.position)
				if a.attack_cd <= 0.0 and a.can_act():
					_ally_attack(world, a, tgt)
	else:
		# follow the hero
		var dh: float = a.dist_to(hero.position)
		if dh > a.follow_dist + 0.6:
			a.repath_t -= delta
			if a.repath_t <= 0.0 or a.path.is_empty():
				a.repath_t = 0.45
				world._move_actor_to(a, hero.position, true)
		elif dh < 1.6:
			a.path.clear()


static func _ally_attack(world: World3DGame, a: Actor, tgt: Actor) -> void:
	a.attack_cd = a.attack_cd_base * a.attack_interval_mult() * randf_range(0.9, 1.1)
	a.model.play_action("attack", minf(0.4, a.attack_cd_base * 0.7), "bow" if a.is_ranged else "melee")
	var dmg: Dictionary = {"phys": [a.dmg[0], a.dmg[1]]}
	if a.is_ranged:
		Audio.sfx("arrow", 0.1, -12.0)
		var fromv: Vector3 = a.position + Vector3(0, a.height * 0.62, 0)
		world._schedule(0.12, func():
			if a == null or not is_instance_valid(a) or a.is_dead:
				return
			if tgt != null and is_instance_valid(tgt) and not tgt.is_dead:
				world._spawn_projectile(a, "arrow", fromv, tgt, dmg, {"attack": true, "crit": 5.0}, null, 0.0, 0, 0.0, false, a.proj_speed)
		)
	else:
		Audio.sfx("swing%d" % randi_range(1, 3), 0.1, -12.0)
		var slow: float = float(a.get_meta("slow_hit", 0.0)) if a.has_meta("slow_hit") else 0.0
		world._schedule(0.15, func():
			if a == null or not is_instance_valid(a) or a.is_dead:
				return
			if tgt == null or not is_instance_valid(tgt) or tgt.is_dead:
				return
			if a.dist_to(tgt.position) > 3.0:
				return
			var opts: Dictionary = {"attack": true, "crit": 5.0}
			if slow > 0.0:
				opts["slow"] = slow
				opts["slow_dur"] = 2.5
			world._apply_damage(a, tgt, dmg, opts)
		)
