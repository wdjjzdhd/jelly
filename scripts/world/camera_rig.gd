class_name CameraRig
extends Camera3D

## 真 2.5D 透视相机：平滑跟随果冻 + 法师贴脸端详微拉近 + 摔倒/震晕微震屏

var target_node: Node3D = null
var wizard_ref: WizardAI = null
var _base_offset: Vector3 = Vector3(0.0, 10.6, 10.4)
var _shake_amount: float = 0.0

func _ready() -> void:
	fov = 44.0
	rotation_degrees = Vector3(-44.0, 0.0, 0.0)
	current = true

func trigger_shake(strength: float = 0.32) -> void:
	_shake_amount = maxf(_shake_amount, strength)

func _process(delta: float) -> void:
	if target_node == null:
		return
	var zoom_factor := 0.84 if (wizard_ref != null and wizard_ref.state == WizardAI.State.SUSPICIOUS) else 1.0
	var desired := target_node.global_position + _base_offset * zoom_factor
	desired.x = clampf(desired.x, -6.5, 6.5)
	desired.z = clampf(desired.z, 3.0, 14.5)

	global_position = global_position.lerp(desired, minf(1.0, delta * 6.5))

	if _shake_amount > 0.005:
		global_position.x += randf_range(-_shake_amount, _shake_amount)
		global_position.y += randf_range(-_shake_amount, _shake_amount)
		_shake_amount = lerpf(_shake_amount, 0.0, minf(1.0, delta * 10.0))
