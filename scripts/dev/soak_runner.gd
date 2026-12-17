extends Node
## Campaign soak / integration runner (scenario: --scenario=soak).
##
## It drives one necromancer from a fresh character through the real quest
## state machine, act by act: accept quests in town, clear every area of the
## act with the mercenary + skeleton/golem army, pick up quest items, turn
## quests in, sell junk, stash the rest, then move to the next act and finally
## kill Baal. The whole campaign repeats until --loops / --hours / --seconds.
##
## This is a TEST FIXTURE, not a legit level-1 playthrough:
##   - level 99 necromancer, all necromancer skills 20, huge bonus life/mana
##   - a level 99 mercenary is pre-hired (q2 still runs and grants its unlock)
##   - test potions are placed in the belt; test-only hero heal if HP gets low
##   - no save is written on purpose; quest completion still saves slot 9 via
##     the game's own _finish_quest, so slot 9 is removed again at exit.
## Everything else is the real game: real area generation, real monsters/bosses,
## real quest state, real loot/pickup, real merc_clear order, real MercTrader.

const TEST_SLOT := 9
const TOWN_HOOK := ""
const MAX_FRAMES_HEARTBEAT_MS := 15000

var main = null
var world: World3DGame = null
var opts: Dictionary = {}
var ordered_areas: Array = []
var areas_by_act: Dictionary = {}

var wall_limit_s := 0.0
var wall_start_ms := 0
var area_timeout_s := 300.0
var loops_target := 1
var area_limit := 0
var acts_filter: Array = [1, 2, 3, 4, 5]
var include_cow := true
var verbose := true
var fail_fast := false
var stop_requested := false
var speed_boost := 1.0
var stress_mode := false

var tours_done := 0
var total_areas_cleared := 0
var stats := {
	"areas_entered": 0, "areas_ok": 0, "areas_timeout": 0, "areas_empty": 0,
	"timeouts": 0, "errors": 0, "hero_revives": 0, "holder_heals": 0,
	"merc_revives": 0, "sold_count": 0, "sold_gold": 0, "stashed": 0,
	"accepted": 0, "turned_in": 0, "heartbeats": 0,
}
var _last_heartbeat_ms := 0
var _last_gold := 0
var _tour_stats: Dictionary = {}
var _covered_this_tour: Dictionary = {}


func run(main_node: Node, options: Dictionary) -> void:
	main = main_node
	opts = options
	_parse_options()
	areas_by_act = {1: [], 2: [], 3: [], 4: [], 5: []}
	ordered_areas = _ordered_areas()
	for aid in ordered_areas:
		var a: Dictionary = WorldDB.AREAS.get(aid, {})
		var ac: int = int(a.get("act", 1))
		if areas_by_act.has(ac):
			areas_by_act[ac].append(aid)
	wall_start_ms = Time.get_ticks_msec()
	_last_heartbeat_ms = wall_start_ms
	_last_gold = 0
	print("SOAK START world_areas=", ordered_areas.size(), " acts=", acts_filter, " area_limit=", area_limit, " loops=", loops_target, " wall_limit_s=", wall_limit_s, " area_timeout_s=", area_timeout_s, " include_cow=", include_cow)
	# First set up a character + world. This also exercises the real character
	# creation path (new_character, recalc_stats, _begin_game).
	_setup_character()
	main.call("_begin_game", "rogue_encampment")
	await _wait_frames(4)
	world = main.get("world")
	if world == null:
		print("SOAK FATAL no world after _begin_game")
		get_tree().quit(2)
		return
	if opts.has("stress-areas"):
		# Dev repro mode: skip towns/quests, repeatedly clear the named areas.
		stress_mode = true
		var stress_ids: Array = str(opts.get("stress-areas", "")).split(",", false)
		print("SOAK STRESS_START areas=", stress_ids, " loops=", loops_target, " wall_limit_s=", wall_limit_s)
		var reps := 0
		while true:
			if stop_requested or _wall_expired():
				break
			if loops_target > 0 and reps >= loops_target:
				break
			reps += 1
			for sid in stress_ids:
				if stop_requested or _wall_expired():
					break
				if WorldDB.AREAS.has(str(sid)):
					await _clear_area(str(sid), int(WorldDB.AREAS[str(sid)].get("act", 1)))
			if area_limit > 0 and total_areas_cleared >= area_limit:
				break
		print("SOAK STRESS_DONE reps=", reps, " stats=", stats)
		_cleanup_test_slot()
		get_tree().quit(0 if int(stats.get("timeouts", 0)) == 0 else 1)
		return
	while not _should_stop():
		tours_done += 1
		await _run_campaign(tours_done)
		if area_limit > 0 and total_areas_cleared >= area_limit:
			break
		if _should_stop():
			break
	print("SOAK DONE tours=", tours_done, " wall_s=", _elapsed_wall(), " covered_last_tour=", _covered_this_tour.size(), " stats=", stats)
	_cleanup_test_slot()
	var code := 0
	if int(stats.get("errors", 0)) > 0 or int(stats.get("timeouts", 0)) > 0:
		code = 1
	if area_limit <= 0 and not _campaign_complete():
		code = 1
	print("SOAK EXIT code=", code, " campaign_ok=", _campaign_complete())
	get_tree().quit(code)


func _parse_options() -> void:
	wall_limit_s = 0.0
	if opts.has("hours"):
		wall_limit_s = maxf(0.0, float(str(opts["hours"]))) * 3600.0
	elif opts.has("seconds"):
		wall_limit_s = maxf(0.0, float(str(opts["seconds"])))
	area_timeout_s = maxf(5.0, float(str(opts.get("area-timeout", "300"))))
	area_limit = maxi(0, int(str(opts.get("area-limit", "0"))))
	if wall_limit_s > 0.0:
		loops_target = maxi(0, int(str(opts.get("loops", "0"))))
	else:
		loops_target = maxi(1, int(str(opts.get("loops", "1"))))
	if opts.has("acts"):
		var raw := str(opts["acts"]).split(",", false)
		acts_filter = []
		for p in raw:
			var n := int(p)
			if n >= 1 and n <= 5 and not acts_filter.has(n):
				acts_filter.append(n)
		if acts_filter.is_empty():
			acts_filter = [1, 2, 3, 4, 5]
		acts_filter.sort()
	include_cow = int(str(opts.get("cow", "1"))) != 0
	verbose = int(str(opts.get("verbose", "1"))) != 0
	fail_fast = int(str(opts.get("fail-fast", "0"))) != 0
	speed_boost = maxf(1.0, float(str(opts.get("boost", "1"))))


func _ordered_areas() -> Array:
	var keys: Array = WorldDB.AREAS.keys()
	var rows: Array = []
	for i in keys.size():
		var aid := str(keys[i])
		var a: Dictionary = WorldDB.AREAS[aid]
		rows.append({"i": i, "id": aid, "act": int(a.get("act", 1))})
	rows.sort_custom(func(a, b):
		if int(a["act"]) != int(b["act"]):
			return int(a["act"]) < int(b["act"])
		return int(a["i"]) < int(b["i"])
	)
	var out: Array = []
	for r in rows:
		out.append(str(r["id"]))
	return out


func _elapsed_wall() -> float:
	return float(Time.get_ticks_msec() - wall_start_ms) / 1000.0


func _wall_expired() -> bool:
	return wall_limit_s > 0.0 and _elapsed_wall() >= wall_limit_s


func _should_stop() -> bool:
	if stop_requested or _wall_expired():
		return true
	if loops_target > 0 and tours_done >= loops_target:
		return true
	return false


func _wait_frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _add(stat: String, n: int = 1) -> void:
	stats[stat] = int(stats.get(stat, 0)) + n


# ===========================================================================
# Setup
# ===========================================================================

func _setup_character() -> void:
	Game.new_character("necromancer", "SoakNecro", false)
	Game.current_slot = TEST_SLOT
	var c: Dictionary = Game.character
	c["level"] = 99
	c["difficulty"] = 0
	c["str"] = 300
	c["dex"] = 300
	c["vit"] = 600
	c["energy"] = 600
	c["stat_points"] = 0
	c["skill_points"] = 0
	for sid in SkillsDB.SKILLS:
		var sk: Dictionary = SkillsDB.SKILLS[sid]
		if str(sk.get("cls", "")) == "necromancer":
			c["skills"][sid] = 20
	var bon: Dictionary = c.get("bonuses", {})
	bon["life"] = 500000
	bon["mana"] = 500000
	c["bonuses"] = bon
	c["unlocks"]["merc"] = true
	Game.gold_add(50000000)
	Game.recalc_stats(true)
	c["life"] = float(c["derived"]["life"])
	c["mana"] = float(c["derived"]["mana"])
	c["stamina"] = float(c["derived"].get("stamina", 100.0))
	Game.hire_mercenary("desert_might")
	_tour_stats = {"cleared": 0, "timed_out": 0, "errors": 0, "accepted": 0, "turned_in": 0, "sold_count": 0, "sold_gold": 0}
	_covered_this_tour = {}
	_last_gold = int(c.get("gold", 0))


func _refill_belt(act: int) -> void:
	var c: Dictionary = Game.character
	if not (c.get("belt") is Array):
		c["belt"] = [null, null, null, null]
	var belt: Array = c["belt"]
	while belt.size() < 4:
		belt.append(null)
	for i in 3:
		belt[i] = ItemGen.make_consumable("potion_full_rejuv", 1)
	if act >= 5:
		belt[3] = ItemGen.make_consumable("potion_thawing", 1)
	else:
		belt[3] = null
	Game.inventory_changed.emit()


func _count_enemies(w: World3DGame) -> int:
	var n := 0
	for a in w.actors:
		if a != null and is_instance_valid(a) and a.team == 2 and not a.is_dead and not a.has_meta("dummy"):
			n += 1
	return n


func _count_allies(w: World3DGame, kind: String) -> int:
	var n := 0
	for a in w.actors:
		if a != null and is_instance_valid(a) and a.team == 1 and a.ally_kind == kind and not a.is_dead:
			n += 1
	return n


func _find_merc(w: World3DGame) -> Actor:
	if w == null:
		return null
	for a in w.actors:
		if a != null and is_instance_valid(a) and a.ally_kind == "merc" and not a.is_dead:
			return a
	return null


## Re-raise the necromancer army. Uses the real summon skills through
## SkillEngine.execute so max counts, masteries and hero level scaling apply.
func _ensure_army(w: World3DGame) -> void:
	if w == null or w.hero == null or w.hero.is_dead:
		return
	for sid in ["raise_skeleton", "clay_golem"]:
		if not SkillsDB.SKILLS.has(sid):
			continue
		var lvl: int = maxi(1, int(Game.character["skills"].get(sid, 1)))
		var vals: Dictionary = SkillsDB.raw_values(sid, lvl, Game.character["skills"])
		var kind := str(vals.get("kind", ""))
		if kind == "":
			continue
		var cap: int = maxi(1, int(round(float(vals.get("max_count", 1.0)))))
		var have := _count_allies(w, kind)
		var tries := 0
		while have < cap and tries < cap + 2:
			SkillEngine.execute(w, w.hero, sid, lvl, vals, w.hero.position, null)
			var now := _count_allies(w, kind)
			if now <= have:
				break
			have = now
			tries += 1
	if speed_boost > 1.0 and w != null:
		for a in w.actors:
			if a != null and is_instance_valid(a) and a.team == 1 and a.ally_kind != "":
				_speedup_actor(a)


## Test-only accelerator (--boost=N). It never touches enemy stats or quest
## logic; it only lets the player's own merc/summons walk and swing faster so a
## full campaign smoke can finish in minutes instead of hours.
func _speedup_actor(a: Actor) -> void:
	if speed_boost <= 1.0 or a == null or not is_instance_valid(a) or a.has_meta("soak_boosted"):
		return
	a.base_speed *= speed_boost
	a.speed = a.base_speed
	a.attack_cd_base = maxf(0.12, a.attack_cd_base / minf(speed_boost, 6.0))
	a.set_meta("soak_boosted", speed_boost)


func _ensure_merc(w: World3DGame, with_message: bool = true) -> void:
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary) or not bool(merc.get("hired", false)):
		Game.character["unlocks"]["merc"] = true
		if int(Game.character.get("gold", 0)) < 100000000:
			Game.gold_add(100000000 - int(Game.character.get("gold", 0)))
		if Game.hire_mercenary("desert_might"):
			_add("merc_hires", 1)
			if with_message:
				print("SOAK MERC hire type=desert_might")
		return
	if not bool(merc.get("alive", true)):
		if Game.revive_mercenary(0):
			_add("merc_revives", 1)
			if with_message:
				print("SOAK MERC revive tour=", tours_done, " gold=", int(Game.character.get("gold", 0)))
	if w != null and w.hero != null and _find_merc(w) == null:
		w._respawn_mercenary(false)
	if w != null and speed_boost > 1.0:
		_speedup_actor(_find_merc(w))


func _safety(w: World3DGame, _frames: int) -> void:
	if w == null or w.hero == null or not is_instance_valid(w.hero):
		return
	var h: Actor = w.hero
	if h.is_dead:
		# Death should be rare with the test-fixture bonus life, but a soak must
		# continue if it happens. Revive in place and close the death panel.
		w._revive_hero_at(h.position)
		_add("hero_revives", 1)
		var gui = main.get("game_ui")
		if gui != null and gui.has_method("close_panel"):
			gui.close_panel("death")
		print("SOAK HERO_REVIVE area=", w.area_id, " tour=", tours_done)
	elif h.hp < h.max_hp * 0.30:
		# Test-fixture safety net: keep the driver alive; count how often used.
		h.hp = h.max_hp
		_add("holder_heals", 1)


# ===========================================================================
# Campaign flow
# ===========================================================================

func _run_campaign(tour: int) -> void:
	_tour_stats = {"cleared": 0, "timed_out": 0, "errors": 0, "accepted": 0, "turned_in": 0, "sold_count": 0, "sold_gold": 0, "started_at": Time.get_ticks_msec()}
	_covered_this_tour = {}
	_setup_character()
	main.call("_begin_game", "rogue_encampment")
	await _wait_frames(4)
	world = main.get("world")
	if world == null:
		_add("errors", 1)
		_tour_stats["errors"] = int(_tour_stats.get("errors", 0)) + 1
		return
	_ensure_merc(world)
	for act in acts_filter:
		if stop_requested or _wall_expired() or (area_limit > 0 and total_areas_cleared >= area_limit):
			break
		await _run_act(act, tour)
	# secret cow level is gated by Baal + Wirt's leg; run it once at the end
	if include_cow and not (area_limit > 0 and total_areas_cleared >= area_limit) and not stop_requested and not _wall_expired():
		if acts_filter.has(1) and _covered_this_tour.has("rogue_encampment") and not _covered_this_tour.has("cow_level"):
			await _clear_area("cow_level", 1)
	# final town bookkeeping at the end of a complete campaign
	if not stop_requested and not _wall_expired() and not (area_limit > 0 and total_areas_cleared >= area_limit):
		if _town_visit_needed(1):
			await _town_service(1)
		# validate we reached the final boss and all main-line quests
		if _campaign_complete():
			print("SOAK CAMPAIGN_DONE tour=", tour, " baal=", world._quest_state("q9_baal") if world != null else -1, " nightmare=", bool(Game.character.get("unlocks", {}).get("nightmare", false)), " all_quests_done=", _all_quests_done_count(), "/", QuestDB.QUESTS.size())
	print("SOAK TOUR_DONE tour=", tour, " areas=", _covered_this_tour.size(), "/", ordered_areas.size(), " cleared=", int(_tour_stats.get("cleared", 0)), " timed_out=", int(_tour_stats.get("timed_out", 0)), " elapsed_wall_s=", snappedf(_elapsed_wall(), 0.1), " quests_accepted=", int(_tour_stats.get("accepted", 0)), " quests_turned_in=", int(_tour_stats.get("turned_in", 0)), " sold=", int(_tour_stats.get("sold_count", 0)), " sold_gold=", int(_tour_stats.get("sold_gold", 0)), " main_ok=", _campaign_complete(), " all_areas=", _covered_this_tour.size() == ordered_areas.size())


func _run_act(act: int, tour: int) -> void:
	var town := str(WorldDB.ACT_TOWNS.get(act, "rogue_encampment"))
	await _town_service(act)
	_covered_this_tour[town] = true
	if verbose:
		print("SOAK ACT_START tour=", tour, " act=", act, " town=", town, " areas=", (areas_by_act.get(act, []) as Array).size())
	for aid0 in areas_by_act.get(act, []):
		var aid := str(aid0)
		if aid == town:
			continue
		if act == 1 and aid == "cow_level":
			continue  # after Baal
		if stop_requested or _wall_expired() or fail_fast and int(stats.get("timeouts", 0)) > 0:
			return
		if area_limit > 0 and total_areas_cleared >= area_limit:
			return
		await _clear_area(aid, act)
	# final town trip for turn-ins after the last area
	if not stop_requested and not _wall_expired():
		if _town_visit_needed(act):
			await _town_service(act)
	var boss_q := str(WorldDB.ACT_BOSS_QUEST.get(act, ""))
	var boss_st: int = world._quest_state(boss_q) if world != null and boss_q != "" else -1
	if verbose:
		print("SOAK ACT_END tour=", tour, " act=", act, " boss_q=", boss_q, " state=", boss_st, " next_act=", int(Game.character.get("unlocks", {}).get("next_act", 1)), " covered=", _covered_this_tour.size())


func _town_visit_needed(act: int) -> bool:
	for qid in QuestDB.QUESTS:
		var q: Dictionary = QuestDB.QUESTS[qid]
		var st: int = world._quest_state(qid) if world != null else 0
		var turnin := str(q.get("turnin", ""))
		var giver := str(q.get("giver", ""))
		if st == 2 and turnin != "":
			if int(QuestDB.NPCS.get(turnin, {}).get("act", 0)) == act:
				return true
		elif st == 0 and giver != "" and world != null and world.can_start_quest(qid):
			if int(QuestDB.NPCS.get(giver, {}).get("act", 0)) == act:
				return true
	return false


func _town_service(act: int) -> void:
	if world == null:
		return
	var town := str(WorldDB.ACT_TOWNS.get(act, "rogue_encampment"))
	if str(world.area_id) != town:
		world.enter_area(town)
		await _wait_frames(2)
		world = main.get("world")
		if world == null:
			_add("errors", 1)
			return
	_ensure_merc(world)
	_refill_belt(act)
	# Turn in ready quests and accept everything newly available (including side
	# quests). Repeat until fixed point because turn-in may unlock the next NPC.
	for _round in 16:
		var changed := false
		for qid in QuestDB.QUESTS:
			var q: Dictionary = QuestDB.QUESTS[qid]
			if str(q.get("turnin", "")) == "":
				continue
			if int(QuestDB.NPCS.get(str(q["turnin"]), {}).get("act", 0)) != act:
				continue
			if world._quest_state(qid) != 2:
				continue
			if world.turn_in_quest(qid):
				changed = true
				_tour_stats["turned_in"] = int(_tour_stats.get("turned_in", 0)) + 1
				_add("turned_in", 1)
				print("SOAK QUEST turnin ", qid, " ", str(q.get("name", "")), " state=", world._quest_state(qid))
		for qid in QuestDB.QUESTS:
			var q: Dictionary = QuestDB.QUESTS[qid]
			if str(q.get("giver", "")) == "":
				continue
			if int(QuestDB.NPCS.get(str(q["giver"]), {}).get("act", 0)) != act:
				continue
			if world._quest_state(qid) != 0:
				continue
			if not world.can_start_quest(qid):
				continue
			if world.start_quest(qid):
				changed = true
				_tour_stats["accepted"] = int(_tour_stats.get("accepted", 0)) + 1
				_add("accepted", 1)
				print("SOAK QUEST accept ", qid, " ", str(q.get("name", "")), " state=", world._quest_state(qid))
		if not changed:
			break
	# Ensure thawing potion for q23 when the time comes.
	if act >= 5:
		_ensure_belt_item("potion_thawing")
	_ensure_merc(world)


func _ensure_belt_item(base: String) -> void:
	var c: Dictionary = Game.character
	if not (c.get("belt") is Array):
		c["belt"] = [null, null, null, null]
	var belt: Array = c["belt"]
	while belt.size() < 4:
		belt.append(null)
	for b in belt:
		if b is Dictionary and str(b.get("base", "")) == base:
			return
	belt[3] = ItemGen.make_consumable(base, 1)
	Game.inventory_changed.emit()


# ===========================================================================
# One area
# ===========================================================================

func _clear_area(aid: String, act: int) -> void:
	if world == null:
		return
	if not WorldDB.AREAS.has(aid):
		print("SOAK MISSING_AREA ", aid)
		_add("errors", 1)
		return
	world.enter_area(aid)
	await _wait_frames(2)
	world = main.get("world")
	if world == null:
		_add("errors", 1)
		return
	_ensure_merc(world)
	_ensure_army(world)
	var enemies0 := _count_enemies(world)
	var gtime0: float = world.game_time
	var wall0 := Time.get_ticks_msec()
	var frames := 0
	var timed_out := false
	var total_before := int(Game.character.get("stats", {}).get("kills", 0))
	if enemies0 > 0:
		var res = MercOrders.set_order("clear")
		if not bool(res.get("ok", false)):
			print("SOAK ORDER_FAIL area=", aid, " res=", res)
			_add("errors", 1)
	else:
		_add("areas_empty", 1)
	while true:
		await get_tree().process_frame
		frames += 1
		world = main.get("world")
		if world == null or world.hero == null:
			_add("errors", 1)
			break
		if _wall_expired() or stop_requested:
			stop_requested = true
			timed_out = true
			break
		_safety(world, frames)
		if frames % 45 == 0:
			_ensure_merc(world)
			_ensure_army(world)
		var enemies_now := _count_enemies(world)
		var mode := str(MercOrders.current().get("mode", ""))
		if enemies_now == 0:
			# clear order also finishes the loot lap; wait for it to return to follow
			if mode != "clear":
				break
		else:
			if mode != "clear":
				# order expired/dropped before enemies were dead (e.g. merc died)
				MercOrders.set_order("clear")
		if world.game_time - gtime0 > area_timeout_s:
			timed_out = true
			break
		if verbose and frames % 300 == 0:
			var now_ms := Time.get_ticks_msec()
			if now_ms - _last_heartbeat_ms >= MAX_FRAMES_HEARTBEAT_MS:
				_last_heartbeat_ms = now_ms
				_add("heartbeats", 1)
				print("SOAK HEARTBEAT tour=", tours_done, " act=", act, " area=", aid, " t_game=", snappedf(world.game_time - gtime0, 0.1), " enemies=", _count_enemies(world), " soldiers=", _count_allies(world, "skeleton"), " merc=", _find_merc(world) != null, " inv=", Game.character.get("inv", []).size(), " wall_s=", snappedf(_elapsed_wall(), 0.1))
	# record
	_covered_this_tour[aid] = true
	_tour_stats["cleared"] = int(_tour_stats.get("cleared", 0)) + 1
	total_areas_cleared += 1
	_add("areas_entered", 1)
	var dur_s: float = maxf(0.0, world.game_time - gtime0) if world != null else 0.0
	var kills_delta: int = int(Game.character.get("stats", {}).get("kills", 0)) - total_before
	var enemies_left := _count_enemies(world) if world != null else -1
	var loot_total := 0
	var loot_blocked := 0
	var loot_nearest := 999.0
	var merc_actor := _find_merc(world) if world != null else null
	if world != null:
		for it in world.world_items:
			if it is Dictionary:
				loot_total += 1
				if bool(it.get("auto_loot_blocked", false)):
					loot_blocked += 1
				if merc_actor != null and it.get("pos") is Vector3:
					var lp: Vector3 = it["pos"]
					var ld: float = Vector2(lp.x - merc_actor.position.x, lp.z - merc_actor.position.z).length()
					if ld < loot_nearest:
						loot_nearest = ld
	if timed_out:
		var enemy_near := 999.0
		var enemy_reach := true
		if world != null and merc_actor != null:
			var nearest_e: Actor = null
			for e in world.actors:
				if e != null and is_instance_valid(e) and not e.is_dead and e.team == 2 and not e.has_meta("dummy"):
					var ed: float = e.dist_to(merc_actor.position)
					if ed < enemy_near:
						enemy_near = ed
						nearest_e = e
			if nearest_e != null:
				enemy_reach = world._tile_reachable(merc_actor.position, world.world_to_tile(nearest_e.position))
		print("SOAK TIMEOUT_DIAG tour=", tours_done, " area=", aid, " enemies_left=", enemies_left, " enemy_near=", snappedf(enemy_near, 0.1), " enemy_reach=", enemy_reach, " loot_total=", loot_total, " loot_blocked=", loot_blocked, " loot_nearest=", snappedf(loot_nearest, 0.1), " merc=", merc_actor != null, " merc_path=", merc_actor.path.size() if merc_actor != null else -1, " merc_has_target=", merc_actor.target != null if merc_actor != null else false, " merc_repath=", snappedf(merc_actor.repath_t, 0.01) if merc_actor != null else -1.0, " order_mode=", str(MercOrders.current().get("mode", "")))
	if timed_out:
		_add("areas_timeout", 1)
		_add("timeouts", 1)
		_tour_stats["timed_out"] = int(_tour_stats.get("timed_out", 0)) + 1
	else:
		_add("areas_ok", 1)
	# Talk/interact with quest NPCs that were spawned in this area.
	if world != null:
		await _handle_area_npcs(world)
	# sell junk and stash everything that is not a quest item
	var sold := _housekeep(world, act)
	if verbose:
		print("SOAK AREA tour=", tours_done, " act=", act, " id=", aid, " name=", str(WorldDB.AREAS[aid].get("name", "")), " enemies0=", enemies0, " kills=", kills_delta, " enemies_left=", enemies_left, " loot_left=", loot_total, " loot_blocked=", loot_blocked, " dur_game_s=", snappedf(dur_s, 0.1), " wall_s=", snappedf(float(Time.get_ticks_msec() - wall0) / 1000.0, 0.1), " timed_out=", timed_out, " sold=", int(sold.get("count", 0)), " sold_gold=", int(sold.get("gold", 0)), " inv=", Game.character.get("inv", []).size(), " gold=", int(Game.character.get("gold", 0)))
	if fail_fast and timed_out:
		stop_requested = true
		return
	if _wall_expired() or stop_requested:
		return
	if not stress_mode and _town_visit_needed(act):
		await _town_service(act)


func _handle_area_npcs(w: World3DGame) -> void:
	if w == null:
		return
	for a in w.actors.duplicate():
		if a == null or not is_instance_valid(a) or a.team != 3:
			continue
		var nid := str(a.id)
		if nid == "cain_tristram":
			if w._quest_state("q3_cain") == 1:
				w.on_interact_cain(a)
				print("SOAK NPC interact cain_tristram q3=", w._quest_state("q3_cain"), " cain_unlock=", bool(Game.character.get("unlocks", {}).get("cain", false)))
		elif nid == "barbarian_prisoner":
			if w._quest_state("q22_rescue") == 1:
				var okb: bool = w.on_interact_barbarian(a)
				if okb:
					print("SOAK NPC interact barbarian q22 state=", w._quest_state("q22_rescue"), " progress=", int(Game.character["quests"].get("q22_rescue", {}).get("progress", 0)))
		elif nid == "frozen_anya":
			if w._quest_state("q23_prison") == 1:
				_ensure_belt_item("potion_thawing")
				var oka: bool = w.on_interact_frozen_anya(a)
				print("SOAK NPC interact frozen_anya ok=", oka, " q23=", w._quest_state("q23_prison"))


func _housekeep(w: World3DGame, _act: int) -> Dictionary:
	_ensure_merc(w)
	var sold_res: Dictionary = {}
	if Game.character.get("mercenary") is Dictionary and bool(Game.character["mercenary"].get("hired", false)):
		sold_res = MercTrader.sell_junk()
		_tour_stats["sold_count"] = int(_tour_stats.get("sold_count", 0)) + int(sold_res.get("count", 0))
		_tour_stats["sold_gold"] = int(_tour_stats.get("sold_gold", 0)) + int(sold_res.get("gold", 0))
		_add("sold_count", int(sold_res.get("count", 0)))
		_add("sold_gold", int(sold_res.get("gold", 0)))
	# Test harness mule: keep quest items in inventory; stash the rest so the
	# next area's quest drops never get blocked by a full backpack.
	var inv: Array = Game.character.get("inv", [])
	if not (Game.character.get("stash") is Array):
		Game.character["stash"] = []
	var stash: Array = Game.character["stash"]
	var moved := 0
	for it in inv.duplicate():
		if not (it is Dictionary):
			continue
		var kind := str(ItemGen.base_of(it).get("kind", ""))
		if kind == "quest":
			continue
		inv.erase(it)
		it["ix"] = -1
		it["iy"] = -1
		stash.append(it)
		moved += 1
	if moved > 0:
		_add("stashed", moved)
		Game.inventory_changed.emit()
	# autosave is disabled for scenario runs; leave the rest to the game.
	return sold_res


# ===========================================================================
# Checks / cleanup
# ===========================================================================

const MAIN_QUESTS := ["q1_den", "q2_raven", "q3_cain", "q5_andariel", "q6_duriel", "q7_mephisto", "q8_diablo", "q25_ancients", "q9_baal"]


func _campaign_complete() -> bool:
	if not Game.has_character:
		return false
	for qid in MAIN_QUESTS:
		if world == null:
			return false
		if world._quest_state(qid) != 3:
			return false
	return true


func _all_quests_done_count() -> int:
	if not Game.has_character:
		return 0
	var n := 0
	for qid in QuestDB.QUESTS:
		if world != null and world._quest_state(qid) == 3:
			n += 1
	return n


func _cleanup_test_slot() -> void:
	# The game's own _finish_quest saves to current_slot. We used the dedicated
	# test slot 9, never a player slot. Remove that test save again.
	if Game.current_slot == TEST_SLOT:
		var p := ProjectSettings.globalize_path("user://saves/slot_%d.json" % TEST_SLOT)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
			print("SOAK CLEANUP removed test save slot_", TEST_SLOT)
