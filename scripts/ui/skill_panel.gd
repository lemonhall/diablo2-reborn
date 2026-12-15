extends Control
## Skill tree panel: learn skills and bind them to mouse / QWER.

const BIND_KEYS := ["left", "right", "q", "w", "e", "r"]
const BIND_LABELS := {"left": "左键", "right": "右键", "q": "Q", "w": "W", "e": "E", "r": "R"}

var ui = null
var world = null
var trees: Array = []
var tree_idx := 0
var selected_skill := ""
var tabs: Array = []
var tab_row: HBoxContainer
var _cls := ""
var grid: GridContainer
var detail_icon: TextureRect
var detail_name: Label
var detail_rank: Label
var detail_req: Label
var detail_desc: RichTextLabel
var detail_type: Label
var learn_btn: Button
var bind_btns: Dictionary = {}
var bind_current: Dictionary = {}
var hint_label: Label
var points_label: Label
var _grid_sig := ""
var _desc_tip_layer: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UICommon.dim_background())
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UITheme.panel_box())
	cc.add_child(pc)
	var inner := PanelContainer.new()
	inner.add_theme_stylebox_override("panel", UITheme.dark_box())
	pc.add_child(inner)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(1080, 0)
	vb.add_theme_constant_override("separation", 8)
	inner.add_child(vb)
	# top row
	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(UICommon.heading("技能"))
	points_label = UITheme.label("", 19, UITheme.YELLOW)
	points_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(points_label)
	var close := UITheme.small_button("关闭 (Esc)", 15, 100, 30)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): ui.close_panel("skill"))
	top.add_child(close)
	# tabs row
	tab_row = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	vb.add_child(tab_row)
	_cls = str(Game.character.get("cls", ""))
	trees = ClassesDB.CLASSES[_cls]["trees"]
	_rebuild_tabs()
	# body
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	vb.add_child(body)
	# left: grid
	var left := PanelContainer.new()
	left.add_theme_stylebox_override("panel", UITheme.dark_box())
	left.custom_minimum_size = Vector2(520, 430)
	body.add_child(left)
	var lmargin := MarginContainer.new()
	lmargin.add_theme_constant_override("margin_left", 14)
	lmargin.add_theme_constant_override("margin_right", 14)
	lmargin.add_theme_constant_override("margin_top", 14)
	lmargin.add_theme_constant_override("margin_bottom", 14)
	left.add_child(lmargin)
	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 12)
	lmargin.add_child(grid)
	# right: detail
	var right := PanelContainer.new()
	right.add_theme_stylebox_override("panel", UITheme.dark_box())
	right.custom_minimum_size = Vector2(500, 430)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var rmargin := MarginContainer.new()
	rmargin.add_theme_constant_override("margin_left", 16)
	rmargin.add_theme_constant_override("margin_right", 16)
	rmargin.add_theme_constant_override("margin_top", 14)
	rmargin.add_theme_constant_override("margin_bottom", 14)
	right.add_child(rmargin)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 8)
	rmargin.add_child(rvb)
	var dhead := HBoxContainer.new()
	dhead.add_theme_constant_override("separation", 14)
	rvb.add_child(dhead)
	var iframe := PanelContainer.new()
	iframe.add_theme_stylebox_override("panel", UITheme.slot_box())
	dhead.add_child(iframe)
	detail_icon = TextureRect.new()
	detail_icon.custom_minimum_size = Vector2(96, 96)
	detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	iframe.add_child(detail_icon)
	var dnames := VBoxContainer.new()
	dnames.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dhead.add_child(dnames)
	detail_name = UITheme.label("", 26, UITheme.GOLD_HI, "serif_bold")
	dnames.add_child(detail_name)
	detail_rank = UITheme.label("", 18, UITheme.BONE)
	dnames.add_child(detail_rank)
	detail_req = UITheme.label("", 15, UITheme.DIM)
	detail_req.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dnames.add_child(detail_req)
	detail_desc = RichTextLabel.new()
	detail_desc.bbcode_enabled = true
	detail_desc.fit_content = true
	detail_desc.scroll_active = false
	detail_desc.custom_minimum_size = Vector2(440, 130)
	detail_desc.add_theme_font_override("normal_font", UITheme.font(18, "ui"))
	detail_desc.add_theme_font_size_override("normal_font_size", 18)
	detail_desc.add_theme_color_override("default_color", UITheme.BONE)
	rvb.add_child(detail_desc)
	detail_type = UITheme.label("", 15, UITheme.BLUE)
	rvb.add_child(detail_type)
	learn_btn = UITheme.button("学习 (+1)", 20, 200, 44)
	learn_btn.focus_mode = Control.FOCUS_NONE
	learn_btn.pressed.connect(_on_learn)
	rvb.add_child(learn_btn)
	rvb.add_child(UITheme.label("绑定到：", 17, UITheme.GOLD))
	var bind_row := HBoxContainer.new()
	bind_row.add_theme_constant_override("separation", 6)
	rvb.add_child(bind_row)
	for k in BIND_KEYS:
		var bb := UITheme.small_button(str(BIND_LABELS[k]), 16, 62, 34)
		bb.focus_mode = Control.FOCUS_NONE
		bb.pressed.connect(_on_bind.bind(k))
		bind_row.add_child(bb)
		bind_btns[k] = bb
	var atk_row := HBoxContainer.new()
	atk_row.add_theme_constant_override("separation", 6)
	rvb.add_child(atk_row)
	var bl := UITheme.small_button("左键 = 普通攻击", 15, 150, 30)
	bl.focus_mode = Control.FOCUS_NONE
	bl.pressed.connect(_on_bind_attack.bind("left"))
	atk_row.add_child(bl)
	var br := UITheme.small_button("右键 = 普通攻击", 15, 150, 30)
	br.focus_mode = Control.FOCUS_NONE
	br.pressed.connect(_on_bind_attack.bind("right"))
	atk_row.add_child(br)
	var cur_row := GridContainer.new()
	cur_row.columns = 3
	cur_row.add_theme_constant_override("h_separation", 14)
	cur_row.add_theme_constant_override("v_separation", 2)
	rvb.add_child(cur_row)
	for k in BIND_KEYS:
		var l := UITheme.label("", 15, UITheme.DIM)
		cur_row.add_child(l)
		bind_current[k] = l
	hint_label = UITheme.label("点击左侧技能查看 · 学习消耗技能点 · 每个技能最高 20 级", 15, UITheme.DIM)
	rvb.add_child(hint_label)


func _rebuild_tabs() -> void:
	for ch in tab_row.get_children():
		ch.queue_free()
	tabs.clear()
	for ti in trees.size():
		var b := UITheme.small_button(str(trees[ti]["name"]), 17, 190, 36)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_tab.bind(ti))
		tab_row.add_child(b)
		tabs.append(b)


func _on_tab(ti: int) -> void:
	tree_idx = ti
	selected_skill = str(trees[ti]["skills"][0])
	_grid_sig = ""
	refresh()
	Audio.sfx("ui_click", 0.05, -8.0)


func _on_select(sid: String) -> void:
	selected_skill = sid
	refresh()


func _on_learn() -> void:
	if selected_skill == "":
		return
	var err := Game.can_learn_skill(selected_skill)
	if err != "":
		ui.hud.add_message(err)
		Audio.sfx("ui_deny", 0.05, -8.0)
		return
	if Game.learn_skill(selected_skill):
		Audio.sfx("level_up", 0.05, -8.0)
		ui.hud.add_message("学会了 %s（%d 级）" % [str(SkillsDB.SKILLS[selected_skill]["name"]), Game.skill_level(selected_skill)])
		Game.recalc_stats()
		Game.save_game(Game.current_slot)
		refresh()


func _on_bind(k: String) -> void:
	if selected_skill == "":
		return
	if Game.skill_level(selected_skill) <= 0:
		ui.hud.add_message("尚未学会该技能")
		return
	Game.character["binds"][k] = selected_skill
	Audio.sfx("ui_click", 0.05, -8.0)
	Game.save_game(Game.current_slot)
	refresh()


func _on_bind_attack(k: String) -> void:
	Game.character["binds"][k] = "attack"
	Audio.sfx("ui_click", 0.05, -8.0)
	Game.save_game(Game.current_slot)
	refresh()


func refresh() -> void:
	if not Game.has_character:
		return
	var c: Dictionary = Game.character
	var cls_now: String = str(c.get("cls", ""))
	if cls_now != _cls and ClassesDB.CLASSES.has(cls_now):
		_cls = cls_now
		trees = ClassesDB.CLASSES[cls_now]["trees"]
		tree_idx = 0
		selected_skill = ""
		_grid_sig = ""
		_rebuild_tabs()
	points_label.text = "剩余技能点：%d" % int(c["skill_points"])
	for ti in tabs.size():
		var tb: Button = tabs[ti]
		tb.modulate = Color(1.15, 1.05, 0.8) if ti == tree_idx else Color(0.8, 0.78, 0.72)
	# rebuild grid if tree changed
	var tree: Dictionary = trees[clampi(tree_idx, 0, trees.size() - 1)]
	if selected_skill == "" or not SkillsDB.SKILLS.has(selected_skill):
		if tree["skills"].size() > 0:
			selected_skill = str(tree["skills"][0])
	var sig: String = str(tree["id"]) + "|" + selected_skill + "|" + str(int(c["skill_points"]))
	if sig != _grid_sig:
		_grid_sig = sig
		for ch in grid.get_children():
			ch.queue_free()
		for sid in tree["skills"]:
			var sid_s: String = str(sid)
			var cell := VBoxContainer.new()
			cell.add_theme_constant_override("separation", 2)
			grid.add_child(cell)
			var btn := Button.new()
			btn.focus_mode = Control.FOCUS_NONE
			btn.custom_minimum_size = Vector2(100, 96)
			btn.expand_icon = true
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn.add_theme_constant_override("icon_max_width", 86)
			btn.icon = Assets.icon("skill_" + sid_s)
			btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
			var hov := StyleBoxFlat.new()
			hov.bg_color = Color(1, 1, 1, 0.10)
			btn.add_theme_stylebox_override("hover", hov)
			var sel := StyleBoxFlat.new()
			sel.bg_color = Color(1.0, 0.85, 0.45, 0.22)
			sel.border_color = Color(1.0, 0.85, 0.45, 0.9)
			sel.set_border_width_all(2)
			btn.add_theme_stylebox_override("pressed", sel)
			btn.toggle_mode = true
			btn.button_pressed = (sid_s == selected_skill)
			btn.pressed.connect(_on_select.bind(sid_s))
			cell.add_child(btn)
			var lvl: int = Game.skill_level(sid_s)
			var nm := Label.new()
			nm.text = "%s  %d/20" % [str(SkillsDB.SKILLS[sid_s]["name"]), lvl]
			nm.add_theme_font_override("font", UITheme.font(16, "ui"))
			nm.add_theme_font_size_override("font_size", 16)
			nm.add_theme_color_override("font_color", UITheme.GOLD_HI if lvl > 0 else (Color(0.8, 0.78, 0.7) if Game.can_learn_skill(sid_s) == "" else Color(0.45, 0.4, 0.36)))
			nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.add_child(nm)
	# detail pane
	if selected_skill == "" or not SkillsDB.SKILLS.has(selected_skill):
		return
	var sk: Dictionary = SkillsDB.SKILLS[selected_skill]
	var lvl2: int = Game.skill_level(selected_skill)
	detail_icon.texture = Assets.icon("skill_" + selected_skill)
	detail_name.text = str(sk["name"])
	detail_rank.text = "等级 %d / 20 · %s" % [lvl2, ("已掌握" if lvl2 > 0 else "未学习")]
	var req_txt := "需要等级 %d" % int(sk["lvl"])
	if sk["req"] is Array:
		for pr in sk["req"]:
			if pr is Array:
				req_txt += " · 需先学 %s %d 级" % [str(SkillsDB.SKILLS.get(str(pr[0]), {}).get("name", str(pr[0]))), int(pr[1])]
			else:
				req_txt += " · 需先学 %s" % str(SkillsDB.SKILLS.get(str(pr), {}).get("name", str(pr)))
	detail_req.text = req_txt
	var show_lvl: int = maxi(1, lvl2)
	var desc_txt: String = SkillsDB.describe(selected_skill, show_lvl)
	if lvl2 > 0 and lvl2 < 20:
		desc_txt += "\n[color=#8f8a7d]下一级：[/color]\n" + SkillsDB.describe(selected_skill, lvl2 + 1)
	elif lvl2 == 0:
		desc_txt = "[color=#8f8a7d]（1 级效果）[/color]\n" + desc_txt
	detail_desc.text = desc_txt
	detail_type.text = "法力消耗 %d" % int(SkillsDB.mana_cost(selected_skill, maxi(1, lvl2)))
	var err2 := Game.can_learn_skill(selected_skill)
	learn_btn.disabled = err2 != ""
	learn_btn.text = "学习 (+1)" if err2 == "" else err2
	for k in BIND_KEYS:
		var cur: String = str(c["binds"].get(k, ""))
		var txt: String = "普攻" if cur == "attack" or cur == "" else str(SkillsDB.SKILLS.get(cur, {}).get("name", cur))
		(bind_current[k] as Label).text = "%s：%s" % [str(BIND_LABELS[k]), txt]
