extends Node3D
## Goob skin driven by two-bone IK, with a procedural self arm-pull extension.

const MODEL := preload("res://assets/goob.glb")
const SIZE := 0.65
const HEAD_CENTER := Vector3(0, 0.69, 0.03)
const NECK := Vector3(0, 0.56, 0)
const RIGHT := ["Bone.005.L_08", "Bone.006.L_09", "Bone.007.L_010", -1.0]
const LEFT := ["Bone.005.R_023", "Bone.006.R_024", "Bone.007.R_025", 1.0]
const HEAD_BONES := ["Bone.001_02"]
const MAX_ARM_STRETCH := 2.45
const RIP_SOUND := preload("res://assets/rip_pop.wav")

var skeleton: Skeleton3D
var first_person := false
var _to_model := Transform3D.IDENTITY
var _bones := {}
var _rest := {}
var _yaw := 0.0
var _has_yaw := false
var _arm_pull_side := -1
var _arm_pull_target := Vector3.ZERO
var _arm_pull_basis := Basis.IDENTITY
var _arm_torn := false
var _torn_fragments: Array[MeshInstance3D] = []
var _rip_player: AudioStreamPlayer3D

func setup(is_first_person: bool) -> void:
	first_person = is_first_person
	var model := MODEL.instantiate()
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	_to_model = skeleton.transform
	var p := skeleton.get_parent()
	while p != self:
		_to_model = (p as Node3D).transform * _to_model
		p = p.get_parent()
	for wanted in RIGHT.slice(0, 3) + LEFT.slice(0, 3) + HEAD_BONES:
		var idx := _find(wanted)
		assert(idx >= 0, "missing bone " + wanted)
		_bones[wanted] = idx
		_rest[wanted] = _to_model * skeleton.get_bone_global_rest(idx)
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		mesh.extra_cull_margin = 4.0
	_create_torn_fragments()
	_rip_player = AudioStreamPlayer3D.new()
	_rip_player.stream = RIP_SOUND
	_rip_player.volume_db = -7.0
	_rip_player.max_distance = 8.0
	add_child(_rip_player)

func set_arm_pull(side: int, target: Vector3, pull_basis: Basis, torn: bool) -> void:
	if torn and not _arm_torn and _rip_player:
		_rip_player.play()
	_arm_pull_side = side
	_arm_pull_target = target
	_arm_pull_basis = pull_basis
	_arm_torn = torn
	for i in _torn_fragments.size():
		_torn_fragments[i].visible = torn and i == side

func _create_torn_fragments() -> void:
	for _i in 2:
		var fragment := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.055
		capsule.height = 0.22
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.66, 0.68, 0.71)
		material.roughness = 0.92
		capsule.material = material
		fragment.mesh = capsule
		fragment.visible = false
		add_child(fragment)
		_torn_fragments.append(fragment)

func _show_torn_fragment(arm_index: int) -> void:
	if arm_index < 0 or arm_index >= _torn_fragments.size():
		return
	var fragment := _torn_fragments[arm_index]
	fragment.global_position = _arm_pull_target
	var direction := (_arm_pull_target - global_position).normalized()
	if direction.length() > 0.001:
		fragment.global_basis = Basis(Quaternion(Vector3.UP, direction))

func _find(wanted: String) -> int:
	var key := wanted.replace(".", "_")
	for i in skeleton.get_bone_count():
		if skeleton.get_bone_name(i).replace(".", "_") == key:
			return i
	return -1

func pose(head: Transform3D, left: Transform3D, right: Transform3D, delta: float) -> void:
	var forward := -head.basis.z
	forward.y = 0.0
	if forward.length() > 0.2:
		var want := atan2(-forward.x, -forward.z)
		_yaw = want if not _has_yaw else lerp_angle(_yaw, want, minf(1.0, delta * 8.0))
		_has_yaw = true
	var yaw := Basis(Vector3.UP, _yaw)
	var turn := yaw * Basis(Vector3.UP, PI)
	var back := yaw * Vector3(0, 0, 0.07 if first_person else 0.0)
	var b := turn.scaled(Vector3.ONE * SIZE)
	global_transform = Transform3D(b, head.origin + back - b * HEAD_CENTER)
	_pose_head(head.basis.orthonormalized(), yaw, turn)
	_solve_arm(RIGHT, right, 1)
	_solve_arm(LEFT, left, 0)

func _pose_head(head: Basis, yaw: Basis, turn: Basis) -> void:
	var rot := turn.inverse() * (head * yaw.inverse()) * turn
	for bone_name in HEAD_BONES:
		var rest: Transform3D = _rest[bone_name]
		var t: Transform3D
		if first_person:
			t = Transform3D(rest.basis.scaled(Vector3.ONE * 0.001), NECK)
		else:
			t = Transform3D(rot * rest.basis, NECK + rot * (rest.origin - NECK))
		_set_bone(bone_name, t)

func _frame(dir: Vector3, pole: Vector3) -> Basis:
	var d := dir.normalized()
	var p := pole - d * pole.dot(d)
	if p.length() < 0.001:
		p = d.cross(Vector3.RIGHT)
	p = p.normalized()
	return Basis(d, p, d.cross(p))

func _solve_arm(arm: Array, hand: Transform3D, arm_index: int) -> void:
	var side: float = arm[3]
	var upper: Transform3D = _rest[arm[0]]
	var fore: Transform3D = _rest[arm[1]]
	var wrist: Transform3D = _rest[arm[2]]
	var a := upper.origin.distance_to(fore.origin)
	var b := fore.origin.distance_to(wrist.origin)
	var pulling_this_arm := _arm_pull_side == arm_index
	if pulling_this_arm and _arm_torn:
		_hide_arm(arm)
		_show_torn_fragment(arm_index)
		return
	var active_hand := hand
	if pulling_this_arm:
		active_hand = Transform3D(_arm_pull_basis, _arm_pull_target)
	var inv := global_transform.affine_inverse()
	var fingers_world := (active_hand.basis * Vector3(0, -0.25, -1)).normalized()
	var back_world := active_hand.basis * Vector3(-side, 0.15, 0)
	var target := inv * (active_hand.origin - fingers_world * 0.07)
	var fingers := (inv.basis * fingers_world).normalized()
	var back := (inv.basis * back_world).normalized()
	var shoulder := upper.origin
	var v := target - shoulder
	var raw_distance := v.length()
	if pulling_this_arm:
		var stretch := clampf(raw_distance / maxf(a + b, 0.001), 1.0, MAX_ARM_STRETCH)
		a *= stretch
		b *= stretch
	var u := v.normalized()
	var d := clampf(raw_distance, absf(a - b) + 0.02, (a + b) * 0.999)
	var x := (a * a - b * b + d * d) / (2.0 * d)
	var h := sqrt(maxf(a * a - x * x, 0.0))
	var pole := Vector3(side * 0.8, -0.35, -0.5)
	pole = (pole - u * pole.dot(u)).normalized()
	var elbow := shoulder + u * x + pole * h
	var end := shoulder + u * d
	var rest_pole := Vector3(0, 0, -1)
	var d_up := _frame(elbow - shoulder, pole) * _frame(fore.origin - upper.origin, rest_pole).transposed()
	var d_fore := _frame(end - elbow, pole) * _frame(wrist.origin - fore.origin, rest_pole).transposed()
	var d_hand := _frame(fingers, back) * _frame(Vector3(side, 0, 0), Vector3.UP).transposed()
	_set_bone(arm[0], Transform3D(d_up * upper.basis, shoulder))
	_set_bone(arm[1], Transform3D(d_fore * fore.basis, elbow))
	_set_bone(arm[2], Transform3D(d_hand * wrist.basis, end))

func _hide_arm(arm: Array) -> void:
	for bone_name in [arm[0], arm[1], arm[2]]:
		var rest: Transform3D = _rest[bone_name]
		var tiny_basis := rest.basis.scaled(Vector3(0.001, 0.001, 0.001))
		_set_bone(bone_name, Transform3D(tiny_basis, rest.origin))

func _set_bone(bone_name: String, model_space: Transform3D) -> void:
	skeleton.set_bone_global_pose(_bones[bone_name], _to_model.affine_inverse() * model_space)
