class_name UICommon
## Shared UI helpers: item tooltips, rich-text conversion, misc.

const RARITY_HEX := {"normal": "#e6e2d8", "magic": "#7f8bff", "rare": "#f2e65a", "unique": "#c8a04a", "set": "#4cd964"}


static func hex(c: Color) -> String:
	return "#" + c.to_html(false)


static func to_bbcode_line(text: String, color: Color) -> String:
	return "[color=%s]%s[/color]" % [hex(color), text]


static func tooltip_for(item: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.tooltip_box())
	p.custom_minimum_size = Vector2(340, 0)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(vb)
	var lines: Array = ItemGen.describe(item)
	for i in lines.size():
		var ln: Dictionary = lines[i]
		var txt: String = str(ln["text"])
		var col: Color = ln.get("color", UITheme.BONE)
		var lbl := Label.new()
		lbl.text = txt
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
		if i == 0:
			lbl.add_theme_font_override("font", UITheme.font(22, "ui_bold"))
		else:
			lbl.add_theme_font_override("font", UITheme.font(18, "ui"))
		lbl.add_theme_font_size_override("font_size", 22 if i == 0 else 18)
		lbl.add_theme_color_override("font_color", col)
		vb.add_child(lbl)
	# requirements / value
	var base: Dictionary = ItemGen.base_of(item)
	var kind: String = str(base.get("kind", ""))
	if kind in ["weapon", "armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"]:
		var reqs: Dictionary = ItemGen.requirements(item)
		var err := Game.requirements_met(item) if Game.has_character else ""
		var req_txt := "需要等级 %d" % int(reqs.get("lvl", 1))
		if int(reqs.get("str", 0)) > 0:
			req_txt += " · 力量 %d" % int(reqs["str"])
		if int(reqs.get("dex", 0)) > 0:
			req_txt += " · 敏捷 %d" % int(reqs["dex"])
		var rl := Label.new()
		rl.text = req_txt
		rl.add_theme_font_override("font", UITheme.font(16, "ui"))
		rl.add_theme_font_size_override("font_size", 16)
		rl.add_theme_color_override("font_color", UITheme.RED if err != "" else UITheme.DIM)
		rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(rl)
		if err != "":
			var el := Label.new()
			el.text = err
			el.add_theme_font_override("font", UITheme.font(16, "ui"))
			el.add_theme_font_size_override("font_size", 16)
			el.add_theme_color_override("font_color", UITheme.RED)
			el.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb.add_child(el)
	var vl := Label.new()
	vl.text = "价值 %d 金币 · 出售 %d" % [ItemGen.item_value(item), ItemGen.sell_value(item)]
	vl.add_theme_font_override("font", UITheme.font(15, "ui"))
	vl.add_theme_font_size_override("font_size", 15)
	vl.add_theme_color_override("font_color", UITheme.DIM)
	vl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(vl)
	return p


static func skill_tooltip(skill_id: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.tooltip_box())
	p.custom_minimum_size = Vector2(380, 0)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(vb)
	var sk: Dictionary = SkillsDB.SKILLS.get(skill_id, {})
	if sk.is_empty():
		return p
	var lvl: int = Game.skill_level(skill_id)
	var nm := Label.new()
	nm.text = "%s  [%d/%d]" % [str(sk["name"]), lvl, int(sk.get("max", 20))]
	nm.add_theme_font_override("font", UITheme.font(22, "ui_bold"))
	nm.add_theme_font_size_override("font_size", 22)
	nm.add_theme_color_override("font_color", UITheme.GOLD_HI)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(nm)
	if sk.has("req") and not sk["req"].is_empty():
		var rq := ""
		for pr in sk["req"]:
			rq += "%s %d  " % [str(SkillsDB.SKILLS[pr[0]]["name"]), int(pr[1])]
		var rl := Label.new()
		rl.text = "需要：" + rq
		rl.add_theme_font_override("font", UITheme.font(15, "ui"))
		rl.add_theme_font_size_override("font_size", 15)
		rl.add_theme_color_override("font_color", UITheme.DIM)
		vb.add_child(rl)
	var desc := RichTextLabel.new()
	desc.bbcode_enabled = true
	desc.fit_content = true
	desc.scroll_active = false
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(360, 0)
	desc.add_theme_font_override("normal_font", UITheme.font(17, "ui"))
	desc.add_theme_font_size_override("normal_font_size", 17)
	desc.add_theme_color_override("default_color", UITheme.BONE)
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc.text = SkillsDB.describe(skill_id, maxi(1, lvl))
	vb.add_child(desc)
	var tip := Label.new()
	tip.text = "法力消耗 %d · 类型 %s" % [int(SkillsDB.mana_cost(skill_id, maxi(1, lvl))), str(sk["type"])]
	tip.add_theme_font_override("font", UITheme.font(15, "ui"))
	tip.add_theme_font_size_override("font_size", 15)
	tip.add_theme_color_override("font_color", UITheme.BLUE)
	vb.add_child(tip)
	return p


static func make_tooltip_layer(parent: Control) -> Control:
	var layer := Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.z_index = 100
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(layer)
	return layer


## Shows a tooltip inside `layer` near the mouse, keeping it on screen.
static func place_tooltip(layer: Control, tip: Control, mouse_pos: Vector2) -> void:
	for c in layer.get_children():
		c.queue_free()
	layer.add_child(tip)
	var vs: Vector2 = layer.get_viewport_rect().size
	var sz: Vector2 = tip.get_combined_minimum_size()
	var x: float = clampf(mouse_pos.x + 18.0, 4.0, maxf(4.0, vs.x - sz.x - 8.0))
	var y: float = clampf(mouse_pos.y + 12.0, 4.0, maxf(4.0, vs.y - sz.y - 8.0))
	tip.position = Vector2(x, y)
	tip.size = sz


static func clear_tooltip(layer: Control) -> void:
	if layer == null:
		return
	for c in layer.get_children():
		c.queue_free()


static func dim_background() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0, 0, 0, 0.55)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	return r


static func heading(text: String) -> Label:
	var l := UITheme.label(text, 28, UITheme.GOLD_HI, "serif_bold")
	return l
