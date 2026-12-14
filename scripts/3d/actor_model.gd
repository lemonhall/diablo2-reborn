class_name ActorModel
extends Node3D
## Procedurally animated actor model. v2 humanoids use a pose-blending controller with
## analytic two-bone leg IK, eased attack/cast/hit/death timelines and spring secondary motion.

var kind := "humanoid"
var rig: Dictionary = {}
var base: Dictionary = {}
var extra: Dictionary = {}
var weapon_type := "none"
var move_amp := 0.0
var move_target := 0.0
var phase := 0.0
var t := 0.0
var action := ""
var action_t := 0.0
var action_dur := 0.45
var action_style := ""
var action_variant := 0
var dead := false
var dead_t := 0.0
var hover := 0.0
var meshes: Array[MeshInstance3D] = []
var _flash_t := 0.0
var _flash_mat: StandardMaterial3D
var _flash_active := false
var idle_speed := 1.0
# --- v2 state
var _pose: Dictionary = {}
var _springs: Dictionary = {}
var _combo_i := 0
var _combo_t := -10.0
var _hit_side := 1.0
var _jump_leg := 0
var _step_offset := 0.0
var _force_phase: float = -1.0
var _death_dir := 1.0
var _dummy_kick := 0.0


func reset_anim() -> void:
	action = ""
	action_t = 0.0
	action_style = ""
	action_variant = 0
	dead = false
	dead_t = 0.0
	t = 0.0
	move_amp = 0.0
	move_target = 0.0
	_pose.clear()
	_springs.clear()
	_dummy_kick = 0.0
	rotation = Vector3.ZERO
	position = Vector3.ZERO
	scale = Vector3.ONE * float(base.get("scale", 1.0))


func register_meshes(n: Node) -> void:
	if n is MeshInstance3D:
		meshes.append(n)
	for c in n.get_children():
		register_meshes(c)


func set_move(v: float) -> void:
	move_target = clampf(v, 0.0, 1.0)


func play_action(a: String, duration: float = 0.45, style: String = "") -> void:
	if dead:
		return
	# combo tracking for melee swings: alternate between variants
	if a == "attack" and (style == "" or style == "melee"):
		if t - _combo_t < 1.2:
			_combo_i += 1
		else:
			_combo_i = 0
		_combo_t = t
	elif a == "hit":
		_hit_side = 1.0 if randf() < 0.5 else -1.0
	action = a
	action_t = duration
	action_dur = duration
	action_style = style
	action_variant = _pick_attack_variant(a, style)


func _pick_attack_variant(a: String, style: String) -> int:
	if a != "attack":
		return 0
	if style == "bow" or style == "cast":
		return 0
	if weapon_type in ["greatsword", "axe2h", "hammer", "club"]:
		return 1
	if weapon_type == "dagger":
		return 2 if _combo_i % 2 == 1 else 0
	if weapon_type == "spear" or weapon_type == "javelin":
		return 2 if _combo_i % 2 == 0 else 0
	if weapon_type == "staff" or weapon_type == "wand" or weapon_type == "none":
		return 2 if _combo_i % 2 == 1 else 0
	var v: int = _combo_i % 3
	return v


func hit_flash() -> void:
	_flash_t = 0.12
	if kind == "dummy":
		_dummy_kick = minf(_dummy_kick + 1.0, 3.0)
		_hit_side = 1.0 if randf() < 0.5 else -1.0


func die() -> void:
	if dead:
		return
	dead = true
	dead_t = 0.0
	action = ""
	_death_dir = 1.0


func revive() -> void:
	dead = false
	dead_t = 0.0
	rotation = Vector3.ZERO
	position = Vector3.ZERO
	_pose.clear()
	scale = Vector3.ONE * float(base.get("scale", 1.0))
	_flash_t = 0.0
	action = ""
	action_t = 0.0


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	t += delta
	if _flash_t > 0.0:
		_flash_t -= delta
		if not _flash_active:
			_flash_active = true
			_flash_mat = MatLib.solid(Color(1.0, 0.75, 0.7), 0.6, 0.0, 2.4)
			for m in meshes:
				if is_instance_valid(m):
					m.material_overlay = _flash_mat
	elif _flash_active:
		_flash_active = false
		for m in meshes:
			if is_instance_valid(m):
				m.material_overlay = null
	if dead:
		if kind == "humanoid":
			_update_humanoid_dead(delta)
		else:
			dead_t += delta
			var k := clampf(dead_t / 0.45, 0.0, 1.0)
			k = k * k * (3.0 - 2.0 * k)
			rotation.x = -PI * 0.5 * k
			position.y = -0.05 * k
		return
	if action != "":
		action_t -= delta
		if action_t <= 0.0:
			action = ""
			action_style = ""
	move_amp = move_toward(move_amp, move_target, delta * 4.5)
	var advance: float = 0.12 + 0.88 * move_amp
	phase += delta * 10.2 * advance
	match kind:
		"humanoid":
			_update_humanoid(delta)
		"spider":
			_anim_spider(delta)
		"quad":
			_anim_quad(delta)
		"worm":
			_anim_worm(delta)
		"bird":
			_anim_bird(delta)
		"dummy":
			_anim_dummy(delta)


func _anim_dummy(_delta: float) -> void:
	var body: Node3D = rig.get("body")
	if body == null:
		return
	if _dummy_kick > 0.0:
		for key in ["dummy_x", "dummy_z"]:
			var s: Dictionary = _springs.get(key, {"x": 0.0, "v": 0.0})
			var add: float = -_dummy_kick * (1.5 if key == "dummy_x" else 0.5 * _hit_side)
			s["v"] = float(s["v"]) + add
			_springs[key] = s
		_dummy_kick = 0.0
	var rx: float = _spring("dummy_x", 0.0, 52.0, 2.3, _delta)
	var rz: float = _spring("dummy_z", 0.0, 48.0, 2.5, _delta)
	body.rotation = Vector3(rx + sin(t * 1.3) * 0.004, 0.0, rz + sin(t * 0.9) * 0.003)
	if rig.has("head"):
		var head: Node3D = rig["head"]
		head.rotation = Vector3(rx * 0.55 + sin(t * 1.1 + 0.6) * 0.01, sin(t * 0.5) * 0.03, rz * 0.5)


func _action_progress() -> float:
	if action == "" or action_dur <= 0.0:
		return -1.0
	return clampf(1.0 - action_t / action_dur, 0.0, 1.0)


# ===========================================================================
# HUMAN V2
# ===========================================================================
func _set_rot(node: Node3D, key: String, target: Vector3, rate: float, delta: float) -> void:
	if node == null:
		return
	var cur: Vector3 = _pose.get(key, node.rotation)
	var k: float = 1.0 - exp(-rate * delta)
	var nv: Vector3 = cur.lerp(target, k)
	_pose[key] = nv
	node.rotation = nv


func _spring(key: String, target: float, k: float, damp: float, delta: float) -> float:
	var s: Dictionary = _springs.get(key, {"x": target, "v": 0.0})
	s["v"] = float(s["v"]) + (target - float(s["x"])) * k * delta - float(s["v"]) * damp * delta
	s["x"] = float(s["x"]) + float(s["v"]) * delta
	_springs[key] = s
	return float(s["x"])


func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


func _ease_out(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 - (1.0 - u) * (1.0 - u) * (1.0 - u)


func _seg(p: float, a: float, b: float) -> float:
	if b <= a:
		return 1.0 if p >= b else 0.0
	return clampf((p - a) / (b - a), 0.0, 1.0)


## two-bone leg IK in the hips local frame (sagittal plane). Returns nothing; writes joint rotations.
func _solve_leg(leg: Node3D, shin: Node3D, foot: Node3D, side: float, hips_y: float, hip_x: float, hip_dy: float, foot_z: float, foot_lift: float, foot_pitch: float, hips_rot_x: float, splay: float = 0.0) -> void:
	if leg == null or shin == null or foot == null:
		return
	var l1: float = float(base.get("leg_l1", 0.45))
	var l2: float = float(base.get("leg_l2", 0.45))
	var ankle: float = float(base.get("ankle", 0.075))
	var dy: float = (ankle + foot_lift) - (hips_y + hip_dy)
	var dz: float = foot_z
	var d: float = clampf(sqrt(dy * dy + dz * dz), 0.12, l1 + l2 - 0.002)
	var beta: float = acos(clampf((d * d - l1 * l1 - l2 * l2) / (2.0 * l1 * l2), -1.0, 1.0))
	var gamma: float = atan2(l2 * sin(beta), l1 + l2 * cos(beta))
	var phi: float = atan2(dz, -dy)
	var alpha: float = phi + gamma
	leg.rotation.x = -alpha - hips_rot_x
	leg.rotation.z = splay * side
	shin.rotation.x = beta
	foot.rotation.x = alpha - beta + foot_pitch


func _update_humanoid(delta: float) -> void:
	var hips: Node3D = rig.get("hips")
	var torso: Node3D = rig.get("torso")
	var head: Node3D = rig.get("head")
	if hips == null or torso == null:
		return
	var arm_l: Node3D = rig.get("arm_l")
	var arm_r: Node3D = rig.get("arm_r")
	var fore_l: Node3D = rig.get("fore_l")
	var fore_r: Node3D = rig.get("fore_r")
	var hand_l: Node3D = rig.get("hand_l")
	var hand_r: Node3D = rig.get("hand_r")
	var leg_l: Node3D = rig.get("leg_l")
	var leg_r: Node3D = rig.get("leg_r")
	var shin_l: Node3D = rig.get("shin_l")
	var shin_r: Node3D = rig.get("shin_r")
	var foot_l: Node3D = rig.get("foot_l")
	var foot_r: Node3D = rig.get("foot_r")
	if arm_l == null or arm_r == null or leg_l == null:
		return
	var b_phase: float = float(base.get("phase", 0.0))
	var hunch: float = float(base.get("hunch", 0.0))
	var hips_y0: float = float(base.get("hips_y", 0.985))
	var hip_x: float = float(base.get("hip_x", 0.092))
	var hip_dy: float = float(base.get("hip_dy", -0.035))
	var two_hand: bool = bool(base.get("two_handed", false))
	var has_shield: bool = bool(base.get("has_shield", false))
	var outfit: String = str(base.get("outfit", "leather"))
	var mv: float = move_amp
	var p: float = _action_progress()
	var act: String = action
	var breath: float = sin(t * 1.65 + b_phase) * idle_speed
	var sway: float = sin(t * 0.55 + b_phase * 0.7)
	# ---------------- hips base (movement + idle)
	var stride: float = 0.245 * mv
	var lift_h: float = 0.105 * mv
	var bob: float = -0.028 * mv + 0.022 * mv * sin(phase * 2.0 + 0.4) + breath * 0.006 * (1.0 - mv)
	var sway_x: float = 0.012 * mv * sin(phase) + 0.015 * sway * (1.0 - mv)
	var hips_z: float = 0.0
	var hips_rx: float = 0.045 * mv + hunch * 0.3 + breath * 0.008
	var hips_ry: float = 0.075 * mv * sin(phase)
	var hips_rz: float = 0.022 * mv * sin(phase) + 0.02 * sway * (1.0 - mv)
	var torso_rx: float = hunch * 0.55 + 0.035 * mv + breath * 0.014
	var torso_ry: float = -0.085 * mv * sin(phase)
	var torso_rz: float = 0.02 * mv * sin(phase)
	var head_rx: float = -hunch * 0.45 + sin(t * 1.25 + 1.0) * 0.025 - torso_rx * 0.5
	var head_ry: float = sin(t * 0.45 + b_phase * 2.0) * 0.22 * (1.0 - mv * 0.8)
	var head_rz: float = 0.0
	# ---------------- arms rest poses
	var arl := Vector3(-0.16, 0.0, 0.12)      # arm_l euler
	var arr := Vector3(-0.22, 0.0, -0.12)      # arm_r
	var frl := -0.42
	var frr := -0.68
	var swing_l := 0.38
	var swing_r := 0.38
	var arm_rates_l := 16.0
	var arm_rates_r := 16.0
	if two_hand and weapon_type in ["greatsword", "axe2h", "hammer", "club"]:
		# both hands on the weapon grip in front of the body
		arr = Vector3(-0.36, 0.26, -0.3)
		frr = -0.62
		arl = Vector3(-0.5, -0.3, 0.42)
		frl = -0.78
		swing_l = 0.12; swing_r = 0.12
	elif weapon_type == "staff" or weapon_type == "wand":
		arr = Vector3(-0.12, 0.05, -0.2)
		frr = -0.72
		arl = Vector3(-0.22, 0.1, 0.24)
		frl = -0.85
		swing_r = 0.14; swing_l = 0.2
	elif weapon_type == "bow" or weapon_type == "crossbow":
		arl = Vector3(-0.36, -0.1, 0.26)
		frl = -0.5
		arr = Vector3(-0.25, 0.05, -0.2)
		frr = -0.8
		swing_l = 0.16; swing_r = 0.2
	else:
		if has_shield:
			arl = Vector3(-0.3, 0.12, 0.24)
			frl = -1.12
			swing_l = 0.12
		elif two_hand:
			arl = Vector3(-0.4, -0.25, 0.36)
			frl = -0.75
			swing_l = 0.12
		if weapon_type != "none":
			arr = Vector3(-0.08, 0.0, -0.14)
			frr = -0.45
			swing_r = 0.22
	# walking swing (opposite arm to leg) + idle arm drift
	arr.x += -swing_r * mv * cos(phase) + sin(t * 1.3 + 0.4) * 0.018 * (1.0 - mv)
	arl.x += swing_l * mv * cos(phase) + sin(t * 1.3 + 1.6) * 0.018 * (1.0 - mv)
	frr += 0.12 * mv * sin(phase)
	frl += 0.1 * mv * sin(phase + 1.0)
	arr.z += 0.03 * mv * sin(phase)
	arl.z -= 0.03 * mv * sin(phase)
	arr.y += 0.08 * mv * sin(phase)
	arl.y -= 0.06 * mv * sin(phase)
	# breathing arm lift
	arr.x += breath * 0.012
	arl.x += breath * 0.012
	var hips_rot_x_for_legs: float = hips_rx
	var crouch: float = 0.0
	var lunge: float = 0.0
	var foot_pitch_l := 0.0
	var foot_pitch_r := 0.0
	# ---------------- action overlays
	if p >= 0.0:
		if act == "attack" and action_style == "cast":
			act = "cast"
		match act:
			"attack":
				if action_style == "bow":
					# left arm extends the bow, right arm draws and releases
					var draw: float = _ease(_seg(p, 0.0, 0.45))
					var release: float = _ease(_seg(p, 0.5, 0.62))
					var settle: float = _ease(_seg(p, 0.72, 1.0))
					var held: float = draw * (1.0 - settle)
					arl = Vector3(lerp(-0.4, -1.42, held), 0.0, 0.05)
					frl = lerp(-0.55, -0.06, held)
					var pull: float = lerpf(-1.15, -1.85, held)
					arr = Vector3(lerp(-0.3, -1.2, held), 0.28 * held, -0.05)
					arm_rates_l = 26.0
					if release > 0.0 and release < 1.0:
						frr = lerpf(pull, -0.35, release)
						arr.x = lerpf(arr.x, -1.1, release * 0.4)
					else:
						frr = pull
					torso_ry += 0.22 * held
					head_ry += -0.15 * held
				else:
					var var0: int = action_variant
					var wu: float = 0.34
					var se: float = 0.6
					if var0 == 0:
						# horizontal slash from right to left
						if p < wu:
							var k: float = _ease(p / wu)
							torso_ry = lerpf(torso_ry, 0.55, k)
							hips_ry = lerpf(hips_ry, 0.18, k)
							arr = Vector3(lerpf(arr.x, -0.5, k), -0.2, lerpf(arr.z, -1.0, k))
							frr = lerpf(frr, -1.3, k)
							arl = Vector3(lerpf(arl.x, -0.75, k), 0.3, lerpf(arl.z, 0.3, k))
							frl = lerpf(frl, -1.1, k)
							torso_rx -= 0.06 * k
						elif p < se:
							var k2: float = _ease_out((p - wu) / (se - wu))
							torso_ry = lerpf(0.55, -0.55, k2)
							hips_ry = lerpf(0.18, -0.12, k2)
							arr = Vector3(lerpf(-0.5, -1.25, k2), 0.3, lerpf(-1.0, 0.5, k2))
							frr = lerpf(-1.3, -0.25, k2)
							arl = Vector3(lerpf(-0.75, -0.2, k2), 0, 0.25)
							frl = lerpf(-1.1, -0.55, k2)
							torso_rx += lerpf(-0.06, 0.2, k2)
							hips_rz += 0.08 * k2
							lunge = 0.12 * k2
							crouch = 0.04 * k2
						else:
							var k3: float = _ease((p - se) / (1.0 - se))
							torso_ry = lerpf(-0.55, 0.0, k3)
							hips_ry = lerpf(-0.12, 0.0, k3)
							arr = Vector3(lerpf(-1.25, -0.26, k3), 0.0, lerpf(0.5, -0.2, k3))
							frr = lerpf(-0.25, -0.88, k3)
							arl = Vector3(lerpf(-0.2, -0.16, k3), 0.0, 0.22)
							frl = lerpf(-0.55, -0.42, k3)
							head_ry += 0.1 * (1.0 - k3)
						arm_rates_r = 30.0
						arm_rates_l = 22.0
					elif var0 == 1:
						# overhead chop
						if p < wu:
							var k4: float = _ease(p / wu)
							arr = Vector3(lerpf(-0.26, -2.65, k4), 0.05, lerpf(-0.2, -0.28, k4))
							frr = lerpf(-0.88, -0.75, k4)
							torso_rx -= 0.16 * k4
							torso_ry = lerpf(torso_ry, 0.28, k4)
							hips_rx -= 0.05 * k4
							arl = Vector3(lerpf(arl.x, -1.1, k4), -0.15, 0.3)
							frl = lerpf(frl, -1.0, k4)
							crouch = -0.02 * k4
						elif p < se:
							var k5: float = _ease_out((p - wu) / (se - wu))
							arr = Vector3(lerpf(-2.65, 0.45, k5), 0.15, lerpf(-0.28, -0.1, k5))
							frr = lerpf(-0.75, -0.08, k5)
							torso_rx += lerpf(-0.16, 0.38, k5)
							torso_ry = lerpf(0.28, -0.3, k5)
							hips_rx += lerpf(-0.05, 0.1, k5)
							arl = Vector3(lerpf(-1.1, -0.25, k5), 0, 0.25)
							frl = lerpf(-1.0, -0.5, k5)
							lunge = 0.15 * k5
							crouch = 0.07 * k5
						else:
							var k6: float = _ease((p - se) / (1.0 - se))
							arr = Vector3(lerpf(0.45, -0.26, k6), 0.05, -0.2)
							frr = lerpf(-0.08, -0.88, k6)
							torso_rx += lerpf(0.22, 0.0, k6)
							torso_ry = lerpf(-0.3, 0.0, k6)
							hips_rx += lerpf(0.1, 0.0, k6)
							arl = Vector3(lerpf(-0.25, -0.16, k6), 0.0, 0.24)
							frl = lerpf(-0.5, -0.42, k6)
						arm_rates_r = 34.0
						arm_rates_l = 22.0
					else:
						# forward thrust
						if p < wu:
							var k7: float = _ease(p / wu)
							arr = Vector3(lerpf(-0.26, -0.85, k7), lerpf(0.12, 0.35, k7), lerpf(-0.2, -0.35, k7))
							frr = lerpf(-0.88, -1.75, k7)
							torso_ry = lerpf(torso_ry, 0.42, k7)
							hips_ry = lerpf(hips_ry, 0.14, k7)
							arl = Vector3(lerpf(arl.x, -0.9, k7), 0.0, 0.35)
							frl = lerpf(frl, -0.8, k7)
							lunge = -0.04 * k7
						elif p < se:
							var k8: float = _ease_out((p - wu) / (se - wu))
							arr = Vector3(lerpf(-0.85, -1.48, k8), lerpf(0.35, -0.25, k8), lerpf(-0.35, 0.12, k8))
							frr = lerpf(-1.75, -0.04, k8)
							torso_ry = lerpf(0.42, -0.4, k8)
							hips_ry = lerpf(0.14, -0.1, k8)
							torso_rx += 0.14 * k8
							arl = Vector3(lerpf(-0.9, -0.3, k8), 0, 0.3)
							frl = lerpf(-0.8, -0.6, k8)
							lunge = 0.2 * k8
							crouch = 0.06 * k8
						else:
							var k9: float = _ease((p - se) / (1.0 - se))
							arr = Vector3(lerpf(-1.48, -0.26, k9), lerpf(-0.25, 0.12, k9), lerpf(0.12, -0.2, k9))
							frr = lerpf(-0.04, -0.88, k9)
							torso_ry = lerpf(-0.4, 0.0, k9)
							torso_rx += lerpf(0.14, 0.0, k9)
							hips_ry = lerpf(-0.1, 0.0, k9)
							lunge = 0.2 * (1.0 - k9)
							crouch = 0.06 * (1.0 - k9)
							arl = Vector3(lerpf(-0.3, -0.16, k9), 0.0, 0.24)
							frl = lerpf(-0.6, -0.42, k9)
						arm_rates_r = 34.0
						arm_rates_l = 22.0
			"cast":
				# raise both hands, then push forward; staff keeps vertical via hand compensation
				if p < 0.3:
					var c1: float = _ease(p / 0.3)
					arr = Vector3(lerpf(arr.x, -2.05, c1), 0.0, lerpf(arr.z, -0.32, c1))
					frr = lerpf(frr, -0.5, c1)
					arl = Vector3(lerpf(arl.x, -1.95, c1), 0.0, lerpf(arl.z, 0.32, c1))
					frl = lerpf(frl, -0.55, c1)
					torso_rx -= 0.1 * c1
					head_rx -= 0.12 * c1
					crouch = 0.03 * c1
				elif p < 0.56:
					var c2: float = _ease_out((p - 0.3) / 0.26)
					arr = Vector3(lerpf(-2.05, -1.45, c2), -0.15, lerpf(-0.32, 0.05, c2))
					frr = lerpf(-0.5, -0.12, c2)
					arl = Vector3(lerpf(-1.95, -1.42, c2), 0.15, lerpf(0.32, -0.05, c2))
					frl = lerpf(-0.55, -0.15, c2)
					torso_rx += lerpf(-0.1, 0.16, c2)
					lunge = 0.08 * c2
					head_rx += 0.08 * c2
				elif p < 0.82:
					var c3: float = _ease((p - 0.56) / 0.26)
					arr = Vector3(-1.45, -0.15, 0.05)
					frr = -0.12
					arl = Vector3(-1.42, 0.15, -0.05)
					frl = -0.15
					torso_rx += 0.16
					lunge = 0.08
				else:
					var c4: float = _ease((p - 0.82) / 0.18)
					arr = Vector3(lerpf(-1.45, -0.26, c4), lerpf(-0.15, 0.12, c4), lerpf(0.05, -0.2, c4))
					frr = lerpf(-0.12, -0.88, c4)
					arl = Vector3(lerpf(-1.42, -0.2, c4), 0.1, lerpf(-0.05, 0.22, c4))
					frl = lerpf(-0.15, -0.5, c4)
					torso_rx += lerpf(0.16, 0.0, c4)
					lunge = 0.08 * (1.0 - c4)
					head_rx += lerpf(0.08, 0.0, c4)
				arm_rates_r = 22.0
				arm_rates_l = 22.0
			"hit":
				var h1: float = _ease(_seg(p, 0.0, 0.3))
				var h2: float = _ease(_seg(p, 0.35, 1.0))
				var amt: float = h1 * (1.0 - h2)
				torso_rx -= 0.34 * amt
				torso_ry += 0.24 * amt * _hit_side
				hips_z += -0.07 * amt
				head_rx -= 0.22 * amt
				head_ry += 0.18 * amt * _hit_side
				arr.x += 0.3 * amt
				arr.z += -0.35 * amt * _hit_side
				arl.x += 0.25 * amt
				arl.z += -0.25 * amt * _hit_side
				crouch += 0.05 * amt
				arm_rates_r = 28.0
				arm_rates_l = 28.0
	# ---------------- apply hips/torso/head
	hips.position = Vector3(sway_x, hips_y0 + bob - crouch, hips_z + lunge)
	hips.rotation = Vector3(hips_rx, hips_ry, hips_rz)
	torso.rotation.x = _blend_angle("torso_x", torso_rx, 14.0, delta)
	torso.rotation.y = _blend_angle("torso_y", torso_ry, 14.0, delta)
	torso.rotation.z = _blend_angle("torso_z", torso_rz, 14.0, delta)
	if head:
		head.rotation.x = _blend_angle("head_x", head_rx, 11.0, delta)
		head.rotation.y = _blend_angle("head_y", head_ry, 9.0, delta)
		head.rotation.z = _blend_angle("head_z", head_rz, 9.0, delta)
	# ---------------- arms
	_set_rot(arm_l, "arm_l", arl, arm_rates_l, delta)
	_set_rot(arm_r, "arm_r", arr, arm_rates_r, delta)
	_pose["fore_l"] = _blend_angle("fore_l", frl, 18.0, delta)
	_pose["fore_r"] = _blend_angle("fore_r", frr, 18.0, delta)
	if fore_l:
		fore_l.rotation = Vector3(float(_pose["fore_l"]), 0.0, 0.0)
	if fore_r:
		fore_r.rotation = Vector3(float(_pose["fore_r"]), 0.0, 0.0)
	# hand compensation so staff / wand / bow stay upright
	var torso_total_x: float = torso.rotation.x
	# shield stays upright & facing forward regardless of the arm pose
	if rig.has("offhand"):
		var off: Node3D = rig["offhand"]
		off.rotation = Vector3(PI * 0.5 - (torso_total_x + arm_l.rotation.x + fore_l.rotation.x) + 0.06, -0.07, -(torso.rotation.z + arm_l.rotation.z * 0.6))
	if hand_r and (weapon_type == "staff" or weapon_type == "wand") and not (p >= 0.0 and act == "attack"):
		hand_r.rotation = Vector3(-(torso_total_x + arm_r.rotation.x + fore_r.rotation.x), 0.0, 0.0)
	elif hand_r:
		hand_r.rotation = Vector3(0.0, 0.0, 0.0)
	if hand_l and (weapon_type == "bow" or weapon_type == "crossbow"):
		hand_l.rotation = Vector3(-(torso_total_x + arm_l.rotation.x + fore_l.rotation.x) * 0.92, 0.0, 0.0)
	elif hand_l:
		hand_l.rotation = Vector3(0.0, 0.0, 0.0)
	# ---------------- legs: analytic IK, feet stay planted
	if p >= 0.0 and act == "attack" and action_style != "bow" and action_variant == 2:
		_step_offset = 0.0
	var stride_l: float = stride
	var stride_r: float = stride
	var pl: float = phase
	var pr: float = phase + PI
	var fl_l := 0.0
	var fl_r := 0.0
	var fp_l := 0.0
	var fp_r := 0.0
	for info in [[leg_l, shin_l, foot_l, -1.0, pl], [leg_r, shin_r, foot_r, 1.0, pr]]:
		var leg: Node3D = info[0]
		var shin: Node3D = info[1]
		var foot: Node3D = info[2]
		var side: float = info[3]
		var ph: float = info[4]
		var c: float = fposmod(ph, TAU) / TAU
		var z_off := 0.0
		var lift := 0.0
		var pitch := 0.0
		if c < 0.5:
			var u: float = c / 0.5
			z_off = lerpf(stride, -stride, u)
			lift = 0.0
			pitch = 0.0
		else:
			var u2: float = (c - 0.5) / 0.5
			var s2: float = 0.5 - 0.5 * cos(u2 * PI)
			z_off = lerpf(-stride, stride, s2)
			lift = sin(u2 * PI) * lift_h
			pitch = -0.3 * sin(u2 * PI)
		_solve_leg(leg, shin, foot, side, hips.position.y, hip_x, hip_dy, z_off, lift, pitch, hips_rx, 0.02 if not two_hand else 0.04)
	# tiny stance spread for idle stability
	leg_l.rotation.z = -0.03
	leg_r.rotation.z = 0.03
	# ---------------- secondary motion
	if rig.has("cape"):
		var cape: Node3D = rig["cape"]
		var target: float = -0.06 - 0.3 * mv + sin(phase * 2.0 + 0.5) * 0.045 * mv + 0.03 * sin(t * 1.1 + 0.3)
		if p >= 0.0 and act == "attack":
			target -= 0.3 * sin(p * PI)
		cape.rotation.x = _spring("cape_x", target + hunch * 0.2, 34.0, 5.5, delta)
		cape.rotation.z = _spring("cape_z", -0.06 * mv * sin(phase) + sway * 0.02, 22.0, 4.5, delta)
	if rig.has("hair_tail"):
		var tail: Node3D = rig["hair_tail"]
		var tt: float = 0.12 + 0.3 * mv + 0.05 * sin(phase * 2.0) * mv + 0.03 * sin(t * 1.4)
		if p >= 0.0 and act == "attack":
			tt += 0.25 * sin(p * PI)
		tail.rotation.x = _spring("tail_x", tt, 40.0, 6.0, delta)
		tail.rotation.z = _spring("tail_z", -0.12 * mv * sin(phase) + sin(t * 0.8) * 0.06, 26.0, 5.0, delta)


func _blend_angle(key: String, target: float, rate: float, delta: float) -> float:
	var cur: float = float(_pose.get(key, target))
	var nv: float = lerpf(cur, target, 1.0 - exp(-rate * delta))
	_pose[key] = nv
	return nv


func _update_humanoid_dead(delta: float) -> void:
	dead_t += delta
	var hips: Node3D = rig.get("hips")
	var torso: Node3D = rig.get("torso")
	var head: Node3D = rig.get("head")
	var arm_l: Node3D = rig.get("arm_l")
	var arm_r: Node3D = rig.get("arm_r")
	var fore_l: Node3D = rig.get("fore_l")
	var fore_r: Node3D = rig.get("fore_r")
	if hips == null or torso == null:
		return
	var hips_y0: float = float(base.get("hips_y", 0.985))
	var hip_x: float = float(base.get("hip_x", 0.092))
	var hip_dy: float = float(base.get("hip_dy", -0.035))
	var k1: float = _ease(clampf(dead_t / 0.32, 0.0, 1.0))       # knees buckle
	var t2: float = dead_t - 0.26
	var k2: float = 0.0
	if t2 > 0.0:
		# fall with a small bounce (overshoot then settle)
		var u: float = clampf(t2 / 0.5, 0.0, 1.0)
		k2 = 1.0 - (1.0 - u) * (1.0 - u) * (1.0 - u)
		var over: float = exp(-t2 * 7.0) * sin(minf(t2, 1.2) * 14.0) * 0.08
		k2 = clampf(k2 + over, 0.0, 1.08)
	# body sinks as the knees fold, then the whole model pivots backwards onto the ground
	hips.position.y = hips_y0 - 0.4 * k1 * (1.0 - k2) - 0.04 * k2
	hips.position.z = 0.0
	hips.rotation = Vector3(0.06 + 0.4 * k1 * (1.0 - k2), 0.0, 0.05 * k1 * (1.0 - k2))
	torso.rotation.x = 0.35 * k1 * (1.0 - k2) + 0.12 * k2
	if head:
		head.rotation.x = -0.25 * k1 + 0.3 * k2
		head.rotation.y = 0.35 * k2 * _hit_side
	for info in [[arm_l, "l"], [arm_r, "r"]]:
		var arm: Node3D = info[0]
		if arm == null:
			continue
		var s: float = -1.0 if str(info[1]) == "l" else 1.0
		arm.rotation.x = lerpf(arm.rotation.x, -0.25 - 0.5 * k2, 0.18)
		arm.rotation.z = lerpf(arm.rotation.z, s * (0.15 + 0.75 * k2), 0.18)
		arm.rotation.y = 0.0
	if fore_l:
		fore_l.rotation.x = lerpf(fore_l.rotation.x, -0.35 + 0.3 * k2, 0.18)
	if fore_r:
		fore_r.rotation.x = lerpf(fore_r.rotation.x, -0.5 + 0.35 * k2, 0.18)
	# legs fold under, then relax flat
	var leg_l: Node3D = rig.get("leg_l")
	var leg_r: Node3D = rig.get("leg_r")
	var shin_l: Node3D = rig.get("shin_l")
	var shin_r: Node3D = rig.get("shin_r")
	var foot_l: Node3D = rig.get("foot_l")
	var foot_r: Node3D = rig.get("foot_r")
	var fold: float = (0.9 + 0.8 * k2) * k1
	if leg_l and shin_l:
		leg_l.rotation.x = -fold * 0.55
		shin_l.rotation.x = fold * 0.95
		leg_l.rotation.z = -0.08
		if foot_l:
			foot_l.rotation.x = -0.2 * k1
	if leg_r and shin_r:
		leg_r.rotation.x = -fold * 0.5 + 0.06
		shin_r.rotation.x = fold * 0.9
		leg_r.rotation.z = 0.1
		if foot_r:
			foot_r.rotation.x = -0.2 * k1
	# fall direction: rotate the whole model backwards around the feet
	rotation.x = -PI * 0.5 * clampf(k2, 0.0, 1.0) + 0.02 * sin(dead_t * 3.0) * exp(-dead_t * 2.0)
	position.y = 0.12 * clampf(k2, 0.0, 1.0)
	position.z = 0.0 - 0.05 * k2 * _hit_side
	_move_secondary_dead(delta)


func _move_secondary_dead(delta: float) -> void:
	if rig.has("hair_tail"):
		(rig["hair_tail"] as Node3D).rotation.x = lerpf((rig["hair_tail"] as Node3D).rotation.x, 0.6, 0.1)
	if rig.has("cape"):
		(rig["cape"] as Node3D).rotation.x = lerpf((rig["cape"] as Node3D).rotation.x, 0.15, 0.1)


# ===========================================================================
# MESH MERGING (one MultiSurface-friendly MeshInstance per material per joint)
# ===========================================================================
func merge_child_meshes() -> void:
	_merge_branch(self)
	for k in rig.keys():
		var n = rig[k]
		if n is Node3D:
			_merge_branch(n)


func _merge_branch(parent: Node3D) -> void:
	# group all MeshInstance3D children (and their mesh descendants) by material
	var groups: Dictionary = {}
	var tops: Array = []
	for ch in parent.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh != null and (ch as MeshInstance3D).material_override != null:
			tops.append(ch)
			_collect_mi(ch, (ch as MeshInstance3D).transform, groups)
	if groups.is_empty():
		return
	var merged_any := false
	for mat_id in groups.keys():
		var g: Dictionary = groups[mat_id]
		var items: Array = g["items"]
		var mat: Material = g["mat"]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ok := true
		for it in items:
			var mi: MeshInstance3D = it["mi"]
			var xf: Transform3D = it["xf"]
			var mesh: Mesh = mi.mesh
			if mesh == null:
				continue
			for s in mesh.get_surface_count():
				# append_from needs compatible formats; all our meshes carry vertex/normal/tangent/uv/index
				st.append_from(mesh, s, xf)
		if not ok:
			continue
		var arr_mesh: ArrayMesh = st.commit()
		if arr_mesh == null or arr_mesh.get_surface_count() == 0:
			continue
		var out := MeshInstance3D.new()
		out.name = "mg_" + str(mat.get_instance_id())
		out.mesh = arr_mesh
		out.material_override = mat
		out.transform = Transform3D.IDENTITY
		parent.add_child(out)
		merged_any = true
	if merged_any:
		for t in tops:
			parent.remove_child(t)
			t.free()


func _collect_mi(node: Node3D, base_xf: Transform3D, groups: Dictionary) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null and (node as MeshInstance3D).material_override != null and not node.has_meta("no_merge"):
		var mat: Material = (node as MeshInstance3D).material_override
		var key: int = mat.get_instance_id()
		if not groups.has(key):
			groups[key] = {"mat": mat, "items": []}
		groups[key]["items"].append({"mi": node, "xf": base_xf})
	for ch in node.get_children():
		if ch is Node3D:
			_collect_mi(ch, base_xf * (ch as Node3D).transform, groups)


# ===========================================================================
# CREATURE ANIMATIONS v2 (IK legs for quad/spider, flap/bank for birds, undulating worm)
# ===========================================================================
func _anim_spider(_delta: float) -> void:
	var body: Node3D = rig.get("body")
	if body == null:
		return
	var p := _action_progress()
	var lunge := 0.0
	if p >= 0.0 and action == "attack":
		lunge = sin(p * PI) * 0.5
	body.position = Vector3(0.0, float(base.get("body_y", 0.84)) + sin(t * 1.5) * 0.012 + sin(phase * 2.0) * 0.02 * move_amp, lunge)
	body.rotation = Vector3(0.045 * move_amp + sin(t * 1.5) * 0.01 + sin(p * PI) * 0.2 * (1.0 if p >= 0.0 and action == "attack" else 0.0), 0.0, sin(phase) * 0.035 * move_amp)
	var stride: float = float(base.get("stride", 0.2)) * move_amp
	var lift_h: float = float(base.get("lift", 0.11)) * move_amp
	var gy: float = -body.position.y
	for leg0 in extra.get("legs", []):
		var leg: Dictionary = leg0
		var upper: Node3D = leg["upper"]
		var lower: Node3D = leg["lower"]
		var side: float = float(leg.get("side", 1.0))
		var k: int = int(leg.get("k", 0))
		var rest: Vector3 = leg["rest"]
		var ph: float = phase + float(k) * 1.55 + (PI if side > 0.0 else 0.0)
		var z_stride: float = stride * cos(ph)
		var lift: float = maxf(0.0, -sin(ph)) * lift_h
		var target := Vector3(rest.x - body.position.x, gy + 0.012 + lift, rest.z - body.position.z + z_stride)
		var dx: float = target.x - upper.position.x
		var dy: float = target.y - upper.position.y
		var dz: float = target.z - upper.position.z
		var l1: float = float(leg["L1"])
		var l2: float = float(leg["L2"])
		var r: float = sqrt(dx * dx + dz * dz)
		var h: float = -dy
		var d: float = clampf(sqrt(r * r + h * h), 0.06, l1 + l2 - 0.006)
		var beta: float = acos(clampf((d * d - l1 * l1 - l2 * l2) / (2.0 * l1 * l2), -1.0, 1.0))
		var gamma: float = atan2(l2 * sin(beta), l1 + l2 * cos(beta))
		var alpha: float = atan2(r, maxf(h, 0.001)) + gamma
		var psi: float = atan2(-dz * side, dx * side)
		upper.rotation = Vector3(0.0, psi, side * alpha)
		lower.rotation = Vector3(0.0, 0.0, -side * beta)


func _anim_quad(_delta: float) -> void:
	var body: Node3D = rig.get("body")
	if body == null:
		return
	var p := _action_progress()
	var attacking: bool = p >= 0.0 and action == "attack"
	var lunge := 0.0
	var rear := 0.0
	if attacking:
		lunge = sin(p * PI) * 0.32
		rear = sin(p * PI) * 0.12
	body.position = Vector3(0.0, float(base.get("body_y", 0.64)) + sin(t * 2.0) * 0.01 + sin(phase * 2.0) * 0.018 * move_amp + rear, lunge)
	body.rotation = Vector3(sin(phase * 2.0) * 0.025 * move_amp - rear * 0.6 + (sin(p * PI) * 0.16 if attacking else 0.0), 0.0, sin(phase) * 0.025 * move_amp)
	var stride: float = 0.2 * move_amp
	var lift_h: float = 0.08 * move_amp
	var gy: float = -body.position.y
	var ankle: float = float(base.get("ankle", 0.055))
	for leg0 in extra.get("legs", []):
		var leg: Dictionary = leg0
		var upper: Node3D = leg["upper"]
		var lower: Node3D = leg["lower"]
		var side: float = float(leg.get("side", 1.0))
		var front: float = float(leg.get("front", 1.0))
		var root: Vector3 = leg["root"]
		var ph: float = phase + (0.0 if side > 0.0 else PI) + (PI if front > 0.0 else 0.0)
		var z_off: float = stride * cos(ph)
		var lift: float = maxf(0.0, -sin(ph)) * lift_h
		var target := Vector3(root.x, gy + ankle + 0.02 + lift, root.z + 0.02 - body.position.z + z_off)
		var dy: float = target.y - upper.position.y
		var dz: float = target.z - upper.position.z
		var l1: float = float(base.get("leg_l1", 0.2))
		var l2: float = float(base.get("leg_l2", 0.22))
		var d: float = clampf(sqrt(dy * dy + dz * dz), 0.05, l1 + l2 - 0.004)
		var beta: float = acos(clampf((d * d - l1 * l1 - l2 * l2) / (2.0 * l1 * l2), -1.0, 1.0))
		var gamma: float = atan2(l2 * sin(beta), l1 + l2 * cos(beta))
		var phi: float = atan2(dz, -dy)
		var alpha: float = phi + gamma
		upper.rotation = Vector3(-alpha, 0.0, 0.0)
		lower.rotation = Vector3(beta, 0.0, 0.0)
	if rig.has("head"):
		var head: Node3D = rig["head"]
		head.rotation.x = sin(t * 1.6) * 0.05 + (0.25 * sin(p * PI) if attacking else 0.0)
		head.rotation.y = sin(t * 0.8 + 0.5) * 0.12 * (1.0 - move_amp * 0.5)
	if rig.has("tail"):
		var tail: Node3D = rig["tail"]
		tail.rotation = Vector3(sin(t * 2.4) * 0.08, sin(t * 3.0 + phase) * 0.32, 0.0)


func _anim_worm(_delta: float) -> void:
	var segs: Array = extra.get("segments", [])
	var n: int = segs.size()
	if n == 0:
		return
	var p := _action_progress()
	var lunge := 0.0
	var rear := 0.0
	if p >= 0.0 and action == "attack":
		if p < 0.35:
			rear = sin(p / 0.35 * PI) * 0.42
		else:
			lunge = sin((p - 0.35) / 0.65 * PI) * 0.65
	var pts: Array = []
	for i in n:
		var f: float = float(i) / float(maxi(1, n - 1))
		var z: float = lerpf(-1.05, 1.0, f) + lunge * f
		var x: float = sin(t * 3.0 - f * 4.3) * 0.23 * (0.32 + 0.68 * move_amp) + sin(t * 1.2 - f * 2.0) * 0.045
		var y: float = 0.24 + sin(t * 3.0 - f * 4.3 + 1.1) * 0.055 * (0.45 + move_amp) + f * 0.22 + rear * f * 0.55
		pts.append(Vector3(x, y, z))
	for i in n:
		var seg: Node3D = segs[i]
		seg.position = pts[i]
		var prev: Vector3 = pts[maxi(0, i - 1)]
		var nxt: Vector3 = pts[mini(n - 1, i + 1)]
		var dirv: Vector3 = nxt - prev
		seg.rotation.y = atan2(dirv.x, dirv.z)
		seg.rotation.x = -atan2(dirv.y, Vector2(dirv.x, dirv.z).length())
		seg.rotation.z = sin(t * 2.2 - float(i) * 0.6) * 0.12


func _anim_bird(_delta: float) -> void:
	var body: Node3D = rig.get("body")
	if body == null:
		return
	var p := _action_progress()
	var dive := 0.0
	if p >= 0.0 and action == "attack":
		dive = sin(p * PI)
	var flap_speed: float = 9.6 * (0.58 + 0.55 * move_amp)
	var flap: float = sin(t * flap_speed) * (0.5 - 0.1 * move_amp)
	body.position = Vector3(0.0, float(base.get("body_y", 2.02)) + sin(t * 1.7) * 0.08 + sin(phase * 0.6) * 0.035 * move_amp, dive * 0.45)
	body.rotation = Vector3(0.18 * move_amp + dive * 0.6, 0.0, sin(t * 0.9) * 0.05 + sin(phase * 0.5) * 0.06 * move_amp)
	if rig.has("wing_l"):
		(rig["wing_l"] as Node3D).rotation = Vector3(0.0, 0.0, -(0.12 + flap))
	if rig.has("wing_r"):
		(rig["wing_r"] as Node3D).rotation = Vector3(0.0, 0.0, 0.12 + flap)
	if rig.has("head"):
		var head: Node3D = rig["head"]
		head.rotation.x = -0.12 * move_amp - dive * 0.2 + sin(t * 1.3) * 0.04
		head.rotation.y = sin(t * 0.7) * 0.1
	if rig.has("tail"):
		var tail: Node3D = rig["tail"]
		tail.rotation = Vector3(sin(t * flap_speed + 0.7) * 0.08, sin(t * 2.2 + phase) * 0.15, 0.0)
