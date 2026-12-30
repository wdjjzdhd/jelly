class_name CrimeEvidence
extends Node3D

## 偷吃留下的犯罪现场与搞笑地面陷阱：
## - empty_bottle: 空魔药瓶（可被果冻踢推到桌底毁尸灭迹）
## - empty_plate: 空蛋糕盘 / 碎羊皮纸
## - footprint: 粉色奶油脚印（持续 6 秒）
## - slip_hazard: 肥皂泡泡 / 暗影粘液（法师踩到直接劈叉滑倒！）

@export var evidence_type: String = "empty_plate"
@export var item_label_zh: String = "宝贝"
@export var item_label_en: String = "loot"
@export var evidence_color: Color = Color(0.95, 0.46, 0.66, 1.0)
@export var lifetime: float = 45.0
@export var is_slippery: bool = false
@export var is_kickable: bool = false

var investigated_by_wizard: bool = false
var _age: float = 0.0
var _vel: Vector3 = Vector3.ZERO
var _mesh: MeshInstance3D

func _ready() -> void:
	add_to_group("crime_evidence")
	if is_slippery:
		add_to_group("slip_hazards")
	_build_visual()

func _build_visual() -> void:
	_mesh = MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	if is_slippery:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.05
		cyl.bottom_radius = 1.15
		cyl.height = 0.05
		_mesh.mesh = cyl
		mat.albedo_color = Color(evidence_color.r, evidence_color.g, evidence_color.b, 0.62)
		_mesh.position.y = 0.03
	elif evidence_type == "footprint":
		var disc := CylinderMesh.new()
		disc.top_radius = 0.24
		disc.bottom_radius = 0.24
		disc.height = 0.03
		_mesh.mesh = disc
		mat.albedo_color = Color(evidence_color.r, evidence_color.g, evidence_color.b, 0.78)
		_mesh.position.y = 0.02
	elif evidence_type == "empty_bottle":
		var bottle := CylinderMesh.new()
		bottle.top_radius = 0.14
		bottle.bottom_radius = 0.18
		bottle.height = 0.42
		_mesh.mesh = bottle
		_mesh.rotation_degrees.z = 82.0
		_mesh.position.y = 0.16
		mat.albedo_color = Color(0.75, 0.88, 0.92, 0.58)
	else:
		var plate := CylinderMesh.new()
		plate.top_radius = 0.36
		plate.bottom_radius = 0.30
		plate.height = 0.06
		_mesh.mesh = plate
		_mesh.position.y = 0.04
		mat.albedo_color = Color(0.88, 0.82, 0.72, 0.92)

	_mesh.material_override = mat
	add_child(_mesh)

func kick(impulse_dir: Vector3) -> void:
	if not is_kickable:
		return
	_vel = Vector3(impulse_dir.x, 0.0, impulse_dir.z).normalized() * 6.5

func _physics_process(delta: float) -> void:
	_age += delta
	if _vel.length_squared() > 0.01:
		global_position += _vel * delta
		global_position.x = clampf(global_position.x, -10.8, 10.8)
		global_position.z = clampf(global_position.z, -7.2, 7.2)
		_vel = _vel.lerp(Vector3.ZERO, minf(1.0, delta * 5.0))
	if lifetime > 0.0 and _age >= lifetime:
		queue_free()

func get_localized_label(lang: String) -> String:
	return item_label_zh if lang == "zh" else item_label_en
