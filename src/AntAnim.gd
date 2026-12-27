extends RefCounted
class_name AntAnim

const STATE_NAMES: Array[String] = ["idle", "walk", "bite", "carry", "die", "climb"]
const SIDES: Array[String] = ["L", "R"]
const BONE_NAMES: Array[String] = [
	"Root",
	"Thorax",
	"Head",
	"Abdomen_1",
	"Abdomen_2",
	"Antenna_L",
	"Antenna_R",
	"Leg_1_La", "Leg_1_Lb", "Leg_1_Lc",
	"Leg_1_Ra", "Leg_1_Rb", "Leg_1_Rc",
	"Leg_2_La", "Leg_2_Lb", "Leg_2_Lc",
	"Leg_2_Ra", "Leg_2_Rb", "Leg_2_Rc",
	"Leg_3_La", "Leg_3_Lb", "Leg_3_Lc",
	"Leg_3_Ra", "Leg_3_Rb", "Leg_3_Rc"
]

const PITCH_AXIS: Vector3 = Vector3.RIGHT
const ROLL_AXIS: Vector3 = Vector3.FORWARD
const STATE_TAU: float = 0.18
const BITE_TAU: float = 0.12
const BITE_DURATION: float = 0.22
const BITE_PEAK_TIME: float = BITE_DURATION * 0.4
const DIE_ROOT_ROLL: float = 0.55

var _bone_indices: Dictionary = {}
var _cached_skeleton: Skeleton3D = null
var _weights: Dictionary = {}
var _targets: Dictionary = {}
var _bite_age: float = BITE_DURATION


func _init() -> void:
	for state: String in STATE_NAMES:
		_weights[state] = 0.0
		_targets[state] = 0.0


func bite() -> void:
	_bite_age = 0.0


func update(dt: float, want: String, speed01: float, climbing: float, carrying: float, dying: float) -> void:
	var step: float = maxf(dt, 0.0)
	var requested: String = want.to_lower()

	_targets["climb"] = clampf(climbing, 0.0, 1.0)
	_targets["die"] = clampf(dying, 0.0, 1.0)
	_targets["carry"] = clampf(carrying, 0.0, 1.0)
	_targets["idle"] = 0.0
	_targets["walk"] = 0.0

	# Locomotion remains speed-led even when want names an Idle/Walk clip.
	var base_state: String = "walk" if speed01 > 0.05 else "idle"
	if requested == "idle" or requested == "walk":
		base_state = "walk" if speed01 > 0.05 else "idle"
	_targets[base_state] = 1.0

	_bite_age = minf(_bite_age + step, BITE_DURATION)
	var bite_target: float = 0.0
	if _bite_age < BITE_DURATION:
		if _bite_age < BITE_PEAK_TIME:
			bite_target = _bite_age / BITE_PEAK_TIME
		else:
			var fall: float = (_bite_age - BITE_PEAK_TIME) / (BITE_DURATION - BITE_PEAK_TIME)
			bite_target = 1.0 - fall
	_targets["bite"] = clampf(bite_target, 0.0, 1.0)

	for state: String in STATE_NAMES:
		var weight: float = float(_weights.get(state, 0.0))
		var target: float = float(_targets.get(state, 0.0))
		var tau: float = BITE_TAU if state == "bite" else STATE_TAU
		var blend: float = 1.0 - exp(-step / tau)
		if state == "die" and target == 0.0:
			_weights[state] = 0.0
		else:
			_weights[state] = lerpf(weight, target, blend)


func apply(skel: Skeleton3D, head_pitch_extra: float) -> void:
	if skel == null:
		return
	if skel != _cached_skeleton:
		_build_bone_cache(skel)

	var bite_w: float = _weight("bite")
	var carry_w: float = _weight("carry")
	var die_w: float = _weight("die")
	var climb_w: float = _weight("climb")

	var head_angle: float = head_pitch_extra
	head_angle -= 0.45 * bite_w
	head_angle += 0.32 * carry_w
	head_angle -= 0.40 * die_w
	head_angle += 0.20 * climb_w
	_rotate(skel, "Head", Quaternion(PITCH_AXIS, head_angle))

	var antenna_angle: float = 0.50 * bite_w
	antenna_angle += 0.30 * carry_w
	antenna_angle -= 0.60 * die_w
	antenna_angle += 0.30 * climb_w
	var antenna_q: Quaternion = Quaternion(PITCH_AXIS, antenna_angle)
	_rotate(skel, "Antenna_L", antenna_q)
	_rotate(skel, "Antenna_R", antenna_q)

	_rotate(skel, "Thorax", Quaternion(PITCH_AXIS, 0.30 * climb_w))
	_rotate(skel, "Abdomen_1", Quaternion(PITCH_AXIS, 0.32 * carry_w - 0.50 * die_w))
	_rotate(skel, "Abdomen_2", Quaternion(PITCH_AXIS, -0.35 * die_w))

	var root_offset: Quaternion = Quaternion(PITCH_AXIS, -0.08 * bite_w)
	root_offset = root_offset * Quaternion(ROLL_AXIS, DIE_ROOT_ROLL * die_w)
	_rotate(skel, "Root", root_offset)

class_name AntAnim

const STATE_NAMES: Array[String] = ["idle", "walk", "bite", "carry", "die", "climb"]
const SIDES: Array[String] = ["L", "R"]
const BONE_NAMES: Array[String] = [
	"Root",
	"Thorax",
	"Head",
	"Abdomen_1",
	"Abdomen_2",
	"Antenna_L",
	"Antenna_R",
	"Leg_1_La", "Leg_1_Lb", "Leg_1_Lc",
	"Leg_1_Ra", "Leg_1_Rb", "Leg_1_Rc",
	"Leg_2_La", "Leg_2_Lb", "Leg_2_Lc",
	"Leg_2_Ra", "Leg_2_Rb", "Leg_2_Rc",
	"Leg_3_La", "Leg_3_Lb", "Leg_3_Lc",
	"Leg_3_Ra", "Leg_3_Rb", "Leg_3_Rc"
]

const PITCH_AXIS: Vector3 = Vector3.RIGHT
const ROLL_AXIS: Vector3 = Vector3.FORWARD
const STATE_TAU: float = 0.18
const BITE_TAU: float = 0.12
const BITE_DURATION: float = 0.22
const BITE_PEAK_TIME: float = BITE_DURATION * 0.4
const DIE_ROOT_ROLL: float = 0.55

var _bone_indices: Dictionary = {}
var _cached_skeleton: Skeleton3D = null
var _weights: Dictionary = {}
var _targets: Dictionary = {}
var _bite_age: float = BITE_DURATION


func _init() -> void:
	for state: String in STATE_NAMES:
		_weights[state] = 0.0
		_targets[state] = 0.0


func bite() -> void:
	_bite_age = 0.0


func update(dt: float, want: String, speed01: float, climbing: float, carrying: float, dying: float) -> void:
	var step: float = maxf(dt, 0.0)
	var requested: String = want.to_lower()

	_targets["climb"] = clampf(climbing, 0.0, 1.0)
	_targets["die"] = clampf(dying, 0.0, 1.0)
	_targets["carry"] = clampf(carrying, 0.0, 1.0)
	_targets["idle"] = 0.0
	_targets["walk"] = 0.0

	# Locomotion remains speed-led even when want names an Idle/Walk clip.
	var base_state: String = "walk" if speed01 > 0.05 else "idle"
	if requested == "idle" or requested == "walk":
		base_state = "walk" if speed01 > 0.05 else "idle"
	_targets[base_state] = 1.0

	_bite_age = minf(_bite_age + step, BITE_DURATION)
	var bite_target: float = 0.0
	if _bite_age < BITE_DURATION:
		if _bite_age < BITE_PEAK_TIME:
			bite_target = _bite_age / BITE_PEAK_TIME
		else:
			var fall: float = (_bite_age - BITE_PEAK_TIME) / (BITE_DURATION - BITE_PEAK_TIME)
			bite_target = 1.0 - fall
	_targets["bite"] = clampf(bite_target, 0.0, 1.0)

	for state: String in STATE_NAMES:
		var weight: float = float(_weights.get(state, 0.0))
		var target: float = float(_targets.get(state, 0.0))
		var tau: float = BITE_TAU if state == "bite" else STATE_TAU
		var blend: float = 1.0 - exp(-step / tau)
		if state == "die" and target == 0.0:
			_weights[state] = 0.0
		else:
			_weights[state] = lerpf(weight, target, blend)


func apply(skel: Skeleton3D, head_pitch_extra: float) -> void:
	if skel == null:
		return
	if skel != _cached_skeleton:
		_build_bone_cache(skel)

	var bite_w: float = _weight("bite")
	var carry_w: float = _weight("carry")
	var die_w: float = _weight("die")
	var climb_w: float = _weight("climb")

	var head_angle: float = head_pitch_extra
	head_angle -= 0.45 * bite_w
	head_angle += 0.32 * carry_w
	head_angle -= 0.40 * die_w
	head_angle += 0.20 * climb_w
	_rotate(skel, "Head", Quaternion(PITCH_AXIS, head_angle))

	var antenna_angle: float = 0.50 * bite_w
	antenna_angle += 0.30 * carry_w
	antenna_angle -= 0.60 * die_w
	antenna_angle += 0.30 * climb_w
	var antenna_q: Quaternion = Quaternion(PITCH_AXIS, antenna_angle)
	_rotate(skel, "Antenna_L", antenna_q)
	_rotate(skel, "Antenna_R", antenna_q)

	_rotate(skel, "Thorax", Quaternion(PITCH_AXIS, 0.30 * climb_w))
	_rotate(skel, "Abdomen_1", Quaternion(PITCH_AXIS, 0.32 * carry_w - 0.50 * die_w))
	_rotate(skel, "Abdomen_2", Quaternion(PITCH_AXIS, -0.35 * die_w))

	var root_offset: Quaternion = Quaternion(PITCH_AXIS, -0.08 * bite_w)
	root_offset = root_offset * Quaternion(ROLL_AXIS, DIE_ROOT_ROLL * die_w)
	_rotate(skel, "Root", root_offset)

	var brace_q: Quaternion = Quaternion(PITCH_AXIS, 0.25 * bite_w)
	_rotate(skel, "Leg_1_La", brace_q * Quaternion(PITCH_AXIS, -0.12 * carry_w))
	_rotate(skel, "Leg_1_Ra", brace_q * Quaternion(PITCH_AXIS, 0.12 * carry_w))

	for leg: int in range(1, 4):
		for side: String in SIDES:
			var inward: float = -1.0 if side == "L" else 1.0
			var curl: float = 0.90 * die_w
			if leg == 3:
				curl += 0.50 * climb_w
			elif leg == 2:
				curl += 0.18 * climb_w
			else:
				curl -= 0.55 * climb_w
			var bone_name: String = _leg_bone(leg, side, "b")
			_rotate(skel, bone_name, Quaternion(PITCH_AXIS, inward * curl))

func swing_scale() -> float:
	var carry_w: float = _weight("carry")
	var climb_w: float = _weight("climb")
	return maxf(0.0, 1.0 - 0.30 * carry_w + 0.18 * climb_w)


func root_roll() -> float:
	return DIE_ROOT_ROLL * _weight("die")


func _build_bone_cache(skel: Skeleton3D) -> void:
	_bone_indices.clear()
	_cached_skeleton = skel
	for bone_name: String in BONE_NAMES:
		var index: int = skel.find_bone(bone_name)
		_bone_indices[bone_name] = index


func _weight(state: String) -> float:
	return float(_weights.get(state, 0.0))


func _leg_bone(leg: int, side: String, segment: String) -> String:
	return "Leg_%d_%s%s" % [leg, side, segment]


func _rotate(skel: Skeleton3D, bone_name: String, offset: Quaternion) -> void:
	if skel == null:
		return
	var index: int = int(_bone_indices.get(bone_name, -1))
	if index == -1:
		return
	var current: Quaternion = skel.get_bone_pose_rotation(index)
	skel.set_bone_pose_rotation(index, current * offset)
