extends Node
## Entry point. Handles debug scenarios (screenshots) and the real game flow.

var world: World3DGame = null
var args: Dictionary = {}
var shot_path := ""
var shot_frames := 0
var frame_count := 0
var _shot_done := false
var title_ui = null
var game_ui = null
var fader: ColorRect = null
var game_layer: CanvasLayer = null
const AUTOSAVE_INTERVAL := 60.0
var autosave_t := 0.0
var _last_autosave_area := ""
var _area_autosave_delay := -1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	_parse_args()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if args.has("shot") or args.has("scenario"):
		_run_scenario()
	else:
		_show_title()


func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "1"


# ===========================================================================
# debug scenario runner (used for automated screenshots / tests)
# ===========================================================================
func _run_scenario() -> void:
	var sc := str(args.get("scenario", "world"))
	if sc == "autotest":
		_run_autotest()
		return
	if sc == "soak" or sc == "campaign":
		_run_soak()
		return
	if sc == "zfight_audit":
		Game.new_character("necromancer", "审计", false)
		var audit = load("res://scripts/dev/zfight_audit.gd").new()
		add_child(audit)
		audit.run(self)
		return
	if sc == "showcase":
		var kinds_s := str(args.get("kinds", "hero_paladin"))
		var poses_s := str(args.get("poses", ""))
		var scn := Showcase.new()
		scn.name = "Showcase"
		add_child(scn)
		var kinds_arr: Array = Array(kinds_s.split(","))
		var poses_arr: Array = Array(poses_s.split(",")) if poses_s != "" else []
		scn.setup(kinds_arr, poses_arr, float(args.get("spacing", "1.5")), float(args.get("dist", "5.0")), float(args.get("yaw", "0")))
		shot_path = str(args.get("shot", ""))
		shot_frames = int(args.get("frames", "24"))
		return
	if sc == "title":
		_show_title()
		if args.has("page"):
			await get_tree().create_timer(0.3).timeout
			title_ui.call("_show", str(args["page"]))
		shot_path = str(args.get("shot", ""))
		shot_frames = int(args.get("frames", "26"))
		return
	var cls := str(args.get("cls", "paladin")).replace("hero_", "")
	var area_id := str(args.get("area", "rogue_encampment"))
	Game.new_character(cls, str(args.get("name", "测试者")), false)
	if args.has("seed"):
		Game.character["seed"] = str(args["seed"])
	var lvl: int = int(args.get("lvl", "1"))
	for _i in range(1, lvl):
		Game.character["level"] = int(Game.character["level"]) + 1
		Game.character["stat_points"] = int(Game.character["stat_points"]) + 5
		Game.character["skill_points"] = int(Game.character["skill_points"]) + 1
	if lvl > 1:
		Game.recalc_stats(true)
	if args.has("skills"):
		for sid in str(args["skills"]).split(","):
			Game.character["skills"][sid] = int(args.get("skill_lvl", "5"))
		Game.recalc_stats()
	if args.has("unlock_all"):
		Game.character["waypoints"] = ["rogue_encampment", "lut_gholein", "kurast_docks", "pandemonium_fortress", "harrogath", "blood_moor", "cold_plains", "stony_field", "dark_wood"]
		Game.character["unlocks"]["cain"] = true
		Game.character["unlocks"]["merc"] = true
		Game.character["unlocks"]["next_act"] = 5
	Game.current_slot = 9
	if args.has("stuff"):
		Game.character["gold"] = 4200
		var rr := RandomNumberGenerator.new()
		rr.seed = 12345
		for k in 5:
			var it: Dictionary = ItemGen.make_random(maxi(2, lvl + 1), [], rr, 120.0)
			if not it.is_empty():
				if k == 0:
					it["identified"] = false
				Game.add_item(it, "inv")
		for pid in ["potion_heal", "potion_heal", "potion_mana", "scroll_tp"]:
			if pid != "scroll_tp":
				var pot: Dictionary = ItemGen.make_consumable(pid, 1)
				Game.add_item(pot, "belt")
			else:
				var sc2: Dictionary = ItemGen.make_consumable("scroll_tp", 4)
				Game.add_item(sc2, "inv")
	if args.has("demo_items"):
		var drng := RandomNumberGenerator.new()
		drng.seed = 4242
		Game.add_item(ItemGen.make_magic("long_sword", 20, drng), "inv")
		var rw_armor: Dictionary = ItemGen.base_item("quilted_armor")
		rw_armor["sockets"] = 2
		Game.add_item(rw_armor, "inv")
		var t1: Dictionary = ItemGen.make_rune("tal")
		var t2: Dictionary = ItemGen.make_rune("eth")
		Game.add_item(t1, "inv")
		Game.add_item(t2, "inv")
		Game.socket_item(rw_armor, t1)
		Game.socket_item(rw_armor, t2)
		for rb in ["rune_el", "rune_ral", "rune_ort", "rune_sol", "rune_ko", "rune_ohm"]:
			Game.add_item(ItemGen.make_rune(str(rb).replace("rune_", "")), "inv")
		for gb in ["gem_ruby_3", "gem_diamond_3", "gem_sapphire_3", "gem_topaz_3"]:
			Game.add_item(ItemGen.base_item(str(gb)), "inv")
		Game.add_item(ItemGen.make_jewel(20, drng), "inv")
		Game.add_item(ItemGen.make_charm("charm_small", 20, drng), "inv")
		Game.add_item(ItemGen.make_charm("charm_grand", 20, drng), "inv")
	if args.has("reveal"):
		Game.settings["always_labels"] = true
	if args.has("unlock_merc"):
		Game.character["unlocks"]["merc"] = true
	if args.has("demo_merc"):
		Game.character["unlocks"]["merc"] = true
		Game.gold_add(6000)
		Game.hire_mercenary(str(args["demo_merc"]))
	if sc == "play":
		_begin_game(area_id)
	else:
		world = World3DGame.new()
		world.name = "World"
		add_child(world)
		world.enter_area(area_id)
	if args.has("mobs") and world != null:
		world._debug_spawn_mobs_near_hero(int(args["mobs"]))
	if args.has("demo_bone") and world != null and world.hero != null:
		var demo_abs: float = 18.0 if args.has("demo_bone_hit") else 60.0
		world.hero.buffs["bone_armor"] = {"t": 48.0, "mods": {"def_pct": 30.0}, "absorb": demo_abs, "absorb_max": 60.0}
	if args.has("demo_summons") and world != null and world.hero != null:
		for si in 2:
			var sk_a: Actor = world._make_ally("skeleton", world.hero.position + Vector3(1.0 + si * 0.8, 0, 0.6 + si * 0.4), int(Game.character["level"]))
			if sk_a != null:
				sk_a.ally_expire = 45.0 - si * 7.0
		var go_a: Actor = world._make_ally("golem", world.hero.position + Vector3(-1.2, 0, 0.8), int(Game.character["level"]))
		if go_a != null:
			go_a.ally_expire = 60.0
	if args.has("demo_merc"):
		Game.character["unlocks"]["merc"] = true
		Game.gold_add(6000)
		Game.hire_mercenary("rogue_fire")
		for mb in ["short_bow", "leather_armor", "cap"]:
			var mit: Dictionary = ItemGen.base_item(str(mb))
			Game.add_item(mit, "inv")
			if str(mb) == "short_bow":
				Game.merc_equip("weapon", mit)
			elif str(mb) == "leather_armor":
				Game.merc_equip("armor", mit)
	if args.has("demo_chat") and game_ui != null and game_ui.get("chat_box") != null and world != null:
		await get_tree().process_frame
		var dcb = game_ui.get("chat_box")
		dcb.call("refresh")
		var dnm := "艾琳"
		if Game.character.get("mercenary") is Dictionary:
			dnm = str(Game.character["mercenary"].get("name", "艾琳"))
		dcb.call("_append_message", "你", "%s，前面好像有动静？" % dnm, Color(0.9, 0.86, 0.7))
		dcb.call("_append_message", dnm, "别慌，我的箭比你的心跳快。你只管往前冲。", Color(0.72, 0.85, 1.0))
	if args.has("demo_chest") and world != null and world.hero != null:
		var dc_node: Node3D = PropFactory.make("chest1", 42)
		dc_node.position = world.hero.position + Vector3(2.4, 0, 1.3)
		world.props_root.add_child(dc_node)
		var dc_ch: Dictionary = world._register_chest(dc_node, dc_node.position)
		if args.has("demo_chest_open"):
			world._open_chest(dc_ch)
	if args.has("demo_stash"):
		var ds_rng := RandomNumberGenerator.new()
		ds_rng.seed = 77
		for _dsi in 8:
			Game.add_item(ItemGen.make_random(12, [], ds_rng, 120.0), "stash")
		Game.sort_stash()
	if args.has("demo_staff") and world != null:
		var st_rng := RandomNumberGenerator.new()
		st_rng.seed = 7
		Game.sort_inventory(ItemGen.make_magic("long_staff", 8, st_rng))
		if args.has("debug_inv"):
			for itx in Game.character["inv"]:
				var szx: Vector2i = Game._item_size(itx)
				print("INV ", ItemGen.display_name(itx), " ", szx, " @", int(itx.get("ix", -1)), ",", int(itx.get("iy", -1)))
	if args.has("drop_demo") and world != null and world.hero != null:
		var dd_rng := RandomNumberGenerator.new()
		dd_rng.seed = 99
		world.spawn_ground_item(ItemGen.make_unique("the_gnasher"), world.hero.position + Vector3(1.4, 0, 0.4), false)
		world.spawn_ground_item(ItemGen.make_rare("short_bow", 6, dd_rng), world.hero.position + Vector3(-1.2, 0, 1.0), false)
		world.spawn_ground_item(ItemGen.make_magic("short_sword", 6, dd_rng), world.hero.position + Vector3(0.4, 0, 1.8), false)
		world.spawn_ground_item(ItemGen.base_item("gem_ruby_2"), world.hero.position + Vector3(2.2, 0, 1.6), false)
		world.spawn_ground_item(ItemGen.base_item("cap"), world.hero.position + Vector3(-2.2, 0, 0.2), false)
	if args.has("pos") and world != null and world.hero != null:
		var pp: PackedStringArray = str(args["pos"]).split(",")
		if pp.size() >= 2:
			world.hero.position = world.tile_center(int(pp[0]), int(pp[1]))
			world.cam_pivot.position = world.hero.position + Vector3(0, 1.0, 0)
	if args.has("camyaw") and world != null:
		world.cam_pivot.rotation_degrees.y = float(args["camyaw"])
	shot_path = str(args.get("shot", ""))
	shot_frames = int(args.get("frames", "24"))
	if args.has("open") and game_ui != null:
		_open_scenario_panel(str(args["open"]))
	if args.has("cast") and world != null:
		_scenario_cast(str(args["cast"]))


func _scenario_cast(sid: String) -> void:
	await get_tree().create_timer(0.5).timeout
	if world == null or world.hero == null:
		return
	world._debug_spawn_mobs_near_hero(3)
	await get_tree().create_timer(0.15).timeout
	var tgt: Actor = null
	var best := 1e9
	for a in world.actors:
		if a != null and is_instance_valid(a) and a.team == 2 and not a.is_dead:
			var d: float = world.hero.dist_to(a.position)
			if d < best:
				best = d
				tgt = a
	if tgt == null:
		return
	var sk: Dictionary = SkillsDB.SKILLS.get(sid, {})
	var typ: String = str(sk.get("type", ""))
	world.cast_hero_skill(sid, tgt.position, tgt if typ in ["melee", "beam", "charge"] else null)


func _open_scenario_panel(pname: String) -> void:
	await get_tree().create_timer(0.35).timeout
	if game_ui == null or world == null:
		return
	if pname == "dialog" or pname == "shop" or pname == "gamble" or pname == "merc":
		var best: Actor = null
		var bd := 1e9
		var want_npc: String = str(args.get("npc", ""))
		for a in world.actors:
			if a != null and is_instance_valid(a) and a.team == 3:
				if want_npc != "" and str(a.npc_id) == want_npc:
					best = a
					bd = -1.0
					continue
				var d: float = a.dist_to(world.hero.position)
				if want_npc == "" and d < bd:
					bd = d
					best = a
		if best != null:
			game_ui.open_dialog(best)
			if pname != "dialog":
				game_ui.panels["dialog"].set("page", pname)
				game_ui.panels["dialog"].call("refresh")
	elif pname == "stash":
		game_ui.open_inv("stash")
	elif pname == "mercpanel":
		game_ui.open_merc()
	elif pname == "save":
		game_ui.open_panel("pause")
		await get_tree().create_timer(0.1).timeout
		if game_ui.panels.has("pause"):
			game_ui.panels["pause"].call("_show_save_page")
	else:
		game_ui.open_panel(pname)


func _process(delta: float) -> void:
	_tick_autosave(delta)
	if shot_path != "" and not _shot_done:
		frame_count += 1
		if frame_count >= shot_frames:
			_shot_done = true
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_png(shot_path)
			print("screenshot saved: ", shot_path)
			get_tree().quit()


func _tick_autosave(delta: float) -> void:
	if args.has("scenario") or args.has("shot"):
		return
	if not bool(Game.settings.get("autosave", true)):
		return
	if world == null or game_ui == null or not Game.has_character:
		return
	if Game.current_slot < 0 or Game.current_slot >= 8:
		return
	if world.hero == null or world.hero.is_dead:
		return
	var area_now: String = str(world.area_id)
	if area_now != _last_autosave_area:
		_last_autosave_area = area_now
		_area_autosave_delay = 2.0
	elif _area_autosave_delay > 0.0:
		_area_autosave_delay -= delta
		if _area_autosave_delay <= 0.0:
			_do_autosave("切换区域", true)
			autosave_t = 0.0
	autosave_t += delta
	if autosave_t >= AUTOSAVE_INTERVAL:
		autosave_t = 0.0
		_do_autosave("定时", true)


func _do_autosave(reason: String, notify: bool = false) -> bool:
	if not Game.has_character:
		return false
	var stats: Dictionary = Game.character.get("stats", {})
	stats["autosaves"] = int(stats.get("autosaves", 0)) + 1
	Game.character["stats"] = stats
	var ok: bool = Game.save_game(Game.current_slot)
	if ok and notify and game_ui != null and game_ui.hud != null:
		game_ui.hud.add_message("已自动保存（%s）" % reason)
	return ok


# ===========================================================================
# normal game flow (filled in by the UI module)
# ===========================================================================
func _show_title() -> void:
	if title_ui == null:
		var ts = load("res://scripts/ui/title_screen.gd").new()
		title_ui = ts
		title_ui.set("main", self)
		add_child(title_ui)
	title_ui.call("open")
	if game_layer:
		game_layer.visible = false
	Audio.play_music("music_title")


func start_new_game(cls: String, char_name: String, hardcore: bool = false) -> void:
	Game.new_character(cls, char_name, hardcore)
	Game.current_slot = 0
	Game.save_game(0, "manual")
	_begin_game("rogue_encampment")


func continue_game(slot: int) -> void:
	if not Game.load_slot(slot):
		return
	Game.current_slot = slot
	_begin_game(str(Game.character.get("area", "rogue_encampment")))


func _begin_game(area_id: String) -> void:
	if title_ui:
		title_ui.visible = false
	if world == null:
		world = World3DGame.new()
		world.name = "World"
		add_child(world)
		var gui = load("res://scripts/ui/game_ui.gd").new()
		game_ui = gui
		add_child(gui)
		gui.setup(self, world)
	world.enter_area(area_id)
	autosave_t = 0.0
	_last_autosave_area = ""
	_area_autosave_delay = -1.0
	if game_ui:
		game_ui.on_enter_game()


func return_to_title() -> void:
	if Game.has_character:
		Game.save_game(Game.current_slot)
	if world:
		world.queue_free()
		world = null
	if game_ui:
		game_ui.queue_free()
		game_ui = null
	Audio.play_music("music_title")
	_show_title()


func _wait_frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _run_soak() -> void:
	var runner = load("res://scripts/dev/soak_runner.gd").new()
	runner.name = "SoakRunner"
	add_child(runner)
	runner.call("run", self, args)


func _run_autotest() -> void:
	print("AUTOTEST START")
	_show_title()
	await _wait_frames(4)
	for p in ["slots", "new", "menu"]:
		title_ui.call("_show", p)
		await _wait_frames(2)
	title_ui.visible = false
	print("AUTOTEST title pages OK")
	# ---------- UI smoke
	Game.new_character("paladin", "自动测试", false)
	Game.current_slot = 9
	Game.character["level"] = 22
	Game.character["stat_points"] = 40
	Game.character["skill_points"] = 80
	for sid in SkillsDB.SKILLS:
		if SkillsDB.SKILLS[sid]["cls"] == "paladin":
			Game.character["skills"][sid] = 5
	Game.recalc_stats(true)
	Game.character["life"] = Game.character["derived"]["life"]
	Game.character["mana"] = Game.character["derived"]["mana"]
	_begin_game("rogue_encampment")
	await _wait_frames(6)
	for p in ["inv", "char", "skill", "quest", "pause"]:
		game_ui.open_panel(p)
		await _wait_frames(2)
		game_ui.close_panel(p)
	game_ui.open_inv("stash")
	await _wait_frames(2)
	game_ui.close_panel("inv")
	var npc_count := 0
	for npc in world.actors.duplicate():
		if npc != null and is_instance_valid(npc) and npc.team == 3:
			npc_count += 1
			game_ui.open_dialog(npc)
			await _wait_frames(2)
			for pg in ["shop", "gamble", "merc", "travel"]:
				game_ui.panels["dialog"].set("page", pg)
				game_ui.panels["dialog"].call("refresh")
				await _wait_frames(1)
			game_ui.close_panel("dialog")
	print("AUTOTEST ui OK npcs=", npc_count)
	# ---------- training dummy smoke (town camp)
	var dummy: Actor = world.training_dummy
	var dummy_ok: bool = dummy != null and is_instance_valid(dummy) and dummy.has_meta("dummy")
	var click_ok: bool = dummy_ok and world._actor_at(dummy.position, [2]) == dummy
	var hp0: float = dummy.hp if dummy_ok else 0.0
	if dummy_ok:
		var dv: Vector3 = dummy.position - world.hero.position
		dv.y = 0.0
		if dv.length() > 0.01:
			world.hero.position = dummy.position - dv.normalized() * 1.6
		for _attempt in 4:
			world.hero.target = dummy
			world.hero.attack_cd = 0.0
			await _wait_frames(26)
			if dummy.hp < hp0:
				break
	var dummy_hit: bool = dummy_ok and dummy.hp < hp0
	var dummy_drop: float = hp0 - (dummy.hp if dummy_ok else 0.0)
	var dummy_reset := false
	if dummy_ok:
		world._apply_damage(world.hero, dummy, {"phys": [1.0e7, 1.0e7]}, {"attack": false, "silent": true})
		dummy_reset = is_equal_approx(dummy.hp, dummy.max_hp) and not dummy.is_dead
		world.hero.target = null
	print("AUTOTEST dummy exists=", dummy_ok, " clickable=", click_ok, " hit=", dummy_hit, " reset=", dummy_reset, " hp_drop=", snappedf(dummy_drop, 0.1))
	# ---------- area generation smoke
	var bad_exits := 0
	for eaid in WorldDB.AREAS:
		for e1 in WorldDB.AREAS[eaid].get("exits", []):
			var tgt: String = str(e1.get("to", ""))
			if not WorldDB.AREAS.has(tgt):
				print("AUTOTEST bad exit ", eaid, " -> ", tgt)
				bad_exits += 1
				continue
			var has_back := false
			for e2 in WorldDB.AREAS[tgt].get("exits", []):
				if str(e2.get("to", "")) == eaid:
					has_back = true
					break
			if not has_back:
				print("AUTOTEST no return exit ", eaid, " -> ", tgt)
				bad_exits += 1
	print("AUTOTEST exits OK bad=", bad_exits)
	var aids: Array = WorldDB.AREAS.keys()
	var okc := 0
	var wpc := 0
	var wp_missing := 0
	for aid in aids:
		if not WorldDB.AREAS.has(aid):
			print("AUTOTEST missing area ", aid)
			continue
		var t0: int = Time.get_ticks_msec()
		world.enter_area(aid)
		await _wait_frames(2)
		okc += 1
		if str(world.area["kind"]) != "town" and bool(world.area.get("waypoint", false)):
			wpc += 1
			if world.map.waypoint == Vector2i(-1, -1):
				print("AUTOTEST waypoint MISSING ", aid)
				wp_missing += 1
		print("AUTOTEST area ", aid, " ms=", Time.get_ticks_msec() - t0, " actors=", world.actors.size(), " hero=", world.hero != null)
	print("AUTOTEST waypoints OK areas=", wpc, " missing=", wp_missing)
	print("AUTOTEST areas OK count=", okc)
	# ---------- bestiary validation
	var mbad := 0
	var used_types := {}
	for maid in WorldDB.AREAS:
		var mar: Dictionary = WorldDB.AREAS[maid]
		for mid in mar.get("monsters", []):
			if not MonstersDB.TYPES.has(str(mid)):
				print("AUTOTEST bad area monster ", maid, " ", str(mid))
				mbad += 1
			else:
				used_types[str(mid)] = true
		if mar.has("boss") and not MonstersDB.TYPES.has(str(mar["boss"].get("type", ""))):
			print("AUTOTEST bad area boss ", maid)
			mbad += 1
		for su in mar.get("super_uniques", []):
			if not MonstersDB.TYPES.has(str(su.get("type", ""))):
				print("AUTOTEST bad super unique ", maid, " ", str(su.get("type", "")))
				mbad += 1
	var sprite_ok := {}
	var _sprite_bad := 0
	for mtid in MonstersDB.TYPES:
		var mtd: Dictionary = MonstersDB.TYPES[mtid]
		var spn: String = str(mtd.get("sprite", ""))
		if not CharBuilder.SPECS.has(spn):
			print("AUTOTEST bad monster sprite ", mtid, " ", spn)
			mbad += 1
			continue
		if sprite_ok.has(spn):
			continue
		var mmodel: ActorModel = CharBuilder.build(spn, Color.WHITE, 1.0)
		if mmodel == null or mmodel.get_child_count() == 0:
			print("AUTOTEST bad monster model ", spn)
			mbad += 1
		else:
			sprite_ok[spn] = true
		if mmodel != null:
			mmodel.queue_free()
	print("AUTOTEST bestiary OK bad=", mbad, " types=", MonstersDB.TYPES.size(), " used=", used_types.size(), " sprites=", sprite_ok.size())
	# ---------- quest data validation
	var qbad := 0
	for qid in QuestDB.QUESTS:
		var q: Dictionary = QuestDB.QUESTS[qid]
		var obj: Dictionary = q.get("objective", {})
		var typ: String = str(obj.get("type", ""))
		match typ:
			"kill_boss":
				if not WorldDB.AREAS.has(str(obj.get("area", ""))):
					print("AUTOTEST bad quest area ", qid)
					qbad += 1
				if not MonstersDB.TYPES.has(str(obj.get("boss", ""))):
					print("AUTOTEST bad quest boss ", qid, " ", str(obj.get("boss", "")))
					qbad += 1
			"kill_all":
				if not WorldDB.AREAS.has(str(obj.get("area", ""))):
					print("AUTOTEST bad quest area ", qid)
					qbad += 1
			"pickup_item":
				if not ItemsDB.BASES.has(str(obj.get("item", ""))):
					print("AUTOTEST bad quest item ", qid)
					qbad += 1
				if str(obj.get("area", "")) != "" and not WorldDB.AREAS.has(str(obj.get("area", ""))):
					print("AUTOTEST bad quest spawn area ", qid)
					qbad += 1
			"assemble":
				for pp in obj.get("parts", []):
					if not ItemsDB.BASES.has(str(pp)):
						print("AUTOTEST bad quest part ", qid, " ", str(pp))
						qbad += 1
				if not ItemsDB.BASES.has(str(obj.get("result", ""))):
					print("AUTOTEST bad quest result ", qid)
					qbad += 1
				for sb in obj.get("spawn", {}):
					if not WorldDB.AREAS.has(str(obj["spawn"][sb])):
						print("AUTOTEST bad quest spawn area ", qid)
						qbad += 1
			"interact":
				if str(obj.get("area", "")) != "" and not WorldDB.AREAS.has(str(obj.get("area", ""))):
					print("AUTOTEST bad quest area ", qid)
					qbad += 1
			_:
				print("AUTOTEST bad quest type ", qid, " ", typ)
				qbad += 1
		for key in ["giver", "turnin"]:
			var nid: String = str(q.get(key, ""))
			if nid != "" and not QuestDB.NPCS.has(nid):
				print("AUTOTEST bad quest npc ", qid, " ", key, "=", nid)
				qbad += 1
		for ns in q.get("npc_spawns", []):
			if not QuestDB.NPCS.has(str(ns.get("npc", ""))) or not WorldDB.AREAS.has(str(ns.get("area", ""))):
				print("AUTOTEST bad quest npc spawn ", qid)
				qbad += 1
	for bid in ItemsDB.BASES:
		if str(ItemsDB.BASES[bid].get("kind", "")) == "quest":
			var qi: Dictionary = ItemGen.make_quest_item(bid)
			if qi.is_empty() or ItemGen.display_name(qi) == "" or ItemGen.describe(qi).size() < 3:
				print("AUTOTEST bad quest item base ", bid)
				qbad += 1
	print("AUTOTEST quest data OK bad=", qbad, " quests=", QuestDB.QUESTS.size(), " quest_bases=", ItemsDB.BASES.size())
	# ---------- side quest item flow
	Game.new_character("paladin", "任务测试", false)
	Game.current_slot = 9
	world.enter_area("lut_gholein")
	await _wait_frames(2)
	for bid2 in ["horadric_cube", "staff_of_kings", "viper_amulet"]:
		var qit: Dictionary = ItemGen.make_quest_item(bid2)
		Game.add_item(qit, "inv")
		world._on_item_picked(qit)
	var staff_ok: bool = world._quest_state("q13_staff") == 3 and world._count_item("horadric_staff") == 1 and world._count_item("horadric_cube") == 1 and world._count_item("staff_of_kings") == 0
	var sun_ok: bool = world._quest_state("q12_tainted_sun") == 2
	print("AUTOTEST quest staff assembled=", staff_ok, " tainted_sun=", sun_ok, " states=", world._quest_state("q12_tainted_sun"), "/", world._quest_state("q13_staff"))
	Game.character["quests"]["q1_den"] = {"state": 3, "progress": 1}
	world.start_quest("q10_tools")
	world.enter_area("barracks")
	await _wait_frames(2)
	var malus_found := false
	for wi in world.world_items:
		var mit = wi.get("item", null)
		if mit is Dictionary and str(mit.get("base", "")) == "horadric_malus":
			malus_found = true
	print("AUTOTEST quest malus spawned=", malus_found, " state=", world._quest_state("q10_tools"))
	Game.character["quests"]["q6_duriel"] = {"state": 3, "progress": 1}
	world.enter_area("spider_forest")
	await _wait_frames(2)
	var jade_entry: Dictionary = {}
	for wi2 in world.world_items:
		var jit = wi2.get("item", null)
		if jit is Dictionary and str(jit.get("base", "")) == "jade_figurine":
			jade_entry = wi2
	if not jade_entry.is_empty():
		world._pickup_ground_item(jade_entry)
	var life0: int = int(Game.character.get("bonuses", {}).get("life", 0))
	var golden_state: int = world._quest_state("q17_golden_bird")
	if golden_state == 2:
		world.turn_in_quest("q17_golden_bird")
	var life1: int = int(Game.character.get("bonuses", {}).get("life", 0))
	print("AUTOTEST quest golden_bird found=", not jade_entry.is_empty(), " state=", golden_state, " life_bonus=", life1 - life0)
	Game.character["quests"]["q8_diablo"] = {"state": 3, "progress": 1}
	world.start_quest("q23_prison")
	world.enter_area("frozen_river")
	await _wait_frames(2)
	var anya_actor: Actor = null
	for ac in world.actors:
		if ac != null and is_instance_valid(ac) and ac.team == 3 and ac.id == "frozen_anya":
			anya_actor = ac
			break
	var anya_ok := false
	if anya_actor != null:
		var pot: Dictionary = ItemGen.make_consumable("potion_thawing", 1)
		Game.add_item(pot, "inv")
		anya_ok = world.on_interact_frozen_anya(anya_actor)
	print("AUTOTEST quest frozen_anya spawned=", anya_actor != null, " rescued=", anya_ok, " state=", world._quest_state("q23_prison"))
	# ---------- super unique spawn smoke
	Game.new_character("paladin", "图鉴测试", false)
	world.enter_area("cold_plains")
	await _wait_frames(3)
	var su_names: Array = []
	for su_actor2 in world.actors:
		if su_actor2 != null and is_instance_valid(su_actor2) and su_actor2.team == 2 and su_actor2.unique and not su_actor2.boss:
			su_names.append(str(su_actor2.display_name))
	var su_found: bool = su_names.has("冷鸦") and su_names.has("毕须博须")
	print("AUTOTEST super_unique spawned=", su_found, " names=", su_names)
	# ---------- equipment v4: runes, gems, sockets, runewords, charms, cube, services
	var e_rng := RandomNumberGenerator.new()
	e_rng.seed = 12345
	var ebad := 0
	for rid2 in ItemsDB.RUNE_ORDER:
		if not ItemsDB.BASES.has(rid2):
			ebad += 1
	for gt2 in ItemsDB.GEM_TYPES:
		for gi2 in 4:
			if not ItemsDB.BASES.has("gem_%s_%d" % [str(gt2), gi2]):
				ebad += 1
	for rwid in ItemsDB.RUNEWORDS:
		var rwd: Dictionary = ItemsDB.RUNEWORDS[rwid]
		for rr in rwd["runes"]:
			if not ItemsDB.BASES.has(str(rr)):
				ebad += 1
	for ucid in ["gheeds_fortune", "annihilus", "hellfire_torch"]:
		if not ItemsDB.UNIQUES.has(ucid) or not ItemsDB.BASES.has(str(ItemsDB.UNIQUES[ucid]["base"])):
			ebad += 1
	Game.new_character("paladin", "装备测试", false)
	Game.current_slot = 9
	world.enter_area("rogue_encampment")
	await _wait_frames(2)
	# runeword: Stealth = Tal + Eth in a 2-socket armor
	var armor_it: Dictionary = ItemGen.base_item("quilted_armor")
	armor_it["sockets"] = 2
	Game.add_item(armor_it, "inv")
	var tal_it: Dictionary = ItemGen.make_rune("tal")
	var eth_it: Dictionary = ItemGen.make_rune("eth")
	Game.add_item(tal_it, "inv")
	Game.add_item(eth_it, "inv")
	var sk1: bool = Game.socket_item(armor_it, tal_it)
	var sk2: bool = Game.socket_item(armor_it, eth_it)
	var rw_mods: Dictionary = ItemGen.item_mods(armor_it)
	var rw_ok: bool = sk1 and sk2 and str(armor_it.get("runeword", "")) == "stealth" and int(rw_mods.get("fcr", 0)) >= 25 and (ItemGen.display_name(armor_it) as String).find("潜行") >= 0
	print("AUTOTEST equip runeword stealth=", rw_ok, " name=", ItemGen.display_name(armor_it))
	# gem socket + charm carried + ethereal + class restriction
	var sword_it: Dictionary = ItemGen.base_item("long_sword")
	sword_it["sockets"] = 1
	Game.add_item(sword_it, "inv")
	var ruby_it: Dictionary = ItemGen.make_gem("ruby", 3)
	Game.add_item(ruby_it, "inv")
	var gem_ok: bool = Game.socket_item(sword_it, ruby_it) and int(ItemGen.item_mods(sword_it).get("life", 0)) >= 30
	var charm_it: Dictionary = ItemGen.make_charm("charm_small", 10, e_rng)
	Game.add_item(charm_it, "inv")
	var em: Dictionary = Game.equip_mods()
	var charm_applied := false
	for ck in charm_it.get("mods", {}):
		if absf(float(em.get(ck, 0.0)) - float(charm_it["mods"][ck])) < 0.01:
			charm_applied = true
	var eth_w: Dictionary = ItemGen.base_item("long_sword")
	var wd_norm: Array = ItemGen.weapon_damage(eth_w, 0.0, 0.0, {})
	eth_w["ethereal"] = true
	var wd_eth: Array = ItemGen.weapon_damage(eth_w, 0.0, 0.0, {})
	var eth_ok: bool = int(wd_eth[1]) == int(round(float(wd_norm[1]) * 1.5))
	print("AUTOTEST equip gem=", gem_ok, " charm=", charm_applied, " ethereal=", eth_ok)
	var sc_it: Dictionary = ItemGen.base_item("preserved_head")
	Game.character["cls"] = "paladin"
	var class_block: String = Game.requirements_met(sc_it)
	Game.character["cls"] = "necromancer"
	var class_ok: bool = class_block.find("死灵法师") >= 0 and Game.requirements_met(sc_it) == ""
	Game.character["cls"] = "paladin"
	print("AUTOTEST equip class_restrict=", class_ok)
	# cube: rune upgrade / gem upgrade / craft / reroll / socket recipe
	Game.character["inv"].clear()
	for _i in 3:
		Game.add_item(ItemGen.make_rune("el"), "inv")
	var ur_ok: bool = Game.cube_upgrade_runes() and Game._inv_count("rune_eld") >= 1 and Game._inv_count("rune_el") == 0
	for _i2 in 3:
		Game.add_item(ItemGen.make_gem("topaz", 0), "inv")
	var ug_ok: bool = Game.cube_upgrade_gems() and Game._inv_count("gem_topaz_1") >= 1
	var magic_it: Dictionary = ItemGen.make_magic("short_sword", 10, e_rng)
	Game.add_item(magic_it, "inv")
	Game.add_item(ItemGen.make_jewel(10, e_rng), "inv")
	Game.add_item(ItemGen.make_rune("ral"), "inv")
	Game.add_item(ItemGen.make_gem("diamond", 3), "inv")
	var craft_ok: bool = Game.cube_craft(magic_it) and str(magic_it.get("rarity", "")) == "crafted"
	var magic2: Dictionary = ItemGen.make_magic("quilted_armor", 10, e_rng)
	Game.add_item(magic2, "inv")
	for _i3 in 3:
		Game.add_item(ItemGen.make_gem("sapphire", 3), "inv")
	var reroll_call: bool = Game.cube_reroll_magic(magic2)
	var reroll_ok: bool = reroll_call and Game._inv_count("gem_sapphire_3") == 0
	var armor2: Dictionary = ItemGen.base_item("quilted_armor")
	Game.add_item(armor2, "inv")
	Game.add_item(ItemGen.make_rune("ral"), "inv")
	Game.add_item(ItemGen.make_rune("thul"), "inv")
	Game.add_item(ItemGen.make_gem("amethyst", 3), "inv")
	var sock_before := 0
	for sit in Game.character["inv"]:
		if sit is Dictionary and str(ItemGen.base_of(sit).get("kind", "")) == "armor":
			sock_before += int(sit.get("sockets", 0))
	var sock_call: bool = Game.cube_socket_first()
	var sock_after := 0
	for sit2 in Game.character["inv"]:
		if sit2 is Dictionary and str(ItemGen.base_of(sit2).get("kind", "")) == "armor":
			sock_after += int(sit2.get("sockets", 0))
	var sock_recipe_ok: bool = sock_call and sock_after == sock_before + 1
	print("AUTOTEST equip cube rune_up=", ur_ok, " gem_up=", ug_ok, " craft=", craft_ok, " reroll_gems_used=", reroll_ok, " socket_recipe=", sock_recipe_ok)
	# base upgrade: long sword + Ral + Sol + perfect emerald -> rune sword
	Game.character["inv"].clear()
	var up_item: Dictionary = ItemGen.base_item("long_sword")
	Game.add_item(up_item, "inv")
	Game.add_item(ItemGen.make_rune("ral"), "inv")
	Game.add_item(ItemGen.make_rune("sol"), "inv")
	Game.add_item(ItemGen.make_gem("emerald", 3), "inv")
	var up_ok: bool = Game.cube_upgrade_base(up_item) and str(up_item.get("base", "")) == "rune_sword" and int(ItemGen.weapon_damage(up_item, 0.0, 0.0, {}).get(1)) >= 40
	print("AUTOTEST equip base_upgrade=", up_ok)
	# token + respec
	var cls_base: Dictionary = ClassesDB.CLASSES["paladin"]
	Game.character["str"] = int(cls_base["str"]) + 5
	Game.character["stat_points"] = 0
	Game.character["skills"]["sacrifice"] = 2
	Game.character["skill_points"] = 0
	for en in ["essence_andariel", "essence_duriel", "essence_mephisto", "essence_diablo", "essence_baal"]:
		Game.add_item(ItemGen.base_item(str(en)), "inv")
	var tok_ok: bool = Game.cube_make_token() and Game._inv_count("token_of_absolution") == 1
	var respec_ok: bool = Game.respec() and int(Game.character["str"]) == int(cls_base["str"]) and int(Game.character["stat_points"]) >= 5 and int(Game.character["skill_points"]) >= 2
	print("AUTOTEST equip token=", tok_ok, " respec=", respec_ok)
	# quest services: imbue / socket / personalize (once per difficulty)
	Game.character["inv"].clear()
	Game.add_item(ItemGen.base_item("leather_armor"), "inv")
	var imbue_call: bool = Game.imbue_first()
	var imbue_has_rare := false
	for iit in Game.character["inv"]:
		if iit is Dictionary and str(iit.get("rarity", "")) == "rare":
			imbue_has_rare = true
	var imbue_ok: bool = imbue_call and imbue_has_rare
	Game.character["inv"].clear()
	var white_armor: Dictionary = ItemGen.base_item("ring_mail")
	Game.add_item(white_armor, "inv")
	var sock_svc_ok: bool = Game.socket_service_first()
	var svc_used := 0
	for svit in Game.character["inv"]:
		if svit is Dictionary and int(svit.get("sockets", 0)) > 0 and str(svit.get("rarity", "normal")) == "normal":
			svc_used += 1
	var pers_ok: bool = Game.personalize_first()
	var pers_has := false
	for pit in Game.character["inv"]:
		if pit is Dictionary and str(pit.get("personalized", "")) == str(Game.character["name"]):
			pers_has = true
	print("AUTOTEST equip services imbue=", imbue_ok, " socket=", sock_svc_ok and svc_used >= 1, " personalize=", pers_ok and pers_has)
	# boss drops: essence + countess runes (direct hook calls)
	var fake_boss := Actor.new()
	fake_boss.id = "andariel"
	fake_boss.position = world.hero.position
	world._quest_monster_hooks(fake_boss)
	var essence_found := false
	for wi3 in world.world_items:
		var wj = wi3.get("item", null)
		if wj is Dictionary and str(wj.get("base", "")) == "essence_andariel":
			essence_found = true
	fake_boss.id = "the_countess"
	world._quest_monster_hooks(fake_boss)
	var rune_on_ground := false
	for wi4 in world.world_items:
		var wj2 = wi4.get("item", null)
		if wj2 is Dictionary and str(ItemGen.base_of(wj2).get("kind", "")) == "rune":
			rune_on_ground = true
	fake_boss.free()
	print("AUTOTEST equip boss_drop essence=", essence_found, " countess_runes=", rune_on_ground)
	print("AUTOTEST equip data OK bad=", ebad, " bases=", ItemsDB.BASES.size(), " runes=", ItemsDB.RUNE_ORDER.size(), " gems=", ItemsDB.GEM_TYPES.size() * 4, " runewords=", ItemsDB.RUNEWORDS.size(), " uniques=", ItemsDB.UNIQUES.size())
	# ---------- mercenary: types, equip, auras, revive, level sync, dismiss
	var merc_bad := 0
	for mt in MercsDB.TYPES:
		var mdef: Dictionary = MercsDB.TYPES[mt]
		if not CharBuilder.SPECS.has(str(mdef.get("sprite", ""))):
			merc_bad += 1
		if not (str(mdef.get("style", "")) in ["bow", "melee", "caster"]):
			merc_bad += 1
	var m_act1 := MercsDB.types_for_act(1).size()
	var m_act2 := MercsDB.types_for_act(2).size()
	var m_act3 := MercsDB.types_for_act(3).size()
	var m_act5 := MercsDB.types_for_act(5).size()
	print("AUTOTEST merc data OK bad=", merc_bad, " types=", MercsDB.TYPES.size(), " act1=", m_act1, " act2=", m_act2, " act3=", m_act3, " act5=", m_act5)
	Game.new_character("paladin", "佣兵测试", false)
	Game.current_slot = 9
	Game.character["unlocks"]["merc"] = true
	Game.character["level"] = 10
	world.enter_area("rogue_encampment")
	await _wait_frames(2)
	var none_ok: bool = not (Game.character.get("mercenary") is Dictionary)
	Game.gold_add(6000)
	var gold0: int = int(Game.character["gold"])
	var hire_ok: bool = Game.hire_mercenary("rogue_fire")
	var merc1 = Game.character.get("mercenary")
	var cost_ok: bool = (gold0 - int(Game.character["gold"])) == MercsDB.hire_cost("rogue_fire", 10)
	var actor_ok := false
	if merc1 is Dictionary:
		for a in world.actors:
			if a != null and is_instance_valid(a) and a.ally_kind == "merc" and not a.is_dead:
				actor_ok = true
	var bow: Dictionary = ItemGen.base_item("short_bow")
	var m_sword: Dictionary = ItemGen.base_item("long_sword")
	var armor_it2: Dictionary = ItemGen.base_item("leather_armor")
	Game.add_item(bow, "inv")
	Game.add_item(m_sword, "inv")
	Game.add_item(armor_it2, "inv")
	var eq_bow: bool = Game.merc_equip("weapon", bow) and str(merc1["equip"]["weapon"].get("base", "")) == "short_bow"
	var eq_bad: bool = not Game.merc_equip("weapon", m_sword)
	var eq_armor: bool = Game.merc_equip("armor", armor_it2) and merc1["equip"]["armor"] != null
	var uneq: bool = Game.merc_unequip("armor") and merc1["equip"]["armor"] == null
	print("AUTOTEST merc hire=", hire_ok and actor_ok and none_ok and cost_ok, " equip=", eq_bow and eq_bad and eq_armor and uneq, " name=", (str(merc1.get("name", "")) if merc1 is Dictionary else ""))
	# mercenary panel (O): open, drag helm from inventory onto slot, right-click to unequip
	var mp_cap_it: Dictionary = ItemGen.base_item("cap")
	Game.add_item(mp_cap_it, "inv")
	game_ui.open_merc()
	await _wait_frames(2)
	var mp_invp = game_ui.panels.get("inv", null)
	var mp_panel_open: bool = mp_invp != null and str(mp_invp.get("mode")) == "merc" and bool(mp_invp.visible)
	var mp_drag_ok := false
	var mp_unequip_ok := false
	if mp_panel_open:
		var mp_helm_rect := Rect2(0, 0, 0, 0)
		for es in mp_invp.get("_equip_slots"):
			if str(es["slot"]) == "helm":
				mp_helm_rect = es["rect"]
		var mp_cap_rect: Rect2 = mp_invp.call("_inv_rect", mp_cap_it)
		mp_invp.call("_on_left", mp_cap_rect.position + Vector2(5, 5), false)
		var mp_held: Dictionary = mp_invp.get("held")
		mp_invp.call("_on_left", mp_helm_rect.position + Vector2(8, 8), false)
		var mp_merc = Game.character.get("mercenary")
		mp_drag_ok = not mp_held.is_empty() and mp_merc is Dictionary and mp_merc["equip"]["helm"] == mp_cap_it
		if mp_drag_ok:
			mp_invp.call("_on_right", mp_helm_rect.position + Vector2(8, 8))
			var mp_merc2 = Game.character.get("mercenary")
			mp_unequip_ok = mp_merc2 is Dictionary and mp_merc2["equip"]["helm"] == null and Game.character["inv"].has(mp_cap_it)
	game_ui.close_panel("inv")
	print("AUTOTEST merc_panel open=", mp_panel_open, " drag_equip=", mp_drag_ok, " right_unequip=", mp_unequip_ok)
	# merc auto-drinks a healing potion from belt/inventory when badly hurt
	var mp_merc_actor: Actor = null
	for ma in world.actors:
		if ma != null and is_instance_valid(ma) and ma.ally_kind == "merc" and not ma.is_dead:
			mp_merc_actor = ma
			break
	var mp_auto_ok := false
	if mp_merc_actor != null:
		var mp_potions0 := 0
		for mb2 in 4:
			if Game.character["belt"][mb2] is Dictionary:
				mp_potions0 += 1
		for mip in Game.character["inv"]:
			if mip is Dictionary and str(ItemGen.base_of(mip).get("kind", "")) == "potion":
				mp_potions0 += 1
		mp_merc_actor.hp = mp_merc_actor.max_hp * 0.2
		world._merc_potion_t = 0.0
		world._update_merc_potions(0.0)
		var mp_potions1 := 0
		for mb3 in 4:
			if Game.character["belt"][mb3] is Dictionary:
				mp_potions1 += 1
		for mip2 in Game.character["inv"]:
			if mip2 is Dictionary and str(ItemGen.base_of(mip2).get("kind", "")) == "potion":
				mp_potions1 += 1
		mp_auto_ok = mp_merc_actor.hp > mp_merc_actor.max_hp * 0.2 and mp_potions1 < mp_potions0
	print("AUTOTEST merc_auto_potion healed=", mp_auto_ok)
	# mercenary HUD chat box: lives on the normal gameplay screen (no modal panel), live state as context
	await _wait_frames(2)
	var chatbox = game_ui.get("chat_box")
	var chat_open: bool = chatbox != null and bool(chatbox.visible)
	var chat_prompt := ""
	var chat_framework := false
	if chatbox != null:
		chat_prompt = str(chatbox.call("_build_system_prompt"))
		var oa_node = get_node_or_null("/root/OpenAgentic")
		var configured_ok: bool = bool(chatbox.call("_configure_agent"))
		if oa_node != null:
			var oa_tools = oa_node.get("tools")
			chat_framework = configured_ok and str(oa_node.get("save_id")) == ("slot_%d" % int(Game.current_slot)) and oa_node.get("provider") != null and str(oa_node.get("model")) != "" and oa_tools != null and oa_tools.has_method("names") and oa_tools.names().has("get_game_state") and oa_tools.names().has("merc_hold") and oa_tools.names().has("merc_focus") and oa_tools.names().has("merc_attack") and oa_tools.names().has("merc_clear") and oa_tools.names().has("merc_sell_junk") and oa_tools.names().has("remember_this")
	var prov_script = load("res://scripts/ai/deepseek_chat_provider.gd")
	var prov = prov_script.new("https://api.deepseek.com/chat/completions", "test-key", 1.0)
	var conv_msgs = prov.call("_to_chat_messages", [{"role": "user", "content": "你好"}, {"type": "function_call", "call_id": "c1", "name": "get_game_state", "arguments": "{}"}, {"type": "function_call_output", "call_id": "c1", "output": "{\"text\":\"ok\"}"}], "系统提示")
	var conv_ok: bool = conv_msgs is Array and conv_msgs.size() == 4 and str(conv_msgs[0].get("role", "")) == "system" and str(conv_msgs[1].get("role", "")) == "user" and str(conv_msgs[2].get("role", "")) == "assistant" and conv_msgs[2].has("tool_calls") and str(conv_msgs[3].get("role", "")) == "tool"
	var voice_node = chatbox.get("voice") if chatbox != null else null
	var voice_ok: bool = voice_node != null and chatbox.get("mic_btn") != null and chatbox.get("speech_btn") != null and FileAccess.file_exists(ProjectSettings.globalize_path("res://tools/voice_bridge.mjs")) and FileAccess.file_exists(ProjectSettings.globalize_path("res://scripts/ai/merc_voice.gd"))
	var silence_guard_ok := false
	if voice_node != null:
		var silent_pcm := PackedByteArray()
		silent_pcm.resize(200)
		silent_pcm.fill(0)
		var lp := PackedByteArray()
		lp.resize(2)
		lp.encode_s16(0, 1200)
		silence_guard_ok = int(voice_node.call("_pcm16_peak", silent_pcm)) == 0 and int(voice_node.call("_pcm16_peak", lp)) == 1200
	var chat_ok: bool = chat_open and chat_framework and conv_ok and voice_ok and silence_guard_ok and chat_prompt.contains("佣兵") and chat_prompt.contains(str(Game.character.get("name", ""))) and chat_prompt.contains("罗格营地") and chat_prompt.contains("merc_hold") and chat_prompt.contains("merc_clear") and chat_prompt.contains("merc_sell_junk") and chat_prompt.contains("战术指令工具") and not GameUI.PANEL_SCRIPTS.has("chat")
	print("AUTOTEST merc_chat hud_box=", chat_open, " context=", chat_ok, " framework=", chat_framework, " provider_conv=", conv_ok, " voice=", voice_ok, " silence_guard=", silence_guard_ok)
	# mercenary "text eyes": silent event memories with importance-based forgetting
	MercMemory.clear()
	var mm_msg0: int = int(chatbox.get("msg_box").get_child_count()) if chatbox != null and chatbox.get("msg_box") != null else 0
	var mm_normal: bool = MercMemory.on_monster_killed({"display_name": "沉沦魔"}) and MercMemory.on_monster_killed({"display_name": "沉沦魔"}) and MercMemory.on_monster_killed({"display_name": "僵尸"})
	var mm_boss: bool = MercMemory.on_monster_killed({"id": "andariel", "display_name": "安达利尔", "boss": true, "unique": true, "unique_title": "痛苦女王"})
	var mm_item: Dictionary = ItemGen.make_unique("gheeds_fortune")
	var mm_drop: bool = not mm_item.is_empty() and MercMemory.on_item_dropped(mm_item)
	var mm_plain: bool = MercMemory.on_item_dropped(ItemGen.base_item("short_bow"))
	var mm_ctx: String = MercMemory.render_context()
	var mm_events: Array = Game.character["mercenary"]["memory"]["events"]
	var mm_kill_ok := false
	for me in mm_events:
		if me is Dictionary and str(me.get("kind", "")) == "kill":
			var mc: Dictionary = me.get("counts", {})
			mm_kill_ok = int(mc.get("沉沦魔", 0)) == 2 and int(mc.get("僵尸", 0)) == 1
	var mm_half_a: float = MercMemory.decay_strength({"importance": 1, "ts": 0.0}, 900.0)
	var mm_half_b: float = MercMemory.decay_strength({"importance": 4, "ts": 0.0}, 900.0)
	var mm_decay: bool = mm_half_a < 0.35 and mm_half_b > 0.95
	var mm_silent: bool = chatbox != null and chatbox.get("msg_box") != null and int(chatbox.get("msg_box").get_child_count()) == mm_msg0
	var mm_json_ok: bool = JSON.stringify(Game.character["mercenary"].get("memory", {})).length() > 2
	var mm_ok: bool = mm_normal and mm_boss and mm_drop and not mm_plain and mm_kill_ok and mm_decay and mm_silent and mm_json_ok and mm_ctx.contains("击杀首领：安达利尔") and mm_ctx.contains("掉落：暗金") and mm_ctx.contains("沉沦魔 ×2") and not mm_ctx.contains("short_bow")
	print("AUTOTEST merc_memory kill=", mm_kill_ok, " boss=", mm_boss, " drop=", mm_drop, " trivial_ignored=", not mm_plain, " decay=", mm_decay, " silent=", mm_silent, " context=", mm_ok)
	# expanded memory: milestones, remember_this tool, self/player events, quests/areas/NPCs
	var mm_hired: bool = MercMemory.on_hired()
	var mm_ms_ok: bool = mm_hired and (Game.character["mercenary"]["memory"]["milestones"] as Dictionary).has("boss_andariel") and (Game.character["mercenary"]["memory"]["milestones"] as Dictionary).has("first_unique")
	var mm_note_ok: bool = MercMemory.remember_note("玩家说他怕蜘蛛", 3) and MercMemory.render_context().contains("记下的事：玩家说他怕蜘蛛")
	chatbox.set("_turn_note_used", false)
	var mm_tool1: Dictionary = chatbox.call("_tool_remember", {"text": "你答应下次打 BOSS 不会丢下我", "importance": 4})
	var mm_tool2: Dictionary = chatbox.call("_tool_remember", {"text": "第二条不该写进去", "importance": 3})
	var mm_turn_limit: bool = bool(mm_tool1.get("ok", false)) and not bool(mm_tool2.get("ok", true))
	var mm_dead: bool = MercMemory.on_player_died({"display_name": "安达利尔"}) and MercMemory.on_player_died({"display_name": "安达利尔"})
	var mm_potion: bool = MercMemory.on_merc_potion("治疗药剂", 12, 30) and MercMemory.on_merc_potion("治疗药剂", 10, 45)
	var mm_quest: bool = MercMemory.on_quest_started("q_test", "测试任务") and MercMemory.on_quest_finished("q_test", "测试任务")
	var mm_wp: bool = MercMemory.on_waypoint_found("test_area", "测试小站")
	var mm_area: bool = MercMemory.on_enter_area("test_area", {"name": "测试之地", "act": 2, "kind": "town"})
	var mm_npc: bool = MercMemory.on_met_npc({"npc_id": "cain", "display_name": "迪卡·凯恩"})
	var mm_downed: bool = MercMemory.on_merc_downed({"display_name": "安达利尔"})
	var mm_revived: bool = MercMemory.on_merc_revived(120)
	var mm_rw: bool = MercMemory.on_runeword_formed(ItemGen.base_item("short_sword"), {"id": "test_rw", "rw": {"name": "测试符文"}})
	var mm_eq_it: Dictionary = ItemGen.base_item("short_sword")
	mm_eq_it["rarity"] = "unique"
	var mm_eq: bool = MercMemory.on_player_equipped(mm_eq_it)
	var mm_ms2: Dictionary = Game.character["mercenary"]["memory"]["milestones"]
	var mm_more_ok: bool = mm_ms2.has("quest_q_test") and mm_ms2.has("wp_test_area") and mm_ms2.has("act_2") and mm_ms2.has("town_test_area") and mm_ms2.has("npc_cain") and mm_ms2.has("runeword_test_rw") and mm_ms2.has("first_unique_weapon")
	var mm_ctx2: String = MercMemory.render_context()
	var mm_text_ok: bool = mm_ctx2.contains("我喝下了你背包里的") and mm_ctx2.contains("你被安达利尔打倒了") and mm_ctx2.contains("第一次见到：迪卡·凯恩") and mm_ctx2.contains("我被打倒了") and mm_ctx2.contains("把我复活了")
	var mm2_ok: bool = mm_ms_ok and mm_note_ok and mm_turn_limit and mm_dead and mm_potion and mm_quest and mm_wp and mm_area and mm_npc and mm_downed and mm_revived and mm_rw and mm_eq and mm_more_ok and mm_text_ok
	print("AUTOTEST merc_memory2 milestones=", mm_ms_ok, " note=", mm_note_ok, " tool_limit=", mm_turn_limit, " death=", mm_dead, " potion=", mm_potion, " quest=", mm_quest, " explore=", mm_wp and mm_area and mm_npc, " self=", mm_downed and mm_revived, " gear=", mm_rw and mm_eq, " context=", mm2_ok)
	# aura merc: might raises hero dmg_pct (30 + 8*lvl = 100 at lvl 10)
	var before_em: Dictionary = Game.equip_mods()
	Game.character["mercenary"] = {"type": "desert_might", "name": "测试", "level": 10, "alive": true, "hired": true, "hp": 0.0, "equip": {"helm": null, "armor": null, "weapon": null}}
	world._respawn_mercenary(false)
	var after_em: Dictionary = Game.equip_mods()
	var aura_ok: bool = float(after_em.get("dmg_pct", 0.0)) > float(before_em.get("dmg_pct", 0.0)) and float(after_em.get("dmg_pct", 0.0)) >= 99.0
	var revive_ok: bool = Game.revive_mercenary(0) == false
	Game.character["mercenary"]["alive"] = false
	var revive_cost: int = MercsDB.revive_cost("desert_might", 10)
	var revive_ok2: bool = Game.revive_mercenary(revive_cost) and bool(Game.character["mercenary"]["alive"])
	# level sync
	Game.character["level"] = 12
	Game.character["xp"] = 0
	Game.gain_xp(Game.xp_to_next(12) + 10)
	var sync_ok: bool = int(Game.character["mercenary"]["level"]) == int(Game.character["level"]) and int(Game.character["level"]) == 13
	# other act styles spawn with right flags
	var styles_ok := true
	for t2 in ["rogue_cold", "desert_freeze", "ironwolf_fire", "barbarian"]:
		Game.gold_add(6000)
		var ok2: bool = Game.hire_mercenary(str(t2))
		var a2: Actor = null
		for a in world.actors:
			if a != null and is_instance_valid(a) and a.ally_kind == "merc" and not a.is_dead:
				a2 = a
				break
		var ranged2: bool = str(MercsDB.TYPES[t2].get("style", "")) in ["bow", "caster"]
		if not ok2 or a2 == null or a2.is_ranged != ranged2 or str(a2.get_meta("merc_type", "")) != str(t2):
			styles_ok = false
	# dismiss returns equipment to inventory
	Game.character["inv"].clear()
	var cap_it: Dictionary = ItemGen.base_item("cap")
	Game.add_item(cap_it, "inv")
	var cap_eq: bool = Game.merc_equip("helm", cap_it)
	var dismiss_ok: bool = Game.dismiss_mercenary() and Game.character.get("mercenary") == null and Game.character["inv"].has(cap_it)
	print("AUTOTEST merc aura=", aura_ok, " revive=", revive_ok and revive_ok2, " level_sync=", sync_ok, " styles=", styles_ok, " dismiss=", cap_eq and dismiss_ok)
	# ---------- early game gentleness (act 1 opening)
	Game.new_character("sorceress", "新手测试", false)
	Game.current_slot = 9
	var skill_pt_ok: bool = int(Game.character["skill_points"]) >= 1
	var belt_ok := true
	for bi in 4:
		if not (Game.character["belt"][bi] is Dictionary):
			belt_ok = false
	world.enter_area("blood_moor")
	await _wait_frames(3)
	var early_n := 0
	var early_uniq := 0
	var early_min_d := 999.0
	for ea in world.actors:
		if ea != null and is_instance_valid(ea) and ea.team == 2 and not ea.is_dead:
			early_n += 1
			if ea.unique or ea.boss:
				early_uniq += 1
			early_min_d = minf(early_min_d, world.hero.dist_to(ea.position))
	print("AUTOTEST early game skill_pt=", skill_pt_ok, " belt=", belt_ok, " blood_moor_monsters=", early_n, " uniques=", early_uniq, " min_dist=", snappedf(early_min_d, 0.1))
	# ---------- label reveal (Alt / L toggle) and loot name colours
	var old_always: bool = bool(Game.settings.get("always_labels", false))
	Game.settings["always_labels"] = true
	var loot_it: Dictionary = ItemGen.make_magic("long_sword", 8, e_rng)
	world.spawn_ground_item(loot_it, world.hero.position + Vector3(1.8, 0, 0), false)
	world._update_world_items(0.016)
	var loot_entry: Dictionary = {}
	for wi5 in world.world_items:
		if wi5.get("item") == loot_it:
			loot_entry = wi5
	var loot_vis := false
	if not loot_entry.is_empty() and loot_entry.get("label", null) != null:
		loot_vis = bool(loot_entry["label"].visible)
	Game.settings["always_labels"] = false
	world._update_world_items(0.016)
	var loot_hidden := false
	if not loot_entry.is_empty() and loot_entry.get("label", null) != null:
		loot_hidden = not bool(loot_entry["label"].visible)
	# monster names revealed while the setting (or Alt) is on (move a normal monster next to hero for determinism)
	var witness: Actor = null
	for ea2 in world.actors:
		if ea2 != null and is_instance_valid(ea2) and ea2.team == 2 and not ea2.is_dead and not ea2.unique and not ea2.boss and not ea2.champion:
			witness = ea2
			break
	var witness_pos := Vector3.ZERO
	if witness != null:
		witness_pos = witness.position
		witness.position = world.hero.position + Vector3(3.0, 0, 0.5)
		witness.home = witness.position
	Game.settings["always_labels"] = true
	world._update_bars(0.016)
	var reveal_ok: bool = witness != null and witness.name_label != null and witness.name_label.visible
	Game.settings["always_labels"] = false
	world._update_bars(0.016)
	var hide_ok: bool = witness != null and witness.name_label != null and not witness.name_label.visible
	if witness != null:
		witness.position = witness_pos
		witness.home = witness_pos
	Game.settings["always_labels"] = old_always
	var col_magic: Color = ItemGen.rarity_color(loot_it)
	var col_norm: Color = ItemGen.rarity_color(ItemGen.base_item("short_sword"))
	print("AUTOTEST labels loot_vis=", loot_vis and loot_hidden, " monster_reveal=", reveal_ok and hide_ok, " magic_blue=", col_magic.b > col_magic.r, " normal_white=", col_norm.r > 0.8)
	if not loot_entry.is_empty():
		world.world_items.erase(loot_entry)
		if loot_entry.get("node", null) != null:
			loot_entry["node"].queue_free()
	# ---------- skill panel: tree tabs & necromancer summoning
	Game.new_character("necromancer", "召唤测试", false)
	Game.current_slot = 9
	Game.recalc_stats(true)
	game_ui.open_panel("skill")
	await _wait_frames(2)
	var sp: Control = game_ui.panels.get("skill", null)
	var tab_ok := false
	var raise_learnable := false
	var req_ok := false
	if sp != null:
		sp.call("_on_tab", 1)
		await _wait_frames(1)
		var tab_sid: String = str(sp.get("selected_skill"))
		tab_ok = str(SkillsDB.SKILLS.get(tab_sid, {}).get("tree", "")) == "summoning"
		sp.call("_on_select", "raise_skeleton")
		await _wait_frames(1)
		var lb = sp.get("learn_btn")
		if lb is Button:
			raise_learnable = not (lb as Button).disabled
		sp.call("_on_select", "clay_golem")
		await _wait_frames(1)
		var rq = sp.get("detail_req")
		if rq is Label:
			req_ok = (rq as Label).text.find("骷髅复生") >= 0
	game_ui.close_panel("skill")
	print("AUTOTEST skillpanel necro_tab=", tab_ok, " raise_learnable=", raise_learnable, " req_text=", req_ok)
	# ---------- potions heal the live hero pool (not just the saved character sheet)
	Game.new_character("sorceress", "药水测试", false)
	Game.current_slot = 9
	world.enter_area("rogue_encampment")
	await _wait_frames(2)
	var pmax: float = world.hero.max_hp
	world.hero.hp = pmax * 0.35
	Game.character["life"] = world.hero.hp
	world.hero.mana = world.hero.max_mana * 0.5
	Game.character["mana"] = world.hero.mana
	var potion_item = Game.character["belt"][0]
	var before_hp: float = world.hero.hp
	var pot_ok: bool = (potion_item is Dictionary) and Game.use_potion(potion_item) and world.hero.hp > before_hp + 20.0 and absf(world.hero.hp - float(Game.character["life"])) < 0.5
	var pmana_before: float = world.hero.mana
	var mana_potion: Dictionary = ItemGen.make_consumable("potion_minor_mana", 1)
	Game.character["inv"].append(mana_potion)
	var mana_ok: bool = Game.use_potion(mana_potion) and world.hero.mana > pmana_before + 10.0
	print("AUTOTEST potions heal=", pot_ok, " hp=", snappedf(world.hero.hp, 0.1), "/", snappedf(pmax, 0.1), " mana=", mana_ok)
	# ---------- xp from summon / mercenary kills
	Game.new_character("necromancer", "经验测试", false)
	Game.current_slot = 9
	world.enter_area("blood_moor")
	await _wait_frames(2)
	var skel_buddy: Actor = world._make_ally("skeleton", world.hero.position + Vector3(1.2, 0, 0.4), 1)
	var mob_tile: Vector2i = world._nearest_free_tile(world.world_to_tile(world.hero.position) + Vector2i(2, 1), 4)
	var mob1: Actor = world._spawn_monster("fallen", mob_tile)
	var xp_a: int = int(Game.character["xp"])
	var lvl_a: int = int(Game.character["level"])
	world._kill_actor(mob1, skel_buddy)
	var ally_xp_ok: bool = (int(Game.character["xp"]) > xp_a) or (int(Game.character["level"]) > lvl_a)
	var xp_b: int = int(Game.character["xp"])
	var lvl_b: int = int(Game.character["level"])
	var mob2: Actor = world._spawn_monster("fallen", mob_tile)
	world._kill_actor(mob2, world.hero)
	var hero_xp_ok: bool = (int(Game.character["xp"]) > xp_b) or (int(Game.character["level"]) > lvl_b)
	print("AUTOTEST xp ally_kill=", ally_xp_ok, " hero_kill=", hero_xp_ok, " xp=", int(Game.character["xp"]), " lvl=", int(Game.character["level"]))
	# ---------- charm passive from inventory + amulet equip
	Game.new_character("paladin", "护身符测试", false)
	Game.current_slot = 9
	Game.character["level"] = 10
	Game.recalc_stats(true)
	Game.character["life"] = float(Game.character["derived"]["life"])
	var life0c: int = int(Game.character["derived"]["life"])
	var charm_t: Dictionary = ItemGen.base_item("charm_small")
	charm_t["rarity"] = "magic"
	charm_t["custom_name"] = "生命的小护身符"
	charm_t["mods"] = {"life": 30}
	Game.add_item(charm_t, "inv")
	var charm_life: bool = int(Game.character["derived"]["life"]) == life0c + 30
	var charm_no_equip: bool = not Game.equip_item(charm_t)
	Game.remove_item("inv", charm_t)
	var charm_back: bool = int(Game.character["derived"]["life"]) == life0c
	var amu_t: Dictionary = ItemGen.make_magic("amulet", 4, e_rng)
	Game.add_item(amu_t, "inv")
	var amu_ok: bool = Game.equip_item(amu_t) and str(Game.character["equip"].get("amulet", {}).get("base", "")) == "amulet"
	print("AUTOTEST charm passive_life=", charm_life, " not_equippable=", charm_no_equip, " removed_restores=", charm_back, " amulet_equip=", amu_ok)
	# ---------- bone armor fx + summon timer plumbing
	Game.new_character("necromancer", "骨甲测试", false)
	Game.current_slot = 9
	world.enter_area("rogue_encampment")
	await _wait_frames(2)
	world.hero.buffs["bone_armor"] = {"t": 12.0, "mods": {}, "absorb": 30.0, "absorb_max": 30.0}
	world._update_bone_armor_fx(0.016)
	var fx_on: bool = world._bone_armor_fx != null and is_instance_valid(world._bone_armor_fx) and world._bone_armor_fx.get_parent() == world.hero
	var bones_full := 0
	var bones_third := 0
	if world._bone_armor_fx != null:
		for bn1 in world._bone_armor_fx.get_meta("bones", []):
			if bn1 != null and bn1.visible:
				bones_full += 1
	world.hero.buffs["bone_armor"]["absorb"] = 10.0
	world._update_bone_armor_fx(0.016)
	if world._bone_armor_fx != null:
		for bn2 in world._bone_armor_fx.get_meta("bones", []):
			if bn2 != null and bn2.visible:
				bones_third += 1
	world.hero.buffs["bone_armor"]["absorb"] = 0.0
	world._update_bone_armor_fx(0.016)
	var fx_off: bool = world._bone_armor_fx == null and not world.hero.buffs.has("bone_armor")
	var skel2: Actor = world._make_ally("skeleton", world.hero.position + Vector3(1.0, 0, 0.5), 1)
	skel2.ally_expire = 33.0
	var summon_ok: bool = skel2.ally_kind == "skeleton" and skel2.ally_expire > 30.0
	print("AUTOTEST bone_armor_fx on=", fx_on, " bones_full=", bones_full, " bones_third=", bones_third, " off_at_zero=", fx_off, " summon_timer=", summon_ok)
	# ---------- corpse list must drop freed actors (killing >24 monsters no longer crashes)
	Game.new_character("necromancer", "尸体列表测试", false)
	Game.current_slot = 9
	world.enter_area("blood_moor")
	await _wait_frames(2)
	var corpse_tile: Vector2i = world._nearest_free_tile(world.world_to_tile(world.hero.position) + Vector2i(2, 2), 4)
	var first_corpse: Actor = world._spawn_monster("fallen", corpse_tile)
	if first_corpse != null:
		world._kill_actor(first_corpse, world.hero)
		first_corpse.queue_free()
		await _wait_frames(2)
	for _ci in 27:
		var cmob: Actor = world._spawn_monster("fallen", corpse_tile)
		if cmob != null:
			world._kill_actor(cmob, world.hero)
	var corpses_bad := 0
	for cc2 in world.corpses:
		if cc2 == null or not is_instance_valid(cc2):
			corpses_bad += 1
	print("AUTOTEST corpses list_ok=", corpses_bad == 0, " count=", world.corpses.size(), " bad=", corpses_bad)
	# ---------- inventory footprints + auto-pack when pickup won't fit the layout
	Game.new_character("sorceress", "背包测试", false)
	Game.current_slot = 9
	for _pi2 in 10:
		Game.add_item(ItemGen.make_consumable("potion_minor_heal"), "inv")
	var staff_t2: Dictionary = ItemGen.base_item("long_staff")
	var staff_blocked0: bool = not Game.add_item(staff_t2, "inv")
	var pack_ok: bool = Game.sort_inventory(staff_t2)
	var staff_in_inv: bool = Game.character["inv"].has(staff_t2) and int(staff_t2.get("ix", -1)) >= 0
	var inv_overlap := 0
	var inv_list2: Array = Game.character["inv"]
	for ii in inv_list2.size():
		for jj in range(ii + 1, inv_list2.size()):
			var ia2 = inv_list2[ii]
			var ib2 = inv_list2[jj]
			var sa2: Vector2i = Game._item_size(ia2)
			var sb2: Vector2i = Game._item_size(ib2)
			if Game._rects_overlap(int(ia2.get("ix", -1)), int(ia2.get("iy", -1)), sa2.x, sa2.y, int(ib2.get("ix", -1)), int(ib2.get("iy", -1)), sb2):
				inv_overlap += 1
	game_ui.open_panel("inv")
	await _wait_frames(1)
	var invp: Control = game_ui.panels.get("inv", null)
	var hit_bottom := false
	if invp != null and str(invp.get("mode")) == "inv" and staff_in_inv:
		var staff_rr: Rect2 = invp.call("_inv_rect", staff_t2)
		var test_pos: Vector2 = staff_rr.position + Vector2(5.0, staff_rr.size.y - 5.0)
		var hh2: Dictionary = invp.call("_hit_test", test_pos)
		hit_bottom = hh2.get("item") == staff_t2
	game_ui.close_panel("inv")
	print("AUTOTEST inventory blocked_first=", staff_blocked0, " auto_pack=", pack_ok, " staff_placed=", staff_in_inv, " overlaps=", inv_overlap, " size=", Game._item_size(staff_t2), " hit_bottom_cell=", hit_bottom)
	# ---------- 10x20 capacity + wild pickup survives area transition
	Game.new_character("necromancer", "容量测试", false)
	Game.current_slot = 9
	var fill_n := 0
	for _fi2 in 800:
		if Game.add_item(ItemGen.make_consumable("potion_minor_heal"), "inv"):
			fill_n += 1
		else:
			break
	var over_fail: bool = not Game.add_item(ItemGen.make_consumable("potion_minor_heal"), "inv")
	print("AUTOTEST inventory_big cols=", Game.INV_COLS, " rows=", Game.INV_ROWS, " filled=", fill_n, " overflow_rejected=", over_fail)
	Game.new_character("necromancer", "野外拾取测试", false)
	Game.current_slot = 9
	world.enter_area("blood_moor")
	await _wait_frames(2)
	var staff_pick: Dictionary = ItemGen.base_item("long_staff")
	world.spawn_ground_item(staff_pick, world.hero.position + Vector3(1.2, 0, 0.6), false)
	var wild_picked := false
	for wi2 in world.world_items:
		if wi2.get("item") == staff_pick:
			world._pickup_ground_item(wi2)
			wild_picked = Game.character["inv"].has(staff_pick)
			break
	world.enter_area("rogue_encampment")
	await _wait_frames(2)
	var kept_after_area: bool = Game.character["inv"].has(staff_pick)
	print("AUTOTEST wild_pickup picked=", wild_picked, " kept_after_town=", kept_after_area)
	# ---------- 40x20 stash capacity + sort
	Game.new_character("necromancer", "储物箱测试", false)
	Game.current_slot = 9
	Game.character["stash"] = []
	for si3 in 800:
		var st_it: Dictionary = ItemGen.make_consumable("potion_minor_heal")
		st_it["ix"] = si3 % 40
		st_it["iy"] = int(float(si3) / 40.0)
		Game.character["stash"].append(st_it)
	var stash_full_ok: bool = Game.STASH_COLS == 40 and Game.STASH_ROWS == 20 and Game.character["stash"].size() == 800 and Game.character["stash"][799].get("iy") == 19 and Game.character["stash"][799].get("ix") == 39
	Game.character["stash"].reverse()
	var stash_sorted_ok: bool = Game.sort_stash()
	var stash_cells := {}
	for si4 in Game.character["stash"]:
		stash_cells[int(si4.get("iy", 0)) * 40 + int(si4.get("ix", 0))] = true
	print("AUTOTEST stash_big cols=", Game.STASH_COLS, " rows=", Game.STASH_ROWS, " count=", Game.character["stash"].size(), " fits_800=", stash_full_ok, " sort_ok=", stash_sorted_ok, " unique_cells=", stash_cells.size())
	# ---------- save slot picker + autosave
	Game.delete_slot(8)
	Game.delete_slot(9)
	Game.new_character("amazon", "存档测试", false)
	Game.current_slot = 9
	Game.recalc_stats(true)
	game_ui.open_panel("pause")
	await _wait_frames(2)
	var pause_p: Control = game_ui.panels.get("pause", null)
	var save_ui_ok := false
	var confirm_ok := false
	if pause_p != null:
		pause_p.call("_show_save_page")
		await _wait_frames(1)
		var spv = pause_p.get("save_page")
		var mpv = pause_p.get("main_page")
		save_ui_ok = spv != null and mpv != null and bool(spv.visible) and not bool(mpv.visible)
		pause_p.call("_on_save_slot_pressed", 8)
		save_ui_ok = save_ui_ok and not Game.slot_info(8).is_empty() and Game.current_slot == 8 and str(Game.slot_info(8).get("save_kind", "")) == "manual" and Game.save_time_text(int(Game.slot_info(8).get("saved_at", 0))).length() == 19
		pause_p.call("_on_save_slot_pressed", 9)
		pause_p.call("_on_save_slot_pressed", 8)
		confirm_ok = int(pause_p.get("_confirm_slot")) == 8 and Game.current_slot == 9
		pause_p.call("_on_save_slot_pressed", 8)
		confirm_ok = confirm_ok and Game.current_slot == 8 and int(pause_p.get("_confirm_slot")) == -1
	game_ui.close_panel("pause")
	var auto_ok: bool = _do_autosave("测试", false) and not Game.slot_info(8).is_empty() and int(Game.character.get("stats", {}).get("autosaves", 0)) > 0 and str(Game.slot_info(8).get("save_kind", "")) == "auto"
	Game.delete_slot(8)
	Game.delete_slot(9)
	Game.current_slot = 9
	print("AUTOTEST save_ui picker=", save_ui_ok, " overwrite_confirm=", confirm_ok, " autosave=", auto_ok)
	# ---------- unreachable ground drops get relocated to reachable tiles
	Game.new_character("necromancer", "拾取测试", false)
	Game.current_slot = 9
	world.enter_area("blood_moor")
	await _wait_frames(2)
	var blocked_tile := Vector2i(-1, -1)
	for by in int(world.map.h):
		for bx in int(world.map.w):
			if int(world.map.blocked[by * int(world.map.w) + bx]) == 1:
				blocked_tile = Vector2i(bx, by)
				break
		if blocked_tile.x >= 0:
			break
	var drop_it2: Dictionary = ItemGen.base_item("long_staff")
	world.spawn_ground_item(drop_it2, world.tile_center(blocked_tile.x, blocked_tile.y), false)
	var drop_entry2: Dictionary = {}
	for wi3 in world.world_items:
		if wi3.get("item") == drop_it2:
			drop_entry2 = wi3
			break
	var drop_ok := false
	var relocate_ok := false
	if not drop_entry2.is_empty():
		var dtt: Vector2i = world.world_to_tile(drop_entry2["pos"])
		drop_ok = world._tile_free(dtt.x, dtt.y) and world._tile_reachable(world.hero.position, dtt)
		# force it onto an unreachable blocked tile, then click-relocation helper must bring it back
		var ent: Dictionary = world.world_items[world.world_items.find(drop_entry2)]
		ent["pos"] = world.tile_center(blocked_tile.x, blocked_tile.y)
		if ent.get("node") != null:
			ent["node"].position = ent["pos"]
		world._ensure_entry_reachable(ent)
		var nt2: Vector2i = world.world_to_tile(ent["pos"])
		relocate_ok = world._tile_reachable(world.hero.position, nt2) and world.hero.dist_to(ent["pos"]) < 3.5
		world._pickup_ground_item(ent)
		drop_ok = drop_ok and relocate_ok and Game.character["inv"].has(drop_it2)
	print("AUTOTEST ground_drop reachable=", drop_ok, " relocated=", relocate_ok)
	# ---------- auto gold pickup must not drop neighboring world items
	var gold_it2: Dictionary = {"gold": 5, "uid": -1}
	world.spawn_ground_item(gold_it2, world.hero.position + Vector3(0.2, 0, 0), false)
	var near_it2: Dictionary = ItemGen.base_item("buckler")
	world.spawn_ground_item(near_it2, world.hero.position + Vector3(0.8, 0, 0.3), false)
	var gold_entry2: Dictionary = {}
	var near_entry2: Dictionary = {}
	for wi5 in world.world_items:
		if wi5.get("item") == gold_it2:
			gold_entry2 = wi5
		if wi5.get("item") == near_it2:
			near_entry2 = wi5
	world._update_world_items(0.016)
	var gold_keep_ok: bool = not gold_entry2.is_empty() and not near_entry2.is_empty() and not world.world_items.has(gold_entry2) and world.world_items.has(near_entry2)
	print("AUTOTEST ground_keep gold_picked_and_item_kept=", gold_keep_ok)
	# ---------- openable chests
	var cnode: Node3D = PropFactory.make("chest1", 42)
	cnode.position = world.hero.position + Vector3(3.4, 0, 1.0)
	world.props_root.add_child(cnode)
	var ch_ref: Dictionary = world._register_chest(cnode, cnode.position)
	var obj_hit: Dictionary = world._object_at(cnode.position)
	var chest_detect: bool = str(obj_hit.get("kind", "")) == "chest"
	var drops_before: int = world.world_items.size()
	world._open_chest(ch_ref)
	await _wait_frames(30)
	var chest_opened: bool = bool(ch_ref.get("opened", false))
	var drops_after: int = world.world_items.size()
	var lid_rot: float = 0.0
	var lid_node = ch_ref.get("lid")
	if lid_node != null and is_instance_valid(lid_node):
		lid_rot = float(lid_node.rotation.x)
	var drops_now: int = world.world_items.size()
	world._open_chest(ch_ref)
	var double_open_ok: bool = world.world_items.size() == drops_now
	var chest_rich: bool = (drops_after - drops_before) >= 5
	print("AUTOTEST chest detect=", chest_detect, " opened=", chest_opened, " loot=", drops_after - drops_before, " rich=", chest_rich, " lid_open=", lid_rot < -0.5, " no_double=", double_open_ok)
	# click a chest drop's floating label on screen -> hero walks over and picks it up
	var pick_entry: Dictionary = {}
	for wi4 in world.world_items:
		if str(wi4.get("kind", "")) == "item":
			pick_entry = wi4
			break
	var click_pick := false
	if not pick_entry.is_empty() and world.camera != null:
		world.hero.position = world._find_nearby_free(cnode.position, 1.6)
		world.hero.path.clear()
		await _wait_frames(40)
		var wpos2: Vector3 = pick_entry["pos"] + Vector3(0, 1.1, 0)
		var sp2: Vector2 = world.camera.unproject_position(wpos2)
		world._on_left_click(sp2, false)
		await _wait_frames(160)
		click_pick = not world.world_items.has(pick_entry) and Game.character["inv"].has(pick_entry["item"])
	print("AUTOTEST chest click_pick=", click_pick)
	# ---------- enemy AI fights back against summons/mercenaries
	Game.new_character("necromancer", "召唤仇恨测试", false)
	Game.current_slot = 9
	world.enter_area("blood_moor")
	await _wait_frames(3)
	var test_mob: Actor = null
	var best_hp := -1.0
	for a5 in world.actors:
		if a5 != null and is_instance_valid(a5) and a5.team == 2 and not a5.is_dead and not a5.is_ranged and float(a5.max_hp) > best_hp:
			best_hp = float(a5.max_hp)
			test_mob = a5
	if test_mob == null:
		for a5b in world.actors:
			if a5b != null and is_instance_valid(a5b) and a5b.team == 2 and not a5b.is_dead:
				test_mob = a5b
				break
	var aggro_ok := false
	var fight_ok := false
	if test_mob != null:
		var skel_t: Actor = world._make_ally("skeleton", world._find_nearby_free(test_mob.position, 1.5), 1)
		world.hero.position = world._find_nearby_free(test_mob.position, 2.5)
		world.hero.path.clear()
		for a6 in world.actors:
			if a6 != null and is_instance_valid(a6) and a6.team == 2 and not a6.is_dead:
				a6.aggro_range = 0.0
				a6.state = "idle"
				a6.target = null
				a6.path.clear()
		test_mob.attack_cd = 0.0
		var skel_hp0: float = skel_t.hp
		world._raw_damage(skel_t, test_mob, 1.0, "phys", {"silent": true})
		aggro_ok = test_mob.target == skel_t and test_mob.state == "chase"
		await _wait_frames(80)
		fight_ok = (not is_instance_valid(skel_t)) or skel_t.is_dead or skel_t.hp < skel_hp0
	print("AUTOTEST summon_aggro target=", aggro_ok, " fight=", fight_ok)
	# ---------- mercenary tactical orders (natural-language tools)
	Game.new_character("paladin", "战术测试", false)
	Game.current_slot = 9
	Game.character["unlocks"]["merc"] = true
	Game.character["level"] = 8
	Game.gold_add(5000)
	world.enter_area("blood_moor")
	await _wait_frames(3)
	var tact_ok := false
	var tact_hold_ok := false
	if Game.hire_mercenary("rogue_cold"):
		world._respawn_mercenary(false)
		await _wait_frames(2)
		var tact_merc: Actor = null
		for a7 in world.actors:
			if a7 != null and is_instance_valid(a7) and a7.ally_kind == "merc" and not a7.is_dead:
				tact_merc = a7
				break
		var tact_mob: Actor = null
		for a8 in world.actors:
			if a8 != null and is_instance_valid(a8) and a8.team == 2 and not a8.is_dead:
				tact_mob = a8
				break
		if tact_merc != null and tact_mob != null:
			tact_merc.position = world._find_nearby_free(tact_mob.position, 2.5)
			# "nearest" is relative to every live enemy; the first actor in the
			# list is not necessarily closest after the merc has moved.
			var expected_tact: Actor = null
			var expected_dist := 1e9
			for a9 in world.actors:
				if a9 == null or not is_instance_valid(a9) or a9.is_dead or a9.team != 2 or a9.has_meta("dummy"):
					continue
				if world.hero != null and a9.dist_to(world.hero.position) > 24.0 and a9.dist_to(tact_merc.position) > 24.0:
					continue
				var da9: float = a9.dist_to(tact_merc.position)
				if da9 < expected_dist:
					expected_dist = da9
					expected_tact = a9
			if expected_tact != null:
				tact_mob = expected_tact
			var fres = MercOrders.set_order("focus", "nearest", 12.0)
			var ford: Dictionary = Game.character["mercenary"].get("order", {})
			tact_ok = bool(fres.get("ok", false)) and str(ford.get("mode", "")) == "focus" and int(ford.get("target_id", -1)) == tact_mob.get_instance_id()
			var hres = MercOrders.set_order("hold")
			var hord: Dictionary = Game.character["mercenary"].get("order", {})
			tact_hold_ok = bool(hres.get("ok", false)) and str(hord.get("mode", "")) == "hold" and hord.get("anchor") is Array and (hord["anchor"] as Array).size() == 3
			# full-map clear: merc + summons hunt together, auto-loot, then return to follow
			var cres = MercOrders.set_order("clear")
			var cord: Dictionary = Game.character["mercenary"].get("order", {})
			var mc_order_ok: bool = bool(cres.get("ok", false)) and str(cord.get("mode", "")) == "clear"
			var mc_leader: Actor = AllyAI._clear_leader(world)
			var mc_target: Actor = AllyAI._pick_merc_target(world, tact_merc, world.hero, "clear", Vector3.ZERO, "auto")
			var mc_pick_ok: bool = mc_leader == tact_merc and mc_target != null and mc_target.team == 2 and not mc_target.is_dead
			tact_merc.target = tact_mob
			var mc_skel: Actor = world._make_ally("skeleton", world._find_nearby_free(tact_merc.position, 1.2), 1)
			mc_skel.retarget_t = 0.0
			AllyAI.update(world, mc_skel, 0.016)
			var mc_summon_lead_ok: bool = mc_skel.target == tact_mob
			var mc_loot_item: Dictionary = ItemGen.base_item("cap")
			world.spawn_ground_item(mc_loot_item, tact_merc.position, false)
			var mc_loot_entry = world.world_items.back()
			mc_loot_entry["pos"] = tact_merc.position
			var mc_gold_before: int = int(Game.character["gold"])
			world.spawn_ground_item({"gold": 7, "uid": -1}, tact_merc.position, false)
			var mc_gold_entry = world.world_items.back()
			mc_gold_entry["pos"] = tact_merc.position
			await _wait_frames(2)
			var mc_loot_ok: bool = Game.character["inv"].has(mc_loot_item) and not world.world_items.has(mc_loot_entry) and int(Game.character["gold"]) == mc_gold_before + 7 and not world.world_items.has(mc_gold_entry)
			MercOrders.finish_clear("测试完成")
			var mc_finish_ok: bool = str(Game.character["mercenary"].get("order", {}).get("mode", "")) == "follow"
			print("AUTOTEST merc_clear order=", mc_order_ok, " nearest=", mc_pick_ok, " summon_lead=", mc_summon_lead_ok, " loot=", mc_loot_ok, " finish=", mc_finish_ok)
			# sell-junk: low-value normal/magic equipment only; keep valuables
			Game.character["inv"].erase(mc_loot_item)
			var ms_junk: Dictionary = ItemGen.base_item("cap")
			var ms_magic: Dictionary = ItemGen.base_item("short_sword")
			ms_magic["rarity"] = "magic"
			ms_magic["name"] = "测试魔法短剑"
			ms_magic["sockets"] = 1
			var ms_rare_low: Dictionary = ItemGen.base_item("short_sword")
			ms_rare_low["rarity"] = "rare"
			ms_rare_low["name"] = "便宜稀有短剑"
			var ms_rare_high: Dictionary = ItemGen.base_item("short_sword")
			ms_rare_high["rarity"] = "rare"
			ms_rare_high["name"] = "值钱稀有短剑"
			ms_rare_high["mods"] = {"all_skills": 150}
			var ms_unid: Dictionary = ItemGen.base_item("short_sword")
			ms_unid["rarity"] = "magic"
			ms_unid["name"] = "未鉴定魔法短剑"
			ms_unid["identified"] = false
			var ms_scroll: Dictionary = ItemGen.base_item("scroll_id")
			ms_scroll["qty"] = 2
			var ms_empty_sock: Dictionary = ItemGen.base_item("cap")
			ms_empty_sock["sockets"] = 1
			var ms_socketed: Dictionary = ItemGen.base_item("cap")
			ms_socketed["sockets"] = 1
			ms_socketed["socketed"] = [{"base": "gem_ruby_0"}]
			var ms_eth: Dictionary = ItemGen.base_item("short_bow")
			ms_eth["ethereal"] = true
			var ms_u1: Dictionary = ItemGen.make_unique("hotspur")
			var ms_u2: Dictionary = ms_u1.duplicate(true) if not ms_u1.is_empty() else {}
			if not ms_u2.is_empty():
				ms_u2["uid"] = int(ms_u2.get("uid", 0)) + 100000
			for ms_it in [ms_junk, ms_magic, ms_rare_low, ms_rare_high, ms_unid, ms_scroll, ms_empty_sock, ms_socketed, ms_eth, ms_u1, ms_u2]:
				if not ms_it.is_empty():
					Game.add_item(ms_it, "inv")
			var ms_gold0: int = int(Game.character["gold"])
			var ms_res: Dictionary = MercTrader.sell_junk()
			var ms_sold_gold: int = int(ms_res.get("gold", 0))
			var ms_expected: int = ItemGen.sell_value(ms_junk) + ItemGen.sell_value(ms_magic) + ItemGen.sell_value(ms_rare_low) + ItemGen.sell_value(ms_unid) + ItemGen.sell_value(ms_empty_sock) + ItemGen.sell_value(ms_eth) + (ItemGen.sell_value(ms_u2) if not ms_u2.is_empty() else 0)
			var ms_sell_ok: bool = bool(ms_res.get("ok", false)) and int(ms_res.get("count", -1)) == 7 and int(ms_res.get("identified", -1)) == 1 and ms_sold_gold == ms_expected and not Game.character["inv"].has(ms_junk) and not Game.character["inv"].has(ms_magic) and not Game.character["inv"].has(ms_rare_low) and not Game.character["inv"].has(ms_unid) and not Game.character["inv"].has(ms_empty_sock) and not Game.character["inv"].has(ms_eth) and Game.character["inv"].has(ms_rare_high) and Game.character["inv"].has(ms_socketed) and Game.character["inv"].has(ms_scroll) and int(ms_scroll.get("qty", -1)) == 1 and not ms_u1.is_empty() and (Game.character["inv"].has(ms_u1) != Game.character["inv"].has(ms_u2)) and int(Game.character["gold"]) == ms_gold0 + ms_sold_gold
			print("AUTOTEST merc_sell count=", int(ms_res.get("count", -1)), " gold=", ms_sold_gold, " kept_valuables=", ms_sell_ok)
			MercOrders.set_order("follow")
	print("AUTOTEST merc_orders focus=", tact_ok, " hold=", tact_hold_ok)
	# ---------- combat smoke
	Game.new_character("paladin", "战斗测试", false)
	Game.current_slot = 9
	Game.character["level"] = 4
	Game.character["stat_points"] = 15
	Game.character["skill_points"] = 4
	Game.character["skills"]["sacrifice"] = 1
	Game.character["skills"]["zeal"] = 1
	Game.recalc_stats(true)
	Game.character["life"] = Game.character["derived"]["life"]
	Game.character["mana"] = Game.character["derived"]["mana"]
	world.enter_area("blood_moor")
	await _wait_frames(3)
	world._debug_spawn_mobs_near_hero(3)
	var mobs_n := 0
	for a in world.actors:
		if a != null and is_instance_valid(a) and a.team == 2 and not a.is_dead:
			mobs_n += 1
	print("AUTOTEST combat setup mobs=", mobs_n, " hero_hp=", int(world.hero.hp), " dmg=", Game.character["derived"].get("weapon_dmg", []))
	var xp0: int = int(Game.character["xp"])
	for i in 900:
		await get_tree().process_frame
		if i % 25 == 0:
			var tgt: Actor = null
			var best_d := 1e9
			for a in world.actors:
				if a != null and is_instance_valid(a) and a.team == 2 and not a.is_dead:
					var dd: float = world.hero.dist_to(a.position)
					if dd < best_d:
						best_d = dd
						tgt = a
			if tgt == null:
				break
			world.hero.target = tgt
			tgt.aggro_range = 999.0
			tgt.state = "chase"
			tgt.target = world.hero
			if i == 0 or i % 100 == 0:
				print("AUTOTEST combat tick i=", i, " hero_pos=", world.hero.position, " hero_dead=", world.hero.is_dead, " target=", tgt.display_name, " tdist=", snappedf(world.hero.dist_to(tgt.position), 0.1), " thp=", int(tgt.hp), " hero_hp=", int(world.hero.hp), " path=", world.hero.path.size(), " actcd=", snappedf(world.hero.attack_cd, 0.01))
	print("AUTOTEST combat kills=", int(Game.character["stats"].get("kills", 0)), " xp_gain=", int(Game.character["xp"]) - xp0, " items_on_ground=", world.world_items.size(), " corpses=", world.corpses.size(), " hero_dead=", world.hero.is_dead)
	var picked := 0
	for it in world.world_items.duplicate():
		var before: int = Game.character["inv"].size()
		world._pickup_ground_item(it)
		if Game.character["inv"].size() > before or it.get("kind", "") == "gold":
			picked += 1
	print("AUTOTEST pickup=", picked)
	for _i in 120:
		await get_tree().process_frame
	# ---------- quest smoke
	world.enter_area("den_of_evil")
	await _wait_frames(3)
	if world._quest_state("q1_den") == 0:
		world.start_quest("q1_den")
	for a in world.actors:
		if a != null and is_instance_valid(a) and a.team == 2 and not a.is_dead:
			world._kill_actor(a, world.hero)
	await _wait_frames(4)
	print("AUTOTEST quest q1 state=", world._quest_state("q1_den"), " progress=", Game.character["quests"].get("q1_den", {}).get("progress", -1))
	var sp0: int = int(Game.character["skill_points"])
	var done: bool = world.turn_in_quest("q1_den")
	print("AUTOTEST quest turnin=", done, " state=", world._quest_state("q1_den"), " skill_gain=", int(Game.character["skill_points"]) - sp0)
	# ---------- portal smoke
	world.enter_area("blood_moor")
	await _wait_frames(3)
	world.open_town_portal()
	await _wait_frames(2)
	var portal_exit: Dictionary = {}
	for e in world.exits:
		if e.get("portal", false):
			portal_exit = e
			break
	print("AUTOTEST portal created=", not portal_exit.is_empty())
	if not portal_exit.is_empty():
		world._use_exit(portal_exit)
		await _wait_frames(4)
		print("AUTOTEST portal town=", world.area_id, " in_town=", world.in_town, " exit_count=", world.exits.size())
		var back: Dictionary = {}
		for e in world.exits:
			if e.has("portal_return_pos"):
				back = e
				break
		print("AUTOTEST portal back exists=", not back.is_empty())
		if not back.is_empty():
			world._use_exit(back)
			await _wait_frames(4)
			print("AUTOTEST portal return area=", world.area_id)
	# ---------- every skill smoke test
	var cur_cls := ""
	var skill_count := 0
	var skill_errors := 0
	for sid in SkillsDB.SKILLS.keys():
		var sk: Dictionary = SkillsDB.SKILLS[sid]
		var cls: String = str(sk["cls"])
		if cls != cur_cls:
			cur_cls = cls
			Game.new_character(cls, "技能测试", false)
			Game.current_slot = 9
			Game.character["level"] = 25
			Game.character["stat_points"] = 100
			Game.character["skill_points"] = 200
			for s2 in SkillsDB.SKILLS:
				if SkillsDB.SKILLS[s2]["cls"] == cls:
					Game.character["skills"][s2] = 5
			Game.recalc_stats(true)
			Game.character["life"] = Game.character["derived"]["life"]
			Game.character["mana"] = Game.character["derived"]["mana"]
			world.enter_area("blood_moor")
			await _wait_frames(4)
			world._debug_spawn_mobs_near_hero(4)
			await _wait_frames(2)
		if world.hero == null or not is_instance_valid(world.hero) or world.hero.is_dead:
			world.enter_area("blood_moor")
			await _wait_frames(3)
			world._debug_spawn_mobs_near_hero(4)
			await _wait_frames(2)
		world.hero.mana = world.hero.max_mana
		world.hero.hp = world.hero.max_hp
		Game.character["mana"] = world.hero.max_mana
		Game.character["life"] = world.hero.max_hp
		world.hero.skill_cds.clear()
		if world.hero.active_aura != "":
			world._toggle_aura(world.hero.active_aura)
		var tgt: Actor = null
		for a in world.actors:
			if a != null and is_instance_valid(a) and a.team == 2 and not a.is_dead:
				tgt = a
				break
		if tgt == null:
			world._debug_spawn_mobs_near_hero(3)
			await _wait_frames(2)
			for a in world.actors:
				if a != null and is_instance_valid(a) and a.team == 2 and not a.is_dead:
					tgt = a
					break
		if tgt == null:
			print("AUTOTEST skill ", sid, " no target")
			continue
		tgt.state = "idle"
		tgt.aggro_range = 0.0
		tgt.position = world._find_nearby_free(world.hero.position + Vector3(1.5, 0, 1.0), 1.6)
		var atp: Vector3 = tgt.position
		var typ: String = str(sk["type"])
		var ok: bool = world.cast_hero_skill(sid, atp, tgt if typ in ["melee", "beam", "charge"] else null)
		await _wait_frames(14)
		if typ == "aura":
			world.cast_hero_skill(sid, world.hero.position, null)
			await _wait_frames(3)
			world.cast_hero_skill(sid, world.hero.position, null)
		elif ok:
			await _wait_frames(6)
			world.hero.skill_cds.clear()
			if is_instance_valid(tgt) and not tgt.is_dead:
				world.cast_hero_skill(sid, tgt.position, tgt if typ in ["melee", "beam", "charge"] else null)
		await _wait_frames(5)
		skill_count += 1
		if world.hero == null:
			skill_errors += 1
		# keep area clean
		if skill_count % 12 == 0:
			await _wait_frames(5)
	print("AUTOTEST skills tested=", skill_count, " errors=", skill_errors)
	Game.save_game(9)
	print("AUTOTEST save exists=", not Game.slot_info(9).is_empty())
	# ---------- title -> new game -> return to title -> continue flow
	title_ui.visible = true
	start_new_game("amazon", "流程测试", false)
	await _wait_frames(6)
	print("AUTOTEST flow newgame world=", world != null and world.hero != null, " ui=", game_ui != null, " area=", world.area_id if world != null else "?")
	return_to_title()
	await _wait_frames(4)
	print("AUTOTEST flow backtitle title_visible=", title_ui != null and title_ui.visible, " world_null=", world == null)
	continue_game(0)
	await _wait_frames(6)
	print("AUTOTEST flow continue world=", world != null and world.hero != null, " slot=", Game.current_slot, " area=", world.area_id if world != null else "?")
	print("AUTOTEST DONE")
	get_tree().quit()
