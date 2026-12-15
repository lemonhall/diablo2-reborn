class_name GameHUD
extends Control
## In-game HUD: orbs, belt, skill bar, exp bar, messages, banner, boss bar, automap.

var world: World3DGame = null
var ui = null
var messages: Array = []
var banner_title := ""
var banner_sub := ""
var banner_t := 0.0
var automap := false
var levelup_t := 0.0
var levelup_text := ""
var target_bar_t := 0.0
var tex_red: Texture2D
var tex_blue: Texture2D
var tex_empty: Texture2D
var tex_glass: Texture2D
var tex_ring: Texture2D
var f_small: Font
var f_mid: Font
var f_big: Font
var f_serif: Font
var f_serif_big: Font
var f_num: Font
var f_num_big: Font
var belt_btns: Array = []
var belt_labels: Array = []
var menu_btns: Array = []
var buff_tooltip_layer: Control = null
var _hover_buff := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_red = Assets.tex("orb_red.png")
	tex_blue = Assets.tex("orb_blue.png")
	tex_empty = Assets.tex("orb_empty.png")
	tex_glass = Assets.tex("orb_glass.png")
	tex_ring = Assets.tex("orb_ring.png")
	f_small = UITheme.font(15, "ui")
	f_mid = UITheme.font(19, "ui")
	f_big = UITheme.font(24, "ui_bold")
	f_serif = UITheme.font(34, "serif")
	f_serif_big = UITheme.font(48, "serif_bold")
	f_num = UITheme.font(22, "ui_bold")
	f_num_big = UITheme.font(34, "ui_bold")
	_build_buttons()
	resized.connect(_layout)
	call_deferred("_layout")


func _build_buttons() -> void:
	for i in 4:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("hover", StyleBoxFlat.new())
		b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		(b.get_theme_stylebox("hover") as StyleBoxFlat).bg_color = Color(1, 1, 1, 0.12)
		b.add_theme_constant_override("icon_max_width", 46)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.tooltip_text = "药水 %d" % (i + 1)
		b.pressed.connect(_on_belt.bind(i))
		add_child(b)
		belt_btns.append(b)
		var q := Label.new()
		q.add_theme_font_override("font", UITheme.font(15, "ui_bold"))
		q.add_theme_font_size_override("font_size", 15)
		q.add_theme_color_override("font_color", Color(1, 1, 1))
		q.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		q.add_theme_constant_override("outline_size", 4)
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		q.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		b.add_child(q)
		belt_labels.append(q)
	var defs := [["inv", "背包 I"], ["char", "属性 C"], ["skill", "技能 T"], ["quest", "任务 J"], ["map", "地图 Tab"]]
	for d in defs:
		var b2 := UITheme.small_button(str(d[1]), 14, 68, 26)
		b2.focus_mode = Control.FOCUS_NONE
		b2.pressed.connect(_on_menu.bind(str(d[0])))
		add_child(b2)
		menu_btns.append(b2)


func _layout() -> void:
	var w := size.x
	var h := size.y
	for i in 4:
		if i < belt_btns.size():
			belt_btns[i].position = Vector2(w * 0.5 - 116 + i * 58, h - 140)
			belt_btns[i].size = Vector2(54, 54)
			belt_labels[i].size = Vector2(50, 22)
			belt_labels[i].position = Vector2(2, 30)
	for i in menu_btns.size():
		menu_btns[i].position = Vector2(w * 0.5 - 178 + i * 72, h - 172)
		menu_btns[i].size = Vector2(68, 26)


func _on_belt(i: int) -> void:
	if ui:
		ui.use_belt(i)


func _on_menu(id: String) -> void:
	if ui:
		if id == "map":
			automap = not automap
		else:
			ui.toggle_panel(id)


func set_world(w: World3DGame) -> void:
	world = w


func add_message(text: String, color: Color = Color(0.92, 0.88, 0.78)) -> void:
	if text.strip_edges() == "":
		return
	messages.append({"text": text, "t": 6.5, "color": color})
	if messages.size() > 7:
		messages.pop_front()


func show_banner(title: String, sub: String) -> void:
	banner_title = title
	banner_sub = sub
	banner_t = 4.2


func show_levelup(text: String) -> void:
	levelup_text = text
	levelup_t = 3.0


func _process(delta: float) -> void:
	if world == null:
		return
	if world.hero == null:
		return
	for m in messages:
		m["t"] = float(m["t"]) - delta
	while not messages.is_empty() and float(messages[0]["t"]) <= 0.0:
		messages.pop_front()
	if banner_t > 0.0:
		banner_t -= delta
	if levelup_t > 0.0:
		levelup_t -= delta
	if target_bar_t > 0.0:
		target_bar_t -= delta
	# belt buttons
	for i in 4:
		var it = Game.character["belt"][i]
		var b: Button = belt_btns[i]
		if it is Dictionary:
			b.icon = Assets.icon(ItemGen.icon_name(it))
			var qty: int = int(it.get("qty", 1))
			belt_labels[i].text = str(qty) if qty > 1 else ""
			b.tooltip_text = ItemGen.display_name(it)
			b.visible = true
		else:
			b.icon = null
			belt_labels[i].text = ""
			b.tooltip_text = "药水 %d（空）" % (i + 1)
	queue_redraw()


func _draw() -> void:
	if world == null or world.hero == null:
		return
	var w := size.x
	var h := size.y
	var hero: Actor = world.hero
	var d: Dictionary = Game.character.get("derived", {})
	var life_frac: float = clampf(hero.hp / maxf(1.0, hero.max_hp), 0.0, 1.0)
	var mana_frac: float = clampf(hero.mana / maxf(1.0, hero.max_mana), 0.0, 1.0)
	# ================= bottom panel backing =================
	var bar_rect := Rect2(w * 0.5 - 246, h - 186, 492, 180)
	draw_rect(bar_rect, Color(0, 0, 0, 0.22))
	# ================= orbs =================
	_draw_orb(w * 0.0 + 110.0, h - 100.0, 178.0, tex_red, life_frac, "%d / %d" % [int(ceil(hero.hp)), int(hero.max_hp)], Color(1.0, 0.52, 0.45))
	_draw_orb(w - 110.0, h - 100.0, 178.0, tex_blue, mana_frac, "%d / %d" % [int(floor(hero.mana)), int(hero.max_mana)], Color(0.62, 0.78, 1.0))
	# ================= belt frame =================
	for i in 4:
		var r := Rect2(w * 0.5 - 120 + i * 58, h - 144, 62, 62)
		draw_texture_rect(Assets.tex("ui_slot.png"), r, false)
		draw_string(f_small, Vector2(r.position.x + 5, r.position.y + 17), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.95, 0.9, 0.75))
	# ================= skill slots =================
	var sx := w * 0.5 - 204
	var sy := h - 80
	var lmb: String = str(Game.character["binds"].get("left", "attack"))
	var rmb: String = str(Game.character["binds"].get("right", "attack"))
	var slots := [["LMB", lmb, 78.0], ["Q", str(Game.character["binds"].get("q", "")), 62.0], ["W", str(Game.character["binds"].get("w", "")), 62.0], ["E", str(Game.character["binds"].get("e", "")), 62.0], ["R", str(Game.character["binds"].get("r", "")), 62.0], ["RMB", rmb, 78.0]]
	var cx := sx
	for s in slots:
		var size_s: float = float(s[2])
		var r2 := Rect2(cx, sy + (78.0 - size_s), size_s, size_s)
		draw_texture_rect(Assets.tex("ui_slot.png"), r2.grow(3), false)
		var sid: String = str(s[1])
		if sid != "" and sid != "attack":
			var at: AtlasTexture = Assets.icon("skill_" + sid)
			draw_texture_rect(at, r2.grow(-5), false)
			var cd: float = float(hero.skill_cds.get(sid, 0.0))
			if cd > 0.0:
				draw_rect(r2.grow(-5), Color(0, 0, 0, 0.62))
				draw_string(f_big, r2.position + Vector2(size_s * 0.5 - 12, size_s * 0.62), str(cd), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1))
			if Game.skill_level(sid) <= 0:
				draw_rect(r2.grow(-5), Color(0.2, 0.05, 0.05, 0.45))
		elif sid == "attack" or s[0] in ["LMB", "RMB"]:
			var wpn_icon := _weapon_icon()
			if wpn_icon != "":
				draw_texture_rect(Assets.icon(wpn_icon), r2.grow(-5), false)
		draw_string(f_small, Vector2(r2.position.x + 4, r2.position.y - 4), str(s[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.95, 0.88, 0.68))
		cx += size_s + 8.0
	# ================= exp bar =================
	var xp_bar := Rect2(0, h - 10, w, 10)
	draw_rect(xp_bar, Color(0.015, 0.015, 0.02, 0.86))
	var lvl: int = int(Game.character["level"])
	var nxt: int = maxi(1, Game.xp_to_next(lvl))
	var xf: float = clampf(float(Game.character["xp"]) / float(nxt), 0.0, 1.0)
	draw_rect(Rect2(0, h - 9, w * xf, 8), Color(0.78, 0.62, 0.28, 0.95))
	draw_rect(Rect2(0, h - 9, w * xf, 3), Color(1.0, 0.88, 0.55, 0.65))
	draw_string(f_small, Vector2(16, h - 15), "等级 %d  ·  经验 %d / %d  ·  金币 %d" % [lvl, int(Game.character["xp"]), nxt, int(Game.character["gold"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.9, 0.85, 0.72))
	# ================= messages =================
	var my := h - 196.0
	for i in range(messages.size() - 1, -1, -1):
		var m: Dictionary = messages[i]
		var a: float = clampf(float(m["t"]) / 1.2, 0.0, 1.0)
		var col: Color = m.get("color", Color(0.92, 0.88, 0.78))
		col.a = a
		var tw: float = f_mid.get_string_size(str(m["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		draw_string_outline(f_mid, Vector2(w * 0.5 - tw * 0.5, my), str(m["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 5, Color(0, 0, 0, a * 0.75))
		draw_string(f_mid, Vector2(w * 0.5 - tw * 0.5, my), str(m["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, col)
		my -= 26.0
	# ================= area banner =================
	if banner_t > 0.0 and banner_title != "":
		var a2: float = clampf(banner_t / 0.8, 0.0, 1.0) * clampf((4.2 - banner_t) / 0.5, 0.0, 1.0)
		var tw2: float = f_serif_big.get_string_size(banner_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
		var by := 86.0
		draw_string_outline(f_serif_big, Vector2(w * 0.5 - tw2 * 0.5, by), banner_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, 10, Color(0, 0, 0, a2 * 0.8))
		draw_string(f_serif_big, Vector2(w * 0.5 - tw2 * 0.5, by), banner_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color(0.93, 0.82, 0.55, a2))
		if banner_sub != "":
			var tw3: float = f_mid.get_string_size(banner_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			draw_string_outline(f_mid, Vector2(w * 0.5 - tw3 * 0.5, by + 30), banner_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Color(0, 0, 0, a2 * 0.8))
			draw_string(f_mid, Vector2(w * 0.5 - tw3 * 0.5, by + 30), banner_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.75, 0.72, 0.66, a2))
	# ================= boss / target bar =================
	var boss: Actor = world.boss_ref
	if boss != null and is_instance_valid(boss) and not boss.is_dead and (hero.dist_to(boss.position) < 18.0 or boss.hp < boss.max_hp):
		var bw := 520.0
		var bx := w * 0.5 - bw * 0.5
		var by2 := 126.0
		var nm: String = boss.display_name
		if boss.unique_title != "" and boss.boss:
			nm = boss.unique_title + " · " + nm
		var tw4: float = f_big.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string_outline(f_big, Vector2(w * 0.5 - tw4 * 0.5, by2 - 6), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 6, Color(0, 0, 0, 0.85))
		draw_string(f_big, Vector2(w * 0.5 - tw4 * 0.5, by2 - 6), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.78, 0.36))
		draw_rect(Rect2(bx - 3, by2, bw + 6, 22), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(bx, by2 + 3, bw, 16), Color(0.12, 0.02, 0.02, 0.95))
		var bf: float = clampf(boss.hp / maxf(1.0, boss.max_hp), 0.0, 1.0)
		draw_rect(Rect2(bx, by2 + 3, bw * bf, 16), Color(0.82, 0.16, 0.1, 0.97))
		draw_rect(Rect2(bx, by2 + 3, bw * bf, 4), Color(1.0, 0.5, 0.35, 0.6))
	# ================= buffs =================
	var bx2 := 18.0
	var by3 := 18.0
	var buffs: Array = []
	if hero.active_aura != "":
		buffs.append({"id": hero.active_aura, "t": -1.0})
	for k in hero.buffs.keys():
		buffs.append({"id": str(k), "t": float(hero.buffs[k].get("t", 0.0)), "disp": str(hero.buffs[k].get("disp", k))})
	for bf2 in buffs:
		var sid2 := str(bf2["id"])
		if SkillsDB.SKILLS.has(sid2):
			draw_rect(Rect2(bx2 - 2, by3 - 2, 52, 52), Color(0, 0, 0, 0.72))
			draw_texture_rect(Assets.icon("skill_" + sid2), Rect2(bx2 + 3, by3 + 3, 42, 42), false)
			if float(bf2["t"]) >= 0.0 and sid2 != "bone_armor":
				var sec: int = int(ceil(float(bf2["t"])))
				draw_string(f_small, Vector2(bx2 + 4, by3 + 66), "%ds" % sec, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.9, 0.88, 0.8))
			bx2 += 58.0
	# summoned allies: icon + count + remaining seconds (top-left, after buffs)
	var summon_icon := {"skeleton": "raise_skeleton", "golem": "clay_golem", "revive": "revive", "valkyrie": "valkyrie"}
	var summon_counts := {}
	var summon_times := {}
	if world != null:
		for sa in world.actors:
			if sa == null or not is_instance_valid(sa) or sa.team != 1 or sa.is_dead:
				continue
			var ak: String = str(sa.ally_kind)
			if not summon_icon.has(ak):
				continue
			summon_counts[ak] = int(summon_counts.get(ak, 0)) + 1
			summon_times[ak] = maxf(float(summon_times.get(ak, 0.0)), float(sa.ally_expire))
	for ak2 in ["skeleton", "golem", "revive", "valkyrie"]:
		if not summon_counts.has(ak2):
			continue
		var skicon: String = str(summon_icon[ak2])
		if not SkillsDB.SKILLS.has(skicon):
			continue
		draw_rect(Rect2(bx2 - 2, by3 - 2, 52, 52), Color(0.05, 0.06, 0.1, 0.72))
		draw_rect(Rect2(bx2 - 2, by3 - 2, 52, 52), Color(0.55, 0.7, 0.95, 0.5), false, 1.5)
		draw_texture_rect(Assets.icon("skill_" + skicon), Rect2(bx2 + 3, by3 + 3, 42, 42), false)
		var cnt: int = int(summon_counts[ak2])
		var exp_t: float = float(summon_times.get(ak2, 0.0))
		var stxt: String = "×%d" % cnt
		if exp_t > 0.0:
			stxt = "%ds ×%d" % [int(ceil(exp_t)), cnt]
		draw_string(f_small, Vector2(bx2 + 2, by3 + 68), stxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.75, 0.86, 1.0))
		bx2 += 58.0
	# mercenary hp
	if world.hero != null:
		for a in world.actors:
			if a != null and is_instance_valid(a) and a.team == 1 and a.ally_kind == "merc" and not a.is_dead:
				draw_string(f_small, Vector2(18, by3 + 96), "%s  %d/%d" % [a.display_name, int(a.hp), int(a.max_hp)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.7, 0.82, 1.0))
				draw_rect(Rect2(18, by3 + 101, 170, 7), Color(0, 0, 0, 0.7))
				draw_rect(Rect2(18, by3 + 101, 170 * clampf(a.hp / maxf(1.0, a.max_hp), 0.0, 1.0), 7), Color(0.25, 0.55, 0.95))
				break
	# ================= level up =================
	if levelup_t > 0.0:
		var la: float = clampf(levelup_t / 0.6, 0.0, 1.0)
		var ltw: float = f_serif_big.get_string_size(levelup_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
		draw_string_outline(f_serif_big, Vector2(w * 0.5 - ltw * 0.5, h * 0.36), levelup_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, 10, Color(0, 0, 0, la * 0.8))
		draw_string(f_serif_big, Vector2(w * 0.5 - ltw * 0.5, h * 0.36), levelup_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(1.0, 0.85, 0.35, la))
	# ================= automap =================
	if automap:
		_draw_automap(w, h)


func _weapon_icon() -> String:
	var wp = Game.character["equip"].get("weapon")
	if wp is Dictionary:
		return ItemGen.icon_name(wp)
	return ""


func _draw_orb(cx: float, cy: float, sz: float, fill_tex: Texture2D, frac: float, text: String, text_col: Color) -> void:
	var rect := Rect2(cx - sz * 0.5, cy - sz * 0.5, sz, sz)
	draw_texture_rect(tex_empty, rect, false)
	if fill_tex != null and frac > 0.005:
		var th := float(fill_tex.get_height())
		var thw := float(fill_tex.get_width())
		var fh: float = th * clampf(frac, 0.0, 1.0)
		var src := Rect2(0, th - fh, thw, fh)
		var dst := Rect2(rect.position.x, rect.position.y + (th - fh) / th * sz, sz, fh / th * sz)
		draw_texture_rect_region(fill_tex, dst, src)
	draw_texture_rect(tex_glass, rect, false)
	draw_texture_rect(tex_ring, rect.grow(sz * 0.055), false)
	var f: Font = f_num_big if sz > 150 else f_num
	var fs: int = 34 if sz > 150 else 24
	var tw: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string_outline(f, Vector2(cx - tw * 0.5, cy + 12), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.9))
	draw_string(f, Vector2(cx - tw * 0.5, cy + 12), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, text_col)


func _draw_automap(w: float, h: float) -> void:
	var map: Dictionary = world.map
	if map.is_empty():
		return
	var mw: int = map.w
	var mh: int = map.h
	var avail_w := w * 0.6
	var avail_h := h * 0.68
	var cs: float = minf(avail_w / float(mw), avail_h / float(mh))
	var ox: float = (w - mw * cs) * 0.5
	var oy: float = (h - mh * cs) * 0.5 + 10.0
	draw_rect(Rect2(ox - 14, oy - 14, mw * cs + 28, mh * cs + 28), Color(0.02, 0.02, 0.03, 0.82))
	draw_rect(Rect2(ox - 14, oy - 14, mw * cs + 28, mh * cs + 28), Color(0.55, 0.46, 0.3, 0.6), false, 2.0)
	var base_col := Color(0.16, 0.2, 0.16, 0.85)
	var path_col := Color(0.4, 0.34, 0.24, 0.9)
	var wall_col := Color(0.03, 0.03, 0.035, 0.95)
	var water_col := Color(0.1, 0.25, 0.42, 0.9)
	for ty in mh:
		for tx in mw:
			var i: int = ty * mw + tx
			var c: Color = base_col
			if map.blocked[i] == 1:
				c = wall_col
			elif map.water[i] == 1:
				c = water_col
			elif map.path[i] == 1:
				c = path_col
			draw_rect(Rect2(ox + tx * cs, oy + ty * cs, cs + 0.6, cs + 0.6), c)
	# exits & waypoint & stash
	for e in world.exits:
		var et = world.world_to_tile(e["pos"])
		var ec: Color = Color(1.0, 0.82, 0.35) if not bool(e.get("portal", false)) else Color(0.45, 0.65, 1.0)
		draw_circle(Vector2(ox + (et.x + 0.5) * cs, oy + (et.y + 0.5) * cs), maxf(3.5, cs * 0.55), ec)
		var esz: Vector2 = f_small.get_string_size(str(e["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		draw_string_outline(f_small, Vector2(ox + (et.x + 0.5) * cs - esz.x * 0.5, oy + (et.y + 0.5) * cs - 8), str(e["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.85))
		draw_string(f_small, Vector2(ox + (et.x + 0.5) * cs - esz.x * 0.5, oy + (et.y + 0.5) * cs - 8), str(e["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ec)
	if not world.waypoint_obj.is_empty():
		var wt = world.world_to_tile(world.waypoint_obj["pos"])
		draw_circle(Vector2(ox + (wt.x + 0.5) * cs, oy + (wt.y + 0.5) * cs), maxf(4.5, cs * 0.7), Color(0.4, 0.7, 1.0))
	if not world.stash_obj.is_empty():
		var st = world.world_to_tile(world.stash_obj["pos"])
		draw_circle(Vector2(ox + (st.x + 0.5) * cs, oy + (st.y + 0.5) * cs), maxf(3.5, cs * 0.55), Color(0.85, 0.7, 0.35))
	for a in world.actors:
		if a == null or not is_instance_valid(a) or a.is_dead:
			continue
		var t = world.world_to_tile(a.position)
		var p := Vector2(ox + (t.x + 0.5) * cs, oy + (t.y + 0.5) * cs)
		var col := Color(0.9, 0.2, 0.15)
		var rad: float = maxf(2.6, cs * 0.35)
		if a.team == 3:
			col = Color(0.35, 0.85, 0.45); rad = maxf(3.0, cs * 0.45)
		elif a.team == 1:
			col = Color(0.3, 0.55, 1.0)
		elif a.unique or a.boss:
			col = Color(1.0, 0.75, 0.25); rad = maxf(4.2, cs * 0.6)
		draw_circle(p, rad, col)
		if a.team == 3:
			var nsz: Vector2 = f_small.get_string_size(a.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			draw_string_outline(f_small, Vector2(p.x - nsz.x * 0.5, p.y - 7), a.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.8))
			draw_string(f_small, Vector2(p.x - nsz.x * 0.5, p.y - 7), a.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.6, 0.95, 0.65))
	for it in world.world_items:
		var itt = world.world_to_tile(it["pos"])
		var p2 := Vector2(ox + (itt.x + 0.5) * cs, oy + (itt.y + 0.5) * cs)
		var icol := Color(0.95, 0.8, 0.35) if it["kind"] == "gold" else Color(0.85, 0.55, 0.95)
		draw_circle(p2, maxf(2.0, cs * 0.25), icol)
	var ht = world.world_to_tile(world.hero.position)
	draw_circle(Vector2(ox + (ht.x + 0.5) * cs, oy + (ht.y + 0.5) * cs), maxf(4.0, cs * 0.6), Color(1, 1, 1))
	draw_circle(Vector2(ox + (ht.x + 0.5) * cs, oy + (ht.y + 0.5) * cs), maxf(2.0, cs * 0.3), Color(0.3, 1.0, 0.4))
	var title := "区域地图 — " + str(world.area.get("name", ""))
	var tw: float = f_big.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_string(f_big, Vector2(w * 0.5 - tw * 0.5, oy - 24), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.93, 0.82, 0.55))
