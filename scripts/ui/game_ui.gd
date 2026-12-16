class_name GameUI
extends CanvasLayer
## In-game UI shell: HUD + modal panels + hotkeys.

var main = null
var world: World3DGame = null
var root: Control
var hud: GameHUD
var panels: Dictionary = {}
var open_stack: Array = []
var chat_box: Control = null

const PANEL_SCRIPTS := {
	"inv": "res://scripts/ui/inv_panel.gd",
	"char": "res://scripts/ui/char_panel.gd",
	"skill": "res://scripts/ui/skill_panel.gd",
	"quest": "res://scripts/ui/quest_panel.gd",
	"dialog": "res://scripts/ui/dialog_panel.gd",
	"waypoint": "res://scripts/ui/waypoint_panel.gd",
	"pause": "res://scripts/ui/pause_panel.gd",
	"death": "res://scripts/ui/death_panel.gd",
	"craft": "res://scripts/ui/craft_panel.gd",
}


func setup(main_ref, world_ref: World3DGame) -> void:
	layer = 5
	main = main_ref
	world = world_ref
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	hud = GameHUD.new()
	hud.ui = self
	hud.set_world(world)
	root.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chat_box = load("res://scripts/ui/merc_chat_box.gd").new()
	chat_box.set("ui", self)
	chat_box.set("world", world)
	root.add_child(chat_box)
	# signals
	world.area_changed.connect(_on_area_changed)
	world.message.connect(_on_message)
	world.npc_interact.connect(_on_npc_interact)
	world.waypoint_requested.connect(_on_waypoint_requested)
	world.stash_requested.connect(_on_stash_requested)
	world.hero_died.connect(_on_hero_died)
	world.quest_changed.connect(_on_quest_changed)
	Game.message.connect(_on_message)
	Game.inventory_changed.connect(_refresh_open)
	Game.stats_changed.connect(_refresh_open)
	Game.level_up.connect(_on_level_up)


func on_enter_game() -> void:
	close_all()
	if chat_box != null:
		chat_box.call("refresh")
	hud.automap = false
	if int(Game.character.get("level", 1)) <= 2 and int(Game.character.get("skill_points", 0)) > 0 and (Game.character.get("skills", {}) as Dictionary).is_empty():
		hud.add_message("提示：按 T 打开技能面板，用初始技能点学习第一个技能；按 1-4 喝腰带上的药水。")
	for _m in hud.messages:
		pass


func _on_area_changed(title: String, sub: String) -> void:
	hud.show_banner(title, sub)
	hud.automap = false
	close_all()
	if chat_box != null:
		chat_box.call("refresh")
	if panels.has("inv") and panels["inv"].has_method("set_mode"):
		panels["inv"].set_mode("inv")


func _on_message(text: String) -> void:
	hud.add_message(text)


func _on_npc_interact(actor) -> void:
	open_dialog(actor)


func _on_waypoint_requested() -> void:
	open_panel("waypoint")


func _on_stash_requested() -> void:
	open_inv("stash")


func _on_hero_died() -> void:
	# delay death panel a little so the fall animation is visible
	await get_tree().create_timer(1.1).timeout
	if is_instance_valid(world) and world.hero != null and world.hero.is_dead:
		open_panel("death")


func _on_quest_changed() -> void:
	if panels.has("quest") and panels["quest"].visible:
		panels["quest"].refresh()


func _on_level_up(new_level: int) -> void:
	hud.show_levelup("等级提升 — Lv %d" % new_level)
	Audio.sfx("level_up", 0.0, -4.0)


func _refresh_open() -> void:
	for k in open_stack:
		if panels.has(k) and panels[k].visible and panels[k].has_method("refresh"):
			panels[k].refresh()


func _load_panel(id: String) -> Control:
	if panels.has(id):
		return panels[id]
	var p: Control = load(PANEL_SCRIPTS[id]).new()
	p.set("ui", self)
	p.set("world", world)
	p.visible = false
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(p)
	panels[id] = p
	return p


func toggle_panel(id: String) -> void:
	if id == "death":
		return
	if id == "pause":
		if panels.has("pause") and panels["pause"].visible:
			close_panel("pause")
		else:
			open_panel("pause")
		return
	if open_stack.has(id):
		close_panel(id)
		return
	# only one window at a time
	for k in open_stack.duplicate():
		close_panel(k)
	if id == "inv":
		if panels.has("inv") and panels["inv"].has_method("set_mode"):
			panels["inv"].set_mode("inv")
	open_panel(id)


func focus_chat() -> void:
	if chat_box == null or not Game.has_character:
		return
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary) or not bool(merc.get("hired", false)):
		hud.add_message("先雇佣一位佣兵才能和她聊天")
		return
	if not open_stack.is_empty():
		close_all()
	chat_box.call("focus_input")


func open_merc() -> void:
	if not Game.has_character:
		return
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary) or not bool(merc.get("hired", false)):
		hud.add_message("还没有雇佣佣兵：完成卡夏的「姐妹们的墓地」后可在她那里雇佣")
		return
	for k in open_stack.duplicate():
		close_panel(k)
	var p := _load_panel("inv")
	if p.has_method("set_mode"):
		p.set_mode("merc")
	open_panel("inv")
	Audio.sfx("ui_open", 0.05, -8.0)


func toggle_merc() -> void:
	if open_stack.has("inv") and panels.has("inv") and str(panels["inv"].get("mode")) == "merc":
		close_panel("inv")
		return
	open_merc()


func open_inv(mode: String) -> void:
	for k in open_stack.duplicate():
		close_panel(k)
	var p := _load_panel("inv")
	if p.has_method("set_mode"):
		p.set_mode(mode)
	open_panel("inv")
	Audio.sfx("ui_open", 0.05, -8.0)


func open_panel(id: String) -> void:
	var p := _load_panel(id)
	if id == "inv" and open_stack.has("inv") and panels["inv"].visible:
		return
	p.visible = true
	p.move_to_front()
	if id != "dialog" and id != "pause" and id != "death":
		for k in open_stack.duplicate():
			close_panel(k)
	elif id == "pause" or id == "death":
		for k in open_stack.duplicate():
			if k != "pause" and k != "death":
				close_panel(k)
	if not open_stack.has(id):
		open_stack.append(id)
	if p.has_method("refresh"):
		p.refresh()
	Audio.sfx("ui_open", 0.05, -10.0)


func close_panel(id: String) -> void:
	if panels.has(id):
		var p: Control = panels[id]
		if p.has_method("on_close"):
			p.on_close()
		p.visible = false
	open_stack.erase(id)


func close_all() -> void:
	for k in open_stack.duplicate():
		close_panel(k)


func open_dialog(actor) -> void:
	MercMemory.on_met_npc(actor)
	for k in open_stack.duplicate():
		close_panel(k)
	var p := _load_panel("dialog")
	p.call("set_npc", actor)
	open_panel("dialog")


func use_belt(i: int) -> void:
	if world == null or world.hero == null or world.hero.is_dead:
		return
	var it = Game.character["belt"][i]
	if not (it is Dictionary):
		hud.add_message("腰带第 %d 格是空的" % (i + 1))
		return
	if Game.quick_use_potion_index(i):
		pass


func _input(event: InputEvent) -> void:
	if world == null or world.hero == null:
		return
	if event is InputEventKey and get_viewport().gui_get_focus_owner() is LineEdit:
		if event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			get_viewport().gui_get_focus_owner().release_focus()
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey):
		return
	if event.keycode == KEY_V and open_stack.is_empty():
		if not event.echo and chat_box != null:
			chat_box.call("voice_ptt", event.pressed)
		get_viewport().set_input_as_handled()
		return
	if not event.pressed or event.echo:
		return
	var kc: int = event.keycode
	if open_stack.has("death"):
		return
	if kc == KEY_ESCAPE:
		if not open_stack.is_empty():
			# close topmost non-pause passive panels first
			var top: String = open_stack[open_stack.size() - 1]
			if top == "dialog" and panels["dialog"].has_method("on_escape"):
				panels["dialog"].on_escape()
				get_viewport().set_input_as_handled()
				return
			close_panel(top)
		else:
			open_panel("pause")
		get_viewport().set_input_as_handled()
		return
	if open_stack.has("pause"):
		return
	if kc == KEY_I:
		toggle_panel("inv")
		get_viewport().set_input_as_handled()
	elif kc == KEY_C:
		toggle_panel("char")
		get_viewport().set_input_as_handled()
	elif kc == KEY_T:
		toggle_panel("skill")
		get_viewport().set_input_as_handled()
	elif kc == KEY_J:
		toggle_panel("quest")
		get_viewport().set_input_as_handled()
	elif kc == KEY_B:
		toggle_panel("craft")
		get_viewport().set_input_as_handled()
	elif kc == KEY_O:
		toggle_merc()
		get_viewport().set_input_as_handled()
	elif kc == KEY_ENTER or kc == KEY_KP_ENTER:
		if open_stack.is_empty():
			focus_chat()
			get_viewport().set_input_as_handled()
	elif kc == KEY_L:
		if open_stack.is_empty():
			Game.settings["always_labels"] = not bool(Game.settings.get("always_labels", false))
			Game.save_settings()
			hud.add_message("掉落与怪物名称：" + ("始终显示（再按 L 关闭）" if bool(Game.settings["always_labels"]) else "按住 Alt 临时显示"))
			get_viewport().set_input_as_handled()
	elif kc == KEY_X:
		if open_stack.is_empty():
			Game.swap_weapons()
			get_viewport().set_input_as_handled()
	elif kc == KEY_TAB:
		if open_stack.is_empty():
			hud.automap = not hud.automap
		get_viewport().set_input_as_handled()
	elif kc in [KEY_1, KEY_2, KEY_3, KEY_4]:
		if open_stack.is_empty():
			use_belt(kc - KEY_1)
			get_viewport().set_input_as_handled()
	elif kc in [KEY_Q, KEY_W, KEY_E, KEY_R]:
		if open_stack.is_empty():
			var bind_key: String = "q"
			if kc == KEY_W:
				bind_key = "w"
			elif kc == KEY_E:
				bind_key = "e"
			elif kc == KEY_R:
				bind_key = "r"
			var sid: String = str(Game.character["binds"].get(bind_key, ""))
			if sid == "":
				hud.add_message("该按键尚未绑定技能，按 T 打开技能面板绑定")
			else:
				var mp: Vector2 = get_viewport().get_mouse_position()
				world.use_skill_key(bind_key, world._mouse_world(mp))
			get_viewport().set_input_as_handled()


func return_to_title() -> void:
	close_all()
	if main:
		main.return_to_title()
