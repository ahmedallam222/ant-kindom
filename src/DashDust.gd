extends Node3D
class_name DashDust

const COUNT = 40
const LIFE = 0.42
const RNG_SEED = 0xD45D

var _multimesh: MultiMesh
var _instance: MultiMeshInstance3D
var _rng := RandomNumberGenerator.new()
# Ages stay in float64 so the LIFE sentinel compares exactly with the float64 constant.
var _ages := PackedFloat64Array()
var _positions := PackedVector3Array()
var _scales := PackedFloat32Array()
var _velocities := PackedVector3Array()
var _next := 0
var _visible := 0
var _cooldown := 0.0
var _last_at := Vector3.ZERO
var _has_last := false


func setup() -> void:
	if _multimesh != null:
		return

	_ages.resize(COUNT)
	_positions.resize(COUNT)
	_velocities.resize(COUNT)
	_scales.resize(COUNT)

	_multimesh = MultiMesh.new()

	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.orientation = QuadMesh.FACE_Z

	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.78, 0.66, 0.47, 1.0)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_receive_shadows = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true

	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.8),
		Color(1.0, 1.0, 1.0, 0.0)
	])

	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	material.albedo_texture = texture

	quad.material = material

	# Every one of these assignments rebuilds the instance buffers, so instance_count
	# has to come last or everything written before it is silently discarded.
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_colors = true
	_multimesh.mesh = quad
	_multimesh.instance_count = COUNT

	_instance = MultiMeshInstance3D.new()
	_instance.multimesh = _multimesh
	_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_instance)

	_rng.seed = RNG_SEED
	reset()


func step(dt: float, at: Vector3, speed: float, grounded: bool) -> void:
	if _multimesh == null:
		return

	var move_dir: Vector3 = Vector3.ZERO
	if _has_last:
		var delta: Vector3 = at - _last_at
		delta.y = 0.0
		if delta.length() > 0.0001:
			move_dir = delta.normalized()
	_last_at = at
	_has_last = true

	_cooldown = maxf(0.0, _cooldown - dt)

	for i in range(COUNT):
		var age := _ages[i]
		if age >= LIFE:
			continue

		age = minf(age + dt, LIFE)
		_ages[i] = age
		if age < LIFE:
			_positions[i] += _velocities[i] * dt

	if grounded and speed > 0.35 and _cooldown <= 0.0:
		for puff in range(2):
			var index := _next
			_next = (_next + 1) % COUNT

			var side: Vector3 = Vector3(-move_dir.z, 0.0, move_dir.x)

			_ages[index] = 0.0
			_scales[index] = _rng.randf_range(0.75, 1.25)

			if move_dir == Vector3.ZERO:
				var angle := _rng.randf_range(0.0, TAU)
				var direction := Vector3(cos(angle), 0.0, sin(angle))
				_positions[index] = at + direction * _rng.randf_range(0.02, 0.10) + Vector3.UP * _rng.randf_range(0.02, 0.05)
				_velocities[index] = direction * _rng.randf_range(0.05, 0.12) + Vector3.UP * _rng.randf_range(0.08, 0.18)
			else:
				_positions[index] = _last_at + side * _rng.randf_range(-0.10, 0.10) - move_dir * _rng.randf_range(0.02, 0.10) + Vector3.UP * _rng.randf_range(0.02, 0.05)
				_velocities[index] = -move_dir * _rng.randf_range(0.05, 0.15) + side * _rng.randf_range(-0.05, 0.05) + Vector3.UP * _rng.randf_range(0.08, 0.18)

		_cooldown = maxf(0.04, 0.16 / maxf(speed, 0.35))

	_visible = 0
	for i in range(COUNT):
		var age := _ages[i]
		if age < LIFE:
			var phase := age / LIFE
			var puff_scale := lerpf(0.15, 0.40, phase) * _scales[i]
			var basis := Basis.from_scale(Vector3.ONE * puff_scale)
			_multimesh.set_instance_transform(
				i,
				Transform3D(basis, _positions[i])
			)
			_multimesh.set_instance_color(
				i,
				Color(1.0, 1.0, 1.0, 0.50 * (1.0 - phase * 0.9))
			)
			_visible = i + 1
		else:
			_multimesh.set_instance_transform(
				i,
				Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
			)
			_multimesh.set_instance_color(i, Color(1.0, 1.0, 1.0, 0.0))

	_multimesh.visible_instance_count = _visible


func active_count() -> int:
	if _multimesh == null:
		return 0

	var count := 0
	for i in range(COUNT):
		if _ages[i] < LIFE:
			count += 1
	return count


func reset() -> void:
	_next = 0
	_visible = 0
	_cooldown = 0.0
	_has_last = false
	_rng.seed = RNG_SEED

	var hidden_transform := Transform3D(
		Basis.from_scale(Vector3.ZERO),
		Vector3.ZERO
	)
	var hidden_color := Color(1.0, 1.0, 1.0, 0.0)

	for i in range(COUNT):
		_ages[i] = LIFE
		_positions[i] = Vector3.ZERO
		_scales[i] = 1.0
		_velocities[i] = Vector3.ZERO
		if _multimesh != null:
			_multimesh.set_instance_transform(i, hidden_transform)
			_multimesh.set_instance_color(i, hidden_color)

	if _multimesh != null:
		_multimesh.visible_instance_count = 0
