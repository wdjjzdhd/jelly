class_name EdibleItem
extends Node3D

## 可偷吃的非传统食物/魔法物品：
## 支持按住蓄力吞咽、半截咬痕保留、体型门槛校验、即时恶搞副作用、吃完留犯罪证据

signal eaten(item: EdibleItem)

@export var item_id: String = "potion"
@export var name_zh: String = "发光毒魔药"
@export var name_en: String = "Glowing Potion"
@export var gene_type: String = GameConfig.GENE_SHADOW
@export var gene_amount: int = 25
@export var nutrition: int = 30
@export var eat_duration: float = 1.2
@export var required_size_tier: int = GameConfig.SizeTier.SMALL
@export var item_color: Color = Color(0.24, 0.86, 0.42, 1.0)
@export var side_effect: String = "glow" # glow | soap | sulfur | ice | cream_prints | none
@export var evidence_type: String = "empty_bottle" # empty_bottle | empty_plate | papers

var eat_progress: float = 0.0
var is_consumed: bool = false
var _mesh: MeshInstance3D
var _ring_mesh: MeshInstance3D
var _base_y: float = 0.35
var _bob_phase: float = 0.0

func _ready() -> void:
	add_to_group("edible_items")
	_bob_phase = randf() * TAU
	_build_visual()

func _build_visual() -> void:
	_mesh = MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = item_color
	mat.emission_enabled = true
	mat.emission = item_color * 0.45

	match item_id:
		"potion":
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.16
			cyl.bottom_radius = 0.28
			cyl.height = 0.62
			_mesh.mesh = cyl
		"grimoire":
			var box := BoxMesh.new()
			box.size = Vector3(0.68, 0.26, 0.52)
			_mesh.mesh = box
		"cake":
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.42
			cyl.bottom_radius = 0.44
			cyl.height = 0.38
			_mesh.mesh = cyl
		"crystal":
			var prism := PrismMesh.new()
			prism.size = Vector3(0.55, 0.78, 0.55)
			_mesh.mesh = prism
		"doll_part":
			var sph := SphereMesh.new()
			sph.radius = 0.34
			sph.height = 0.68
			_mesh.mesh = sph
		"soap":
			var box := BoxMesh.new()
			box.size = Vector3(0.46, 0.22, 0.32)
			_mesh.mesh = box
		_:
			var sph := SphereMesh.new()
			sph.radius = 0.28
			sph.height = 0.56
			_mesh.mesh = sph

	_mesh.material_override = mat
	_mesh.position.y = _base_y
	add_child(_mesh)

	# 地面微光指示圈（让暗房里一眼看清可偷吃目标）
	_ring_mesh = MeshInstance3D.new()
	var ring := CylinderMesh.new()
	ring.top_radius = 0.58
	ring.bottom_radius = 0.58
	ring.height = 0.02
	_ring_mesh.mesh = ring
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(item_color.r, item_color.g, item_color.b, 0.30)
	_ring_mesh.material_override = rmat
	_ring_mesh.position.y = 0.02
	add_child(_ring_mesh)

func _process(delta: float) -> void:
	if is_consumed or _mesh == null:
		return
	_bob_phase += delta * 2.6
	_mesh.position.y = _base_y + sin(_bob_phase) * 0.05
	# 随着吞咽进度缩小并剧烈抖动（松手后依然保留“被啃了一半”的视觉咬痕！）
	var remain := clampf(1.0 - eat_progress * 0.55, 0.42, 1.0)
	_mesh.scale = Vector3.ONE * remain

func get_localized_name(lang: String) -> String:
	return name_zh if lang == "zh" else name_en

## 推进蓄力吞咽，返回 true 表示刚刚彻底吃光
func advance_eat(delta: float, eater_size_tier: int, speed_bonus: float = 1.0) -> bool:
	if is_consumed:
		return false
	var effective_duration := eat_duration / maxf(0.5, speed_bonus)
	if eater_size_tier < required_size_tier:
		# 体型太小也能啃，但速度极慢（逼迫玩家长大后再来一口闷）
		effective_duration *= 2.2
	eat_progress = minf(1.0, eat_progress + delta / maxf(0.2, effective_duration))
	if eat_progress >= 1.0:
		is_consumed = true
		visible = false
		eaten.emit(self)
		return true
	return false
