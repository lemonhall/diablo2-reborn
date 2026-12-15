extends Control
## Inventory / equipment / stash panel with click-move and tooltips.

const CELL := 54.0
const INV_CELL := 29.0
const EQUIP_ORDER := ["helm", "amulet", "armor", "weapon", "shield", "gloves", "belt", "boots", "ring1", "ring2"]
const EQUIP_LABEL := {"helm": "头盔", "amulet": "护身符", "armor": "护甲", "weapon": "武器", "shield": "盾牌", "gloves": "手套", "belt": "腰带", "boots": "靴子", "ring1": "戒指", "ring2": "戒指"}
const EQUIP_POS := {"helm": Vector2(122, 0), "amulet": Vector2(188, 0), "weapon": Vector2(40, 62), "armor": Vector2(122, 62), "shield": Vector2(188, 62), "gloves": Vector2(40, 124), "belt": Vector2(122, 124), "boots": Vector2(188, 124), "ring1": Vector2(76, 190), "ring2": Vector2(152, 190)}

var ui = null
var world = null
var mode := "inv"
var held: Dictionary = {}
var tooltip_layer: Control
var close_btn: Button
var sort_btn: Button
var chat_btn: Button
var inv_tab_btn: Button
var stash_tab_btn: Button
var stash_view := "stash"
var _panel_rect := Rect2()
var _inv_origin := Vector2.ZERO
var _equip_origin := Vector2.ZERO
var _stash_origin := Vector2.ZERO
var _belt_origin := Vector2.ZERO
var _equip_slots: Array = []
var _hover_key := ""
var f_big: Font
var f_mid: Font
var f_small: Font
var f_tiny: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	f_big = UITheme.font(26, "serif_bold")
	f_mid = UITheme.font(19, "ui_bold")
	f_small = UITheme.font(15, "ui")
	f_tiny = UITheme.font(13, "ui")
	close_btn = UITheme.small_button("关闭 (Esc)", 15, 104, 30)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(func(): ui.close_panel("inv"))
	add_child(close_btn)
	sort_btn = UITheme.small_button("整理背包", 15, 96, 30)
	sort_btn.focus_mode = Control.FOCUS_NONE
	sort_btn.pressed.connect(func():
		var sorted_ok := Game.sort_stash() if mode == "stash" else Game.sort_inventory()
		if sorted_ok:
			ui.hud.add_message("储物箱已整理" if mode == "stash" else "背包已整理")
		else:
			ui.hud.add_message("放不下全部物品，请先卖掉/丢弃一些")
		Audio.sfx("ui_click", 0.05, -8.0)
		refresh())
	add_child(sort_btn)
	inv_tab_btn = UITheme.small_button("背包", 15, 100, 30)
	inv_tab_btn.focus_mode = Control.FOCUS_NONE
	inv_tab_btn.pressed.connect(func(): _switch_stash_view("inv"))
	add_child(inv_tab_btn)
	stash_tab_btn = UITheme.small_button("储物箱", 15, 100, 30)
	stash_tab_btn.focus_mode = Control.FOCUS_NONE
	stash_tab_btn.pressed.connect(func(): _switch_stash_view("stash"))
	add_child(stash_tab_btn)
	chat_btn = UITheme.small_button("和佣兵聊天 (Enter)", 15, 160, 30)
	chat_btn.focus_mode = Control.FOCUS_NONE
	chat_btn.pressed.connect(func(): ui.focus_chat())
	add_child(chat_btn)
	tooltip_layer = UICommon.make_tooltip_layer(self)
	resized.connect(_layout)
	call_deferred("_layout")


func set_mode(m: String) -> void:
	mode = m
	if m == "stash":
		stash_view = "stash"
	held = {}
	_clear_tooltip()
	_layout()


func _switch_stash_view(v: String) -> void:
	stash_view = v
	held = {}
	_clear_tooltip()
	Audio.sfx("ui_click", 0.05, -8.0)
	refresh()


func on_close() -> void:
	held = {}
	_clear_tooltip()


func _clear_tooltip() -> void:
	_hover_key = ""
	UICommon.clear_tooltip(tooltip_layer)


func _layout() -> void:
	var w := size.x
	var h := size.y
	_equip_slots.clear()
	if mode == "inv":
		_panel_rect = Rect2((w - 1540.0) * 0.5, (h - 780.0) * 0.5, 1540.0, 780.0)
		_equip_origin = _panel_rect.position + Vector2(30, 96)
		_inv_origin = _panel_rect.position + Vector2(300, 100)
		_belt_origin = _panel_rect.position + Vector2(30, 470)
		for sl in EQUIP_ORDER:
			_equip_slots.append({"slot": sl, "rect": Rect2(_equip_origin + EQUIP_POS[sl], Vector2(CELL, CELL))})
	elif mode == "merc":
		_panel_rect = Rect2((w - 1540.0) * 0.5, (h - 780.0) * 0.5, 1540.0, 780.0)
		_equip_origin = _panel_rect.position + Vector2(40, 200)
		_inv_origin = _panel_rect.position + Vector2(300, 100)
		var mslot_pos := {"helm": Vector2(0, 0), "armor": Vector2(0, 68), "weapon": Vector2(0, 136)}
		for slm in ["helm", "armor", "weapon"]:
			_equip_slots.append({"slot": slm, "rect": Rect2(_equip_origin + mslot_pos[slm], Vector2(CELL, CELL))})
	else:
		_panel_rect = Rect2((w - 1540.0) * 0.5, (h - 780.0) * 0.5, 1540.0, 780.0)
		_inv_origin = _panel_rect.position + Vector2(30, 100)
		_stash_origin = _inv_origin
	close_btn.position = Vector2(_panel_rect.end.x - 124, _panel_rect.position.y + 18)
	close_btn.size = Vector2(104, 30)
	sort_btn.position = Vector2(_panel_rect.end.x - 124 - 104, _panel_rect.position.y + 18)
	sort_btn.size = Vector2(96, 30)
	sort_btn.visible = true
	inv_tab_btn.position = Vector2(_panel_rect.position.x + 130, _panel_rect.position.y + 18)
	inv_tab_btn.size = Vector2(110, 30)
	stash_tab_btn.position = Vector2(_panel_rect.position.x + 248, _panel_rect.position.y + 18)
	stash_tab_btn.size = Vector2(110, 30)
	inv_tab_btn.visible = (mode == "stash")
	stash_tab_btn.visible = (mode == "stash")
	chat_btn.position = Vector2(_panel_rect.position.x + 130, _panel_rect.position.y + 18)
	chat_btn.size = Vector2(160, 30)
	chat_btn.visible = (mode == "merc")
	var inv_active: bool = (mode == "inv" or stash_view == "inv")
	inv_tab_btn.modulate = Color(1.15, 1.05, 0.8) if inv_active and mode == "stash" else Color(0.85, 0.82, 0.76)
	stash_tab_btn.modulate = Color(1.15, 1.05, 0.8) if (not inv_active) and mode == "stash" else Color(0.85, 0.82, 0.76)
	queue_redraw()


func refresh() -> void:
	_layout()
	sort_btn.text = "整理储物箱" if (mode == "stash" and stash_view == "stash") else "整理背包"


func _grid_rect(origin: Vector2, ix: int, iy: int, w: int, h: int) -> Rect2:
	return Rect2(origin.x + ix * CELL, origin.y + iy * CELL, w * CELL, h * CELL)


func _inv_rect(item: Dictionary) -> Rect2:
	var sz: Vector2i = Game._item_size(item)
	return Rect2(_inv_origin.x + int(item.get("ix", 0)) * INV_CELL, _inv_origin.y + int(item.get("iy", 0)) * INV_CELL, float(sz.x) * INV_CELL, float(sz.y) * INV_CELL)


func _merc_equip_item(slot: String):
	var merc = Game.character.get("mercenary")
	if merc is Dictionary and merc.get("equip") is Dictionary:
		return merc["equip"].get(slot, null)
	return null


func _merc_auto_equip(item: Dictionary) -> void:
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary) or not bool(merc.get("hired", false)) or not bool(merc.get("alive", true)):
		ui.hud.add_message("现在没有可装备的佣兵")
		return
	var bkind: String = str(ItemGen.base_of(item).get("kind", ""))
	var slot := ""
	if bkind == "helm":
		slot = "helm"
	elif bkind == "armor":
		slot = "armor"
	elif bkind == "weapon":
		slot = "weapon"
	if slot == "":
		ui.hud.add_message("佣兵只能装备头盔 / 护甲 / 武器")
		return
	Game.merc_equip(slot, item)


func _hit_test(pos: Vector2) -> Dictionary:
	if mode == "inv":
		for es in _equip_slots:
			if (es["rect"] as Rect2).has_point(pos):
				var sl: String = str(es["slot"])
				var it = Game.character["equip"].get(sl)
				if it is Dictionary:
					return {"kind": "equip", "slot": sl, "item": it}
				return {"kind": "equip", "slot": sl, "item": null}
		for i in 4:
			var r := Rect2(_belt_origin.x + i * (CELL + 4), _belt_origin.y, CELL, CELL)
			if r.has_point(pos):
				var it2 = Game.character["belt"][i]
				return {"kind": "belt", "belt_idx": i, "item": it2 if it2 is Dictionary else null}
	elif mode == "merc":
		for es in _equip_slots:
			if (es["rect"] as Rect2).has_point(pos):
				var msl: String = str(es["slot"])
				var mit = _merc_equip_item(msl)
				if not held.is_empty() and held.get("item") == mit and str(held.get("src", "")) == "merc_equip":
					continue
				return {"kind": "merc_equip", "slot": msl, "item": mit if mit is Dictionary else null}
	# big 40x20 grid (inventory in inv/stash/merc mode)
	if mode == "inv" or mode == "stash" or mode == "merc":
		var gkey: String = stash_view if mode == "stash" else "inv"
		if Rect2(_inv_origin, Vector2(Game.INV_COLS * INV_CELL, Game.INV_ROWS * INV_CELL)).has_point(pos):
			for it in Game.character[gkey]:
				if it is Dictionary:
					if not held.is_empty() and held.get("item") == it and held.get("src", "") == gkey:
						continue
					if _inv_rect(it).has_point(pos):
						return {"kind": gkey, "item": it, "ix": int(it.get("ix", 0)), "iy": int(it.get("iy", 0))}
			return {"kind": gkey, "item": null, "ix": -1, "iy": -1}
	return {"kind": "", "item": null}


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_update_hover(event.position)
		if not held.is_empty():
			queue_redraw()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_on_left(event.position, event.shift_pressed)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_on_right(event.position)
			accept_event()


func _update_hover(pos: Vector2) -> void:
	var h := _hit_test(pos)
	var key: String = str(h.get("kind", "")) + ":" + str(h.get("slot", "")) + ":" + (str(h["item"].get("uid", -1)) if h.get("item") is Dictionary else "")
	if key == _hover_key:
		return
	_hover_key = key
	if h.get("item") is Dictionary and held.is_empty():
		UICommon.place_tooltip(tooltip_layer, UICommon.tooltip_for(h["item"]), pos)
	else:
		UICommon.clear_tooltip(tooltip_layer)


func _on_left(pos: Vector2, shift: bool) -> void:
	var h := _hit_test(pos)
	if not held.is_empty():
		_drop_held(h)
		return
	var item = h.get("item")
	if not (item is Dictionary):
		return
	if shift:
		_quick_move(h)
		return
	held = h.duplicate()
	_clear_tooltip()
	Audio.sfx("pickup", 0.04, -14.0)
	queue_redraw()


func _on_right(pos: Vector2) -> void:
	if not held.is_empty():
		held = {}
		queue_redraw()
		return
	var h := _hit_test(pos)
	var item = h.get("item")
	if not (item is Dictionary):
		return
	var kind: String = str(h.get("kind", ""))
	var base: Dictionary = ItemGen.base_of(item)
	var bkind: String = str(base.get("kind", ""))
	match kind:
		"inv":
			if mode == "merc":
				_merc_auto_equip(item)
				_clear_tooltip()
				queue_redraw()
				return
			if not item.get("identified", true):
				var sc: Dictionary = Game.has_consumable("scroll_id")
				if not sc.is_empty():
					Game.use_scroll(sc, item)
				else:
					ui.hud.add_message("需要鉴定卷轴")
			elif bkind == "potion":
				if not Game.use_potion(item):
					ui.hud.add_message("现在不需要使用")
			elif bkind == "scroll" or bkind == "tome":
				Game.use_scroll(item)
			elif bkind in ["weapon", "armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"]:
				if not Game.equip_item(item):
					pass
			elif bkind == "quest":
				ui.hud.add_message("任务物品：" + ItemGen.display_name(item))
			elif bkind in ["rune", "gem", "jewel"]:
				ui.hud.add_message("按住并拖到带孔的装备上镶嵌：" + ItemGen.display_name(item))
			elif bkind == "charm":
				ui.hud.add_message("护身符（小/大/超大）放在背包里即可生效，无需装备：" + ItemGen.display_name(item))
			elif bkind == "essence":
				ui.hud.add_message("五章 Boss 的精华可在赫拉迪克方块（B）中合成救赎令牌")
			elif bkind == "token":
				if Game.respec():
					Game.character["inv"].erase(item)
					Game.inventory_changed.emit()
		"equip":
			Game.unequip_item(str(h.get("slot", "")))
		"belt":
			if bkind == "potion":
				Game.quick_use_potion_index(int(h.get("belt_idx", 0)))
		"stash":
			Game.move_item(item, "inv", -1, -1, "stash")
		"merc_equip":
			Game.merc_unequip(str(h.get("slot", "")))
	_clear_tooltip()
	queue_redraw()


func _quick_move(h: Dictionary) -> void:
	var item: Dictionary = h["item"]
	var kind: String = str(h.get("kind", ""))
	var base: Dictionary = ItemGen.base_of(item)
	var bkind: String = str(base.get("kind", ""))
	match kind:
		"inv":
			if mode == "merc":
				_merc_auto_equip(item)
				_clear_tooltip()
				queue_redraw()
				return
			if mode == "stash":
				Game.move_item(item, "stash", -1, -1, "inv")
			elif bkind in ["weapon", "armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"]:
				Game.equip_item(item)
			elif bkind == "potion":
				var placed := false
				for i in 4:
					if Game.character["belt"][i] == null:
						placed = Game.move_item(item, "belt", -1, -1, "inv", i)
						break
				if not placed and mode != "stash":
					Game.move_item(item, "stash" if mode == "stash" else "inv", -1, -1, "inv")
		"stash":
			Game.move_item(item, "inv", -1, -1, "stash")
		"equip":
			Game.unequip_item(str(h.get("slot", "")))
		"belt":
			Game.move_item(item, "inv", -1, -1, "belt")
		"merc_equip":
			Game.merc_unequip(str(h.get("slot", "")))
	_clear_tooltip()
	queue_redraw()


func _drop_held(h: Dictionary) -> void:
	if held.is_empty():
		return
	var it: Dictionary = held["item"]
	var src: String = str(held.get("src", "inv"))
	var _hb: int = int(held.get("belt_idx", -1))
	var ok := false
	var hkind: String = str(h.get("kind", ""))
	var held_bkind: String = str(ItemGen.base_of(it).get("kind", ""))
	if src == "merc_equip":
		if hkind == "inv":
			var mslot_d: String = str(held.get("slot", ""))
			if Game.merc_unequip(mslot_d):
				Game.move_item(it, "inv", int(h.get("ix", -1)), int(h.get("iy", -1)), "inv", -1)
				Audio.sfx("pickup", 0.04, -10.0)
		held = {}
		queue_redraw()
		return
	if src == "inv" and held_bkind in ["rune", "gem", "jewel"] and (hkind == "inv" or hkind == "equip") and h.get("item") is Dictionary:
		var tgt: Dictionary = h["item"]
		if tgt != it:
			if Game.socket_item(tgt, it):
				held = {}
				Audio.sfx("pickup", 0.04, -10.0)
				_clear_tooltip()
				queue_redraw()
			return
	if hkind == "equip":
		if src == "inv":
			var slot: String = str(h.get("slot", ""))
			var bkind: String = str(ItemGen.base_of(it).get("kind", ""))
			var match_slot: bool = bkind == slot or (bkind == "ring" and slot in ["ring1", "ring2"])
			if match_slot:
				ok = Game.equip_item(it)
			elif bkind == "charm":
				ui.hud.add_message("护身符放在背包里即可生效，无需装备")
			else:
				ui.hud.add_message("无法装备到该位置")
	elif hkind == "inv":
		ok = Game.move_item(it, "inv", int(h.get("ix", 0)), int(h.get("iy", 0)), src, -1)
	elif hkind == "stash":
		if mode == "stash":
			ok = Game.move_item(it, "stash", int(h.get("ix", 0)), int(h.get("iy", 0)), src, -1)
	elif hkind == "belt":
		ok = Game.move_item(it, "belt", -1, -1, src, int(h.get("belt_idx", 0)))
	elif hkind == "merc_equip":
		if src == "inv":
			var mslot_t: String = str(h.get("slot", ""))
			var want: String = "helm" if mslot_t == "helm" else ("armor" if mslot_t == "armor" else ("weapon" if mslot_t == "weapon" else ""))
			if want != "" and held_bkind == want:
				ok = Game.merc_equip(mslot_t, it)
			elif want != "":
				ui.hud.add_message("佣兵装备栏只能放：头盔 / 护甲 / 武器")
	if ok:
		if src == "equip":
			Game.recalc_stats()
		held = {}
		Audio.sfx("pickup", 0.04, -10.0)
	else:
		# if dropped on a non-placeable spot, keep holding; click outside grid to cancel
		pass
	queue_redraw()


func _process(_delta: float) -> void:
	if not held.is_empty():
		queue_redraw()


func _draw() -> void:
	if ui == null:
		return
	var vs := size
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.52))
	draw_style_box(UITheme.panel_box(), _panel_rect)
	draw_style_box(UITheme.dark_box(), _panel_rect.grow(-14))
	var title := "背包" if mode == "inv" else ("佣兵装备" if mode == "merc" else "储物箱")
	draw_string(f_big, _panel_rect.position + Vector2(34, 54), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UITheme.GOLD_HI)
	var gold_txt := "金币：%d" % int(Game.character["gold"])
	var gt_w: float = f_mid.get_string_size(gold_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	draw_string(f_mid, Vector2(_panel_rect.end.x - 244 - gt_w, _panel_rect.position.y + 40), gold_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UITheme.GOLD)
	if mode == "inv":
		# ---- equipment
		draw_string(f_mid, _equip_origin + Vector2(0, -14), "装备", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UITheme.GOLD)
		for es in _equip_slots:
			var r: Rect2 = es["rect"]
			draw_texture_rect(Assets.tex("ui_slot.png"), r, false)
			var sl: String = str(es["slot"])
			var it = Game.character["equip"].get(sl)
			if it is Dictionary:
				_draw_item(it, r, false)
			else:
				var lbl: String = EQUIP_LABEL.get(sl, sl)
				var tw: float = f_tiny.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
				draw_string(f_tiny, Vector2(r.position.x + r.size.x * 0.5 - tw * 0.5, r.position.y + r.size.y * 0.5 + 5), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.55, 0.5, 0.42))
		# ---- stats summary
		var d: Dictionary = Game.character.get("derived", {})
		var sx := _equip_origin.x
		var sy := _equip_origin.y + 262.0
		var lines: Array = [
			"伤害 %d - %d   防御 %d" % [int(d.get("weapon_dmg", [0, 0])[0]), int(d.get("weapon_dmg", [0, 0])[1]), int(d.get("def", 0))],
			"力量 %d  敏捷 %d  体力 %d  精力 %d" % [int(d.get("str", 0)), int(d.get("dex", 0)), int(d.get("vit", 0)), int(d.get("energy", 0))],
			"命中 %d  格挡 %d%%  暴击 %.1f%%" % [int(d.get("ar", 0)), int(d.get("block", 0)), float(d.get("crit", 0.0))],
		]
		for i in lines.size():
			draw_string(f_small, Vector2(sx, sy + i * 24), str(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.84, 0.8, 0.7))
		# ---- inventory grid (10 x 20)
		draw_string(f_mid, Vector2(_inv_origin.x, _inv_origin.y - 14), "背包 (%d×%d)" % [Game.INV_COLS, Game.INV_ROWS], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UITheme.GOLD)
		for cy in Game.INV_ROWS:
			for cx in Game.INV_COLS:
				draw_texture_rect(Assets.tex("ui_slot.png"), Rect2(_inv_origin.x + cx * INV_CELL, _inv_origin.y + cy * INV_CELL, INV_CELL, INV_CELL), false)
		for it in Game.character["inv"]:
			if it is Dictionary:
				if not held.is_empty() and held.get("item") == it and held.get("src", "") == "inv":
					continue
				_draw_item(it, _inv_rect(it), true, 1.0, INV_CELL)
		# ---- belt (right side)
		draw_string(f_mid, Vector2(_belt_origin.x, _belt_origin.y - 12), "腰带", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UITheme.GOLD)
		for i in 4:
			var br := Rect2(_belt_origin.x + i * (CELL + 4), _belt_origin.y, CELL, CELL)
			draw_texture_rect(Assets.tex("ui_slot.png"), br, false)
			draw_string(f_tiny, br.position + Vector2(5, 16), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.9, 0.85, 0.7))
			var bit = Game.character["belt"][i]
			if bit is Dictionary and not (not held.is_empty() and held.get("item") == bit and held.get("src", "") == "belt"):
				_draw_item(bit, br, false)
		# hint
		draw_string(f_small, Vector2(_inv_origin.x, _inv_origin.y + Game.INV_ROWS * INV_CELL + 24), "左键拖动 · 右键使用/装备 · Shift+左键快速装备 · 拖出面板取消", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UITheme.DIM)
	elif mode == "merc":
		# ---- mercenary panel: overview + 3 equipment slots + hero inventory grid
		var mpx: float = _panel_rect.position.x
		var mpy: float = _panel_rect.position.y
		var merc_cur = Game.character.get("mercenary")
		if merc_cur is Dictionary and bool(merc_cur.get("hired", false)):
			var mdef: Dictionary = MercsDB.TYPES.get(str(merc_cur.get("type", "")), {})
			var mlvl: int = int(merc_cur.get("level", int(Game.character.get("level", 1))))
			var malive: bool = bool(merc_cur.get("alive", true))
			draw_string(f_mid, Vector2(mpx + 36, mpy + 102), "%s · %s" % [str(merc_cur.get("name", "佣兵")), str(mdef.get("name", "佣兵"))], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UITheme.GOLD_HI)
			draw_string(f_small, Vector2(mpx + 36, mpy + 126), "等级 %d · %s" % [mlvl, "并肩作战中" if malive else "已倒下，回城找佣兵队长复活"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, (UITheme.BONE if malive else Color(0.9, 0.5, 0.4)))
			var mhp_txt := "生命：—"
			if world != null and malive:
				for mao in world.actors:
					if mao != null and is_instance_valid(mao) and mao.team == 1 and mao.ally_kind == "merc":
						mhp_txt = "生命 %d/%d · 攻击 %d-%d · 防御 %d" % [int(maxf(0.0, mao.hp)), int(mao.max_hp), int(mao.dmg[0]), int(mao.dmg[1]), int(mao.defense)]
						break
			draw_string(f_tiny, Vector2(mpx + 36, mpy + 148), mhp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.84, 0.8, 0.7))
		else:
			draw_string(f_mid, Vector2(mpx + 36, mpy + 102), "尚未雇佣佣兵", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UITheme.DIM)
		draw_string(f_mid, Vector2(_equip_origin.x, _equip_origin.y - 14), "佣兵装备", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UITheme.GOLD)
		for es in _equip_slots:
			var mr: Rect2 = es["rect"]
			draw_texture_rect(Assets.tex("ui_slot.png"), mr, false)
			var msl2: String = str(es["slot"])
			var mit2 = _merc_equip_item(msl2)
			if mit2 is Dictionary:
				if held.is_empty() or not (held.get("item") == mit2 and str(held.get("src", "")) == "merc_equip"):
					_draw_item(mit2, mr, false)
			else:
				var mlbl: String = EQUIP_LABEL.get(msl2, msl2)
				var mtw: float = f_tiny.get_string_size(mlbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
				draw_string(f_tiny, Vector2(mr.position.x + mr.size.x * 0.5 - mtw * 0.5, mr.position.y + mr.size.y * 0.5 + 5), mlbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.55, 0.5, 0.42))
			draw_string(f_small, Vector2(mr.position.x + CELL + 14, mr.position.y + 34), EQUIP_LABEL.get(msl2, msl2), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.86, 0.8, 0.66))
		draw_string(f_tiny, Vector2(_equip_origin.x, _equip_origin.y + 136 + CELL + 22), "佣兵只能使用非职业专属装备", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.DIM)
		draw_string(f_tiny, Vector2(_equip_origin.x, _equip_origin.y + 136 + CELL + 40), "武器受佣兵类型限制（罗格：弓/十字弓）", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.DIM)
		draw_string(f_tiny, Vector2(_equip_origin.x, _equip_origin.y + 136 + CELL + 58), "等级随角色等级同步提升", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.DIM)
		# hero inventory grid for drag & drop
		draw_string(f_mid, Vector2(_inv_origin.x, _inv_origin.y - 14), "背包 (%d×%d)" % [Game.INV_COLS, Game.INV_ROWS], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UITheme.GOLD)
		for cy in Game.INV_ROWS:
			for cx in Game.INV_COLS:
				draw_texture_rect(Assets.tex("ui_slot.png"), Rect2(_inv_origin.x + cx * INV_CELL, _inv_origin.y + cy * INV_CELL, INV_CELL, INV_CELL), false)
		for it in Game.character["inv"]:
			if it is Dictionary:
				if not held.is_empty() and held.get("item") == it and held.get("src", "") == "inv":
					continue
				_draw_item(it, _inv_rect(it), true, 1.0, INV_CELL)
		draw_string(f_small, Vector2(_inv_origin.x, _inv_origin.y + Game.INV_ROWS * INV_CELL + 24), "拖到左侧装备栏给佣兵穿上 · 右键快速装备 · 右键/拖回背包卸下", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UITheme.DIM)
	else:
		# ---- stash mode: one big 40x20 grid; switch between 背包 / 储物箱 with the tabs
		var panel_title: String = "背包 (%d×%d)" if stash_view == "inv" else "储物箱 (%d×%d)"
		draw_string(f_mid, Vector2(_inv_origin.x, _inv_origin.y - 14), panel_title % [Game.INV_COLS, Game.INV_ROWS], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UITheme.GOLD)
		for cy in Game.INV_ROWS:
			for cx in Game.INV_COLS:
				draw_texture_rect(Assets.tex("ui_slot.png"), Rect2(_inv_origin.x + cx * INV_CELL, _inv_origin.y + cy * INV_CELL, INV_CELL, INV_CELL), false)
		for it in Game.character[stash_view]:
			if it is Dictionary:
				if not held.is_empty() and held.get("item") == it and held.get("src", "") == stash_view:
					continue
				_draw_item(it, _inv_rect(it), true, 1.0, INV_CELL)
		draw_string(f_small, Vector2(_inv_origin.x, _inv_origin.y + Game.INV_ROWS * INV_CELL + 24), "Shift+左键 在背包与储物箱之间快速移动 · 点击上方页签切换", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UITheme.DIM)
	# held item at cursor
	if not held.is_empty():
		var m: Vector2 = get_local_mouse_position()
		var hsrc: String = str(held.get("src", "inv"))
		var hcell: float = CELL if (hsrc == "belt" or hsrc == "equip" or hsrc == "merc_equip") else INV_CELL
		var hsz: Vector2i = Game._item_size(held["item"])
		var hrect := Rect2(m - Vector2(float(hsz.x) * hcell * 0.5, float(hsz.y) * hcell * 0.5), Vector2(float(hsz.x) * hcell, float(hsz.y) * hcell))
		draw_rect(hrect.grow(2), Color(1, 1, 1, 0.2))
		_draw_item(held["item"], hrect, false, 0.85, hcell)


func _draw_item(item: Dictionary, rect: Rect2, _stretch: bool, alpha_mod: float = 1.0, cell: float = CELL) -> void:
	if not (item is Dictionary):
		return
	var rar: Color = ItemGen.rarity_color(item)
	var inner := rect.grow(-2)
	draw_rect(inner, Color(rar.r, rar.g, rar.b, 0.10 * alpha_mod))
	if rect.size.x > cell * 1.1 or rect.size.y > cell * 1.1:
		draw_rect(inner, Color(rar.r, rar.g, rar.b, 0.30 * alpha_mod), false, 1.5)
	var icon: Texture2D = Assets.icon(ItemGen.icon_name(item))
	modulate = Color(1, 1, 1, alpha_mod)
	var icon_size: float = maxf(24.0, minf(rect.size.x, rect.size.y) - 8.0)
	var icon_pos: Vector2 = rect.position + (rect.size - Vector2(icon_size, icon_size)) * 0.5
	draw_texture_rect(icon, Rect2(icon_pos, Vector2(icon_size, icon_size)), false)
	if not item.get("identified", true):
		draw_string(f_mid, Vector2(rect.position.x + 5, rect.position.y + 22), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1.0, 0.85, 0.4))
	var qty: int = int(item.get("qty", 1))
	if qty > 1:
		draw_string(f_small, Vector2(rect.end.x - 34, rect.end.y - 5), str(qty), HORIZONTAL_ALIGNMENT_RIGHT, 28, 15, Color(1, 1, 1))
