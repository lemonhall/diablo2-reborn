extends Control
## Quest log panel.

var ui = null
var world = null
var list_vb: VBoxContainer
var scroll: ScrollContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UICommon.dim_background())
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UITheme.panel_box())
	pc.custom_minimum_size = Vector2(900, 0)
	cc.add_child(pc)
	var inner := PanelContainer.new()
	inner.add_theme_stylebox_override("panel", UITheme.dark_box())
	pc.add_child(inner)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	inner.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	margin.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	head.add_child(UICommon.heading("任务日志"))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close := UITheme.small_button("关闭 (Esc)", 15, 100, 30)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): ui.close_panel("quest"))
	head.add_child(close)
	vb.add_child(UITheme.divider())
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(840, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	list_vb = VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 6)
	scroll.add_child(list_vb)


func refresh() -> void:
	for ch in list_vb.get_children():
		ch.queue_free()
	if world == null or world.area.is_empty():
		return
	var act: int = int(world.area.get("act", 1))
	var shown := 0
	for qid in QuestDB.QUESTS:
		var q: Dictionary = QuestDB.QUESTS[qid]
		if int(q.get("act", 1)) != act:
			continue
		var st: int = world._quest_state(qid)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 1)
		list_vb.add_child(box)
		var title_row := HBoxContainer.new()
		box.add_child(title_row)
		var name_col := UITheme.GOLD_HI if st >= 1 else UITheme.DIM
		var nm := UITheme.label(str(q["name"]), 23, name_col, "serif_bold")
		title_row.add_child(nm)
		var state_txt := "未接取"
		var state_col := UITheme.DIM
		if st == 1:
			state_txt = "进行中"; state_col = UITheme.YELLOW
		elif st == 2:
			state_txt = "目标完成 — 回去复命"; state_col = UITheme.GREEN
		elif st == 3:
			state_txt = "已完成"; state_col = UITheme.GREEN
		var sl := UITheme.label("   " + state_txt, 17, state_col)
		title_row.add_child(sl)
		if st == 0:
			if not world.can_start_quest(qid):
				var rl := UITheme.label("需要先完成前置任务。", 16, UITheme.FAINT)
				box.add_child(rl)
				continue
			var giver: String = str(q.get("giver", ""))
			if giver == "":
				if int(q.get("auto_start", 0)) > 0:
					box.add_child(UITheme.label("进入第 %d 幕后自动触发。" % int(q["auto_start"]), 16, UITheme.DIM))
				else:
					box.add_child(UITheme.label("在探索中找到关键任务物品后自动触发。", 16, UITheme.DIM))
			else:
				var giver_name: String = str(QuestDB.NPCS.get(giver, {}).get("name", giver))
				box.add_child(UITheme.label("与 %s 交谈以接取任务。" % giver_name, 16, UITheme.DIM))
			continue
		shown += 1
		var desc := Label.new()
		desc.text = str(q.get("desc", ""))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(820, 0)
		desc.add_theme_font_override("font", UITheme.font(17, "ui"))
		desc.add_theme_font_size_override("font_size", 17)
		desc.add_theme_color_override("font_color", Color(0.84, 0.8, 0.72))
		box.add_child(desc)
		var extra := ""
		if st == 1:
			extra = str(q.get("progress_text", ""))
			var obj: Dictionary = q.get("objective", {})
			if str(obj.get("type", "")) == "kill_all":
				var prog: int = int(Game.character["quests"].get(qid, {}).get("progress", 0))
				if prog > 0:
					extra += "（已消灭 %d 只）" % prog
			elif str(obj.get("type", "")) in ["interact", "pickup_item", "assemble"]:
				var pn: int = int(Game.character["quests"].get(qid, {}).get("progress", 0))
				var need: int = int(obj.get("count", 1))
				if need > 1:
					extra += "（进度 %d/%d）" % [pn, need]
		elif st == 2:
			extra = str(q.get("objective_done_text", ""))
			var turnin: String = str(q.get("turnin", ""))
			if turnin != "":
				extra += "  向 %s 复命。" % str(QuestDB.NPCS.get(turnin, {}).get("name", turnin))
		elif st == 3:
			extra = str(q.get("done_text", ""))
		if extra != "":
			var el := Label.new()
			el.text = extra
			el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			el.custom_minimum_size = Vector2(820, 0)
			el.add_theme_font_override("font", UITheme.font(17, "ui"))
			el.add_theme_font_size_override("font_size", 17)
			el.add_theme_color_override("font_color", Color(0.72, 0.86, 0.72))
			box.add_child(el)
		var rw := UITheme.label("奖励：" + str(q.get("reward_text", "")), 16, UITheme.GOLD)
		box.add_child(rw)
		list_vb.add_child(UITheme.divider())
	if shown == 0 and list_vb.get_child_count() <= 1:
		list_vb.add_child(UITheme.label("这一幕暂时没有可进行的任务。", 18, UITheme.DIM))
