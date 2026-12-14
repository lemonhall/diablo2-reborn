extends Control
## Death overlay.

var ui = null
var world = null
var text_label: Label
var btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.0, 0.0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(vb)
	var title := UITheme.label("你 死 了", 86, Color(0.86, 0.16, 0.12), "serif_bold")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	title.add_theme_constant_override("shadow_offset_x", 4)
	title.add_theme_constant_override("shadow_offset_y", 4)
	vb.add_child(title)
	text_label = UITheme.label("", 21, Color(0.9, 0.85, 0.78))
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.custom_minimum_size = Vector2(720, 0)
	vb.add_child(text_label)
	var b := UITheme.button("在城镇复活", 24, 300, 54)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_on_btn)
	vb.add_child(b)
	btn = b


func refresh() -> void:
	if not Game.has_character:
		return
	var hardcore: bool = bool(Game.character.get("hardcore", false))
	if hardcore:
		text_label.text = "专家模式（Hardcore）角色一旦死亡，存档将被永久删除。\n%s 的旅程到此结束。" % str(Game.character["name"])
		btn.text = "删除存档并返回标题"
	else:
		text_label.text = "%s，等级 %d 的冒险暂时结束了。\n你将在城镇中复活，并保留你的装备与等级。" % [str(Game.character["name"]), int(Game.character["level"])]
		btn.text = "在城镇复活"


func _on_btn() -> void:
	if Game.has_character and bool(Game.character.get("hardcore", false)):
		Game.delete_slot(Game.current_slot)
		ui.close_all()
		ui.return_to_title()
		return
	ui.close_panel("death")
	world.resurrect_hero()
