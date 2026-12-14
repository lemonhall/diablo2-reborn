extends Node
## Loads the procedurally generated asset manifest and caches textures.

const GEN_DIR := "res://assets/gen/"
const DIR_NAMES := ["S", "SE", "E", "NE", "N"]
const DIR_LOCAL := {
	0: [2, false],  # E
	1: [1, false],  # SE
	2: [0, false],  # S
	3: [1, true],   # SW
	4: [2, true],   # W
	5: [3, true],   # NW
	6: [4, false],  # N
	7: [3, false],  # NE
}

var manifest: Dictionary = {}
var icon_size: int = 64
var _tex: Dictionary = {}
var _icons: Dictionary = {}
var _anim_tex: Dictionary = {}


func _ready() -> void:
	var f := FileAccess.open(GEN_DIR + "manifest.json", FileAccess.READ)
	if f:
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			manifest = parsed
	icon_size = int(manifest.get("icon_size", 64))


func tex(file: String) -> Texture2D:
	if _tex.has(file):
		return _tex[file]
	var path := GEN_DIR + file
	var t: Texture2D = load(path)
	if t == null:
		push_warning("missing texture: " + path)
		t = load(GEN_DIR + "ui_slot.png")
	_tex[file] = t
	return t


func sprite_info(name: String) -> Dictionary:
	var s: Dictionary = manifest.get("sprites", {})
	return s.get(name, {})


func fx_info(name: String) -> Dictionary:
	var s: Dictionary = manifest.get("fx", {})
	return s.get(name, {})


func char_meta(char_name: String) -> Dictionary:
	var c: Dictionary = manifest.get("chars", {})
	return c.get(char_name, {})


func icon(name: String) -> AtlasTexture:
	if _icons.has(name):
		return _icons[name]
	var icons: Dictionary = manifest.get("icons", {})
	var at := AtlasTexture.new()
	at.atlas = tex("icons.png")
	if icons.has(name):
		var r: Array = icons[name]
		at.region = Rect2(float(r[0]), float(r[1]), icon_size, icon_size)
	else:
		at.region = Rect2(0, 0, icon_size, icon_size)
	_icons[name] = at
	return at


func region_tex(file: String, x: int, y: int, w: int, h: int) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = tex(file)
	at.region = Rect2(x, y, w, h)
	return at


## Creates a Sprite2D showing one frame of a sprite/fx entry (anchored at the
## bottom-center "foot" point, i.e. position is the ground contact point).
func make_sprite(info: Dictionary, anim_frame: int = 0) -> Sprite2D:
	var sp := Sprite2D.new()
	if info.is_empty():
		return sp
	sp.texture = tex(info["file"])
	sp.centered = false
	var frames := int(info.get("frames", 1))
	var w := float(info["w"]) / float(frames)
	sp.hframes = frames
	sp.frame = anim_frame % max(1, frames)
	# region: hframes works on the whole atlas, so use region_enabled instead
	sp.hframes = 1
	sp.region_enabled = true
	sp.region_rect = Rect2(float(info["x"]) + w * (anim_frame % max(1, frames)), float(info["y"]), w, float(info["h"]))
	sp.offset = Vector2(-w * 0.5, -float(info["h"]))
	return sp


func terrain_tex(name: String) -> Texture2D:
	var t: Dictionary = manifest.get("terrains", {})
	if not t.has(name):
		return null
	return tex(t[name]["file"])


func terrain_info(name: String) -> Dictionary:
	var t: Dictionary = manifest.get("terrains", {})
	return t.get(name, {})


func wall_info(style: String) -> Dictionary:
	var w: Dictionary = manifest.get("walls", {})
	return w.get(style, {})
