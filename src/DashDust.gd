extends Node3D

const COUNT := 16
const LIFE := 0.4
const _SEED := 0x44a5d057

var _view: MultiMeshInstance3D
var _mm: MultiMesh
var _ages := PackedFloat32Array()
var _positions := PackedVector3Array()
var _velocities := PackedVector3Array()
var _rng := RandomNumberGenerator.new()
var _cooldown := 0.0
var _cursor := 0
var _active := 0

## Create the flat dust quad instances and reset the pool.
func setup() -> void:
	if _view != null:
		return
	_ages.resize(COUNT)
	_positions.resize(COUNT)
	_velocities.resize(COUNT)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.72, 0.62, 0.48, 1.0)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	quad.material = material
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = quad
	_mm.instance_count = COUNT
	_view = MultiMeshInstance3D.new()
	_view.multimesh = _mm
	_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_view)
	reset()

## Advance and spawn dust. Positions are in this node's local space.
func step(dt: float, at: Vector3, speed: float, grounded: bool) -> void:
	if _mm == null:
		return
	_cooldown = maxf(0.0, _cooldown - dt)
	_active = 0
	for i in range(COUNT):
		if _ages[i] >= LIFE:
			_mm.set_instance_color(i, Color(1, 1, 1, 0.0))
			continue
		_ages[i] += dt
		if _ages[i] >= LIFE:
			_ages[i] = LIFE
			_mm.set_instance_color(i, Color(1, 1, 1, 0.0))
			continue
		var age: float = _ages[i]
		var phase: float = age / LIFE
		var pos: Vector3 = _positions[i] + _velocities[i] * dt
		_positions[i] = pos
		var puff_scale: float = 0.055 + phase * 0.16
		var b: Basis = Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3.ONE * puff_scale)
		_mm.set_instance_transform(i, Transform3D(b, pos))
		_mm.set_instance_color(i, Color(1, 1, 1, 0.55 * (1.0 - phase)))
		_active += 1
	if grounded and speed > 0.35 and _cooldown <= 0.0:
		_spawn(at, speed)
		_cooldown = maxf(0.06, 0.26 / maxf(speed, 0.35))
	_mm.visible_instance_count = COUNT

## Return the number of live puffs.
func active_count() -> int:
	return _active

## Hide every slot and restore deterministic spawning.
func reset() -> void:
	_cooldown = 0.0
	_cursor = 0
	_active = 0
	_rng.seed = _SEED
	if _mm == null:
		return
	for i in range(COUNT):
		_ages[i] = LIFE
		_positions[i] = Vector3.ZERO
		_velocities[i] = Vector3.ZERO
		var hidden := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
		_mm.set_instance_transform(i, hidden)
		_mm.set_instance_color(i, Color(1, 1, 1, 0.0))
	_mm.visible_instance_count = COUNT

func _spawn(at: Vector3, speed: float) -> void:
	var i: int = _cursor
	_cursor = (_cursor + 1) % COUNT
	if _ages[i] >= LIFE:
		_active += 1
	var angle: float = _rng.randf_range(0.0, TAU)
	var radius: float = _rng.randf_range(0.004, 0.032)
	var outward := Vector3(cos(angle), 0.0, sin(angle))
	_ages[i] = 0.0
	_positions[i] = Vector3(at.x + outward.x * radius, at.y + 0.004, at.z + outward.z * radius)
	var speed_scale: float = clampf(speed, 0.0, 2.5)
	_velocities[i] = (outward * _rng.randf_range(0.16, 0.24) + Vector3.UP * _rng.randf_range(0.05, 0.09)) * speed_scale
	var puff_scale := 0.055
	var b: Basis = Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3.ONE * puff_scale)
	_mm.set_instance_transform(i, Transform3D(b, _positions[i]))
	_mm.set_instance_color(i, Color(1, 1, 1, 0.55))
