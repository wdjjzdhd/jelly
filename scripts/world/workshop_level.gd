class_name WorkshopLevel
extends Node3D

## 真 2.5D 拥挤阴郁邪恶法师工坊（白盒验证版）：
## - 冷暗哥特石砖地 + 墙面 + 暖黄摇曳烛火点光源
## - 5 大高对比色块区（毒药绿/法阵红/魔晶紫/古籍黄/草莓粉）供吸色伪装
## - 高密度障碍物 + 小/中/大 三级钻缝躲藏区
## - 每日刷新丰富非传统可偷吃物品（含肥皂/硫磺/冰晶/草莓蛋糕/魔药/魔导书/人偶零件）

var color_zones: Array[Dictionary] = []
var hiding_spots: Array[Dictionary] = []
var patrol_points: Array[Vector3] = []

var _items_container: Node3D
var _evidence_container: Node3D
var _candles: Array[OmniLight3D] = []

func _ready() -> void:
	_items_container = Node3D.new()
	_items_container.name = "Items"
	add_child(_items_container)

	_evidence_container = Node3D.new()
	_evidence_container.name = "Evidence"
	add_child(_evidence_container)

	_build_environment_and_lights()
	_build_room_shell()
	_build_color_zones()
	_build_cluttered_furniture_and_gaps()
	_setup_patrol_points()

func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.006
	for i in range(_candles.size()):
		_candles[i].light_energy = 2.4 + sin(t + float(i) * 1.9) * 0.35

func _build_environment_and_lights() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.04, 0.09, 1.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.22, 0.18, 0.32, 1.0)
	e.ambient_light_energy = 0.72
	env.environment = e
	add_child(env)

	# 顶部冷暗月光主方向光（保证白盒立体轮廓清晰）
	var dir_light := DirectionalLight3D.new()
	dir_light.light_color = Color(0.68, 0.64, 0.92, 1.0)
	dir_light.light_energy = 0.55
	dir_light.rotation_degrees = Vector3(-58.0, 22.0, 0.0)
	add_child(dir_light)

	# 摇曳烛火暖光
	var candle_positions: Array[Vector3] = [
		Vector3(-8.5, 2.2, -5.5),
		Vector3(0.0, 2.4, -6.2),
		Vector3(8.5, 2.2, -5.0),
		Vector3(-7.0, 2.0, 4.5),
		Vector3(7.2, 2.0, 4.2),
	]
	for p in candle_positions:
		var light := OmniLight3D.new()
		light.position = p
		light.light_color = Color(1.0, 0.72, 0.34, 1.0)
		light.light_energy = 2.4
		light.omni_range = 8.5
		add_child(light)
		_candles.append(light)

func _build_room_shell() -> void:
	# 阴郁哥特石砖地板
	var floor_mesh := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(24.0, 0.2, 16.5)
	floor_mesh.mesh = plane
	floor_mesh.position = Vector3(0.0, -0.1, 0.0)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.13, 0.12, 0.18, 1.0)
	floor_mesh.material_override = fmat
	add_child(floor_mesh)

	# 后墙与左右侧墙（围出幽闭拥挤的地下工坊感）
	_add_static_box(Vector3(0.0, 2.2, -8.1), Vector3(24.4, 4.4, 0.5), Color(0.11, 0.09, 0.16, 1.0))
	_add_static_box(Vector3(-12.1, 2.2, 0.0), Vector3(0.5, 4.4, 16.6), Color(0.10, 0.08, 0.15, 1.0))
	_add_static_box(Vector3(12.1, 2.2, 0.0), Vector3(0.5, 4.4, 16.6), Color(0.10, 0.08, 0.15, 1.0))
	_add_static_box(Vector3(0.0, 0.4, 8.2), Vector3(24.4, 0.8, 0.5), Color(0.08, 0.07, 0.12, 1.0))

func _build_color_zones() -> void:
	# 5 大高辨识度色块区（站在上面按 Q/右键 吸色即可融进环境！）
	var defs: Array[Dictionary] = [
		{"pos": Vector3(-7.4, 0.0, -3.4), "radius": 2.9, "color": GameConfig.PALETTE["toxic_green"], "name_key": "color_toxic_green"},
		{"pos": Vector3(0.0, 0.0, 0.4), "radius": 3.1, "color": GameConfig.PALETTE["crimson_rug"], "name_key": "color_crimson_rug"},
		{"pos": Vector3(7.4, 0.0, -3.2), "radius": 2.9, "color": GameConfig.PALETTE["arcane_purple"], "name_key": "color_arcane_purple"},
		{"pos": Vector3(-6.2, 0.0, 4.0), "radius": 2.8, "color": GameConfig.PALETTE["parchment_gold"], "name_key": "color_parchment_gold"},
		{"pos": Vector3(6.8, 0.0, 4.2), "radius": 2.7, "color": GameConfig.PALETTE["strawberry_pink"], "name_key": "color_strawberry_pink"},
	]
	for d in defs:
		color_zones.append(d)
		var patch := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = d["radius"]
		cyl.bottom_radius = d["radius"]
		cyl.height = 0.03
		patch.mesh = cyl
		patch.position = Vector3(d["pos"].x, 0.015, d["pos"].z)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(d["color"].r, d["color"].g, d["color"].b, 0.65)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		patch.material_override = mat
		add_child(patch)

func _build_cluttered_furniture_and_gaps() -> void:
	# 高密度哥特家具障碍（书架、炼金桌、魔药架、木箱、帷幔柱）
	_add_static_box(Vector3(-4.2, 1.3, -4.6), Vector3(2.2, 2.6, 1.1), GameConfig.PALETTE["dark_wood"])
	_add_static_box(Vector3(4.2, 1.3, -4.6), Vector3(2.4, 2.6, 1.1), GameConfig.PALETTE["dark_wood"])
	_add_static_box(Vector3(-3.6, 0.85, 2.1), Vector3(2.0, 1.7, 1.2), Color(0.28, 0.20, 0.17, 1.0))
	_add_static_box(Vector3(3.8, 0.85, 2.0), Vector3(2.2, 1.7, 1.2), Color(0.28, 0.20, 0.17, 1.0))
	_add_static_box(Vector3(-9.5, 1.1, 0.4), Vector3(1.5, 2.2, 2.6), Color(0.24, 0.18, 0.22, 1.0))
	_add_static_box(Vector3(9.5, 1.1, 0.4), Vector3(1.5, 2.2, 2.6), Color(0.24, 0.18, 0.22, 1.0))
	# 中央冒烟大坩埚
	var cauldron := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.95
	cm.bottom_radius = 0.78
	cm.height = 1.1
	cauldron.mesh = cm
	cauldron.position = Vector3(0.0, 0.55, -3.2)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.16, 0.18, 0.20, 1.0)
	cauldron.material_override = cmat
	add_child(cauldron)
	_add_static_collider(Vector3(0.0, 0.6, -3.2), Vector3(1.8, 1.2, 1.8))

	# 分级钻缝躲藏区（带拱门/桌顶视觉，清晰区分 小缝 / 中缝 / 大缝）
	_add_hiding_spot(Vector3(-8.8, 0.0, -5.6), 1.25, GameConfig.SizeTier.SMALL, Color(0.30, 0.90, 0.65, 1.0), "S")
	_add_hiding_spot(Vector3(8.8, 0.0, -5.6), 1.25, GameConfig.SizeTier.SMALL, Color(0.30, 0.90, 0.65, 1.0), "S")
	_add_hiding_spot(Vector3(-1.8, 0.0, 5.2), 1.45, GameConfig.SizeTier.MEDIUM, Color(0.95, 0.78, 0.30, 1.0), "M")
	_add_hiding_spot(Vector3(2.4, 0.0, 5.2), 1.55, GameConfig.SizeTier.LARGE, Color(0.76, 0.45, 0.98, 1.0), "L")

func _add_hiding_spot(pos: Vector3, radius: float, max_tier: int, accent: Color, tag: String) -> void:
	hiding_spots.append({
		"pos": pos,
		"radius": radius,
		"max_tier": max_tier,
		"tag": tag,
	})
	# 用半透明拱顶/桌板标示“可钻入躲藏区”
	var canopy := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(radius * 1.6, 0.14, radius * 1.6)
	canopy.mesh = box
	canopy.position = Vector3(pos.x, 1.05, pos.z)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(accent.r * 0.45, accent.g * 0.45, accent.b * 0.45, 0.85)
	canopy.material_override = mat
	add_child(canopy)

	var ring := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.02
	ring.mesh = disc
	ring.position = Vector3(pos.x, 0.03, pos.z)
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(accent.r, accent.g, accent.b, 0.28)
	ring.material_override = rmat
	add_child(ring)

	var lbl := Label3D.new()
	lbl.text = "HIDE [%s]" % tag
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 28
	lbl.modulate = accent
	lbl.position = Vector3(pos.x, 1.38, pos.z)
	add_child(lbl)

func _add_static_box(pos: Vector3, size: Vector3, col: Color) -> void:
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mesh_inst.material_override = mat
	add_child(mesh_inst)
	_add_static_collider(pos, size)

func _add_static_collider(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	add_child(body)

func _setup_patrol_points() -> void:
	patrol_points = [
		Vector3(-6.2, 0.0, -1.5),
		Vector3(0.0, 0.0, -1.2),
		Vector3(6.2, 0.0, -1.5),
		Vector3(6.5, 0.0, 3.2),
		Vector3(0.0, 0.0, 3.0),
		Vector3(-6.2, 0.0, 3.0),
	]

func clear_day_dynamics() -> void:
	for c in _items_container.get_children():
		c.queue_free()
	for c in _evidence_container.get_children():
		c.queue_free()

func spawn_daily_items(_day: int) -> void:
	clear_day_dynamics()
	# 涵盖 4 大基因系 + 4 种即时搞笑副作用的非传统可偷吃物品！
	var catalog: Array[Dictionary] = [
		{
			"id": "potion", "zh": "发光毒魔药", "en": "Glowing Potion",
			"gene": GameConfig.GENE_SHADOW, "ga": 28, "nut": 32, "dur": 1.1, "req": GameConfig.SizeTier.SMALL,
			"col": GameConfig.PALETTE["toxic_green"], "fx": "glow", "ev": "empty_bottle", "pos": Vector3(-7.4, 0.0, -3.2)
		},
		{
			"id": "soap", "zh": "炼金肥皂块", "en": "Alchemy Soap",
			"gene": GameConfig.GENE_SHADOW, "ga": 22, "nut": 26, "dur": 0.7, "req": GameConfig.SizeTier.SMALL,
			"col": Color(0.62, 0.92, 1.0, 1.0), "fx": "soap", "ev": "empty_plate", "pos": Vector3(-2.6, 0.0, -0.8)
		},
		{
			"id": "grimoire", "zh": "旧魔导书", "en": "Old Grimoire",
			"gene": GameConfig.GENE_MIMIC, "ga": 30, "nut": 36, "dur": 1.5, "req": GameConfig.SizeTier.SMALL,
			"col": GameConfig.PALETTE["parchment_gold"], "fx": "none", "ev": "papers", "pos": Vector3(-6.0, 0.0, 4.0)
		},
		{
			"id": "crystal", "zh": "雷电魔晶", "en": "Arcane Crystal",
			"gene": GameConfig.GENE_CRYSTAL, "ga": 30, "nut": 38, "dur": 1.4, "req": GameConfig.SizeTier.MEDIUM,
			"col": GameConfig.PALETTE["arcane_purple"], "fx": "ice", "ev": "papers", "pos": Vector3(7.2, 0.0, -3.2)
		},
		{
			"id": "sulfur", "zh": "爆辣硫磺粉", "en": "Spicy Sulfur",
			"gene": GameConfig.GENE_CRYSTAL, "ga": 24, "nut": 28, "dur": 0.8, "req": GameConfig.SizeTier.SMALL,
			"col": GameConfig.PALETTE["crimson_rug"], "fx": "sulfur", "ev": "empty_bottle", "pos": Vector3(0.4, 0.0, 0.8)
		},
		{
			"id": "cake", "zh": "法师私藏草莓蛋糕", "en": "Wizard's Strawberry Cake",
			"gene": GameConfig.GENE_MAIDEN, "ga": 34, "nut": 42, "dur": 1.3, "req": GameConfig.SizeTier.SMALL,
			"col": GameConfig.PALETTE["strawberry_pink"], "fx": "cream_prints", "ev": "empty_plate", "pos": Vector3(6.8, 0.0, 4.1)
		},
		{
			"id": "doll_part", "zh": "炼金人偶发带", "en": "Alchemy Doll Ribbon",
			"gene": GameConfig.GENE_MAIDEN, "ga": 30, "nut": 34, "dur": 1.1, "req": GameConfig.SizeTier.SMALL,
			"col": Color(0.98, 0.52, 0.78, 1.0), "fx": "none", "ev": "empty_plate", "pos": Vector3(2.8, 0.0, -1.6)
		},
		{
			"id": "grimoire", "zh": "秘制大宝箱零件", "en": "Mimic Chest Lid",
			"gene": GameConfig.GENE_MIMIC, "ga": 26, "nut": 32, "dur": 1.2, "req": GameConfig.SizeTier.SMALL,
			"col": Color(0.76, 0.58, 0.28, 1.0), "fx": "none", "ev": "papers", "pos": Vector3(-1.4, 0.0, 3.6)
		},
	]
	for spec in catalog:
		var item := EdibleItem.new()
		item.item_id = spec["id"]
		item.name_zh = spec["zh"]
		item.name_en = spec["en"]
		item.gene_type = spec["gene"]
		item.gene_amount = spec["ga"]
		item.nutrition = spec["nut"]
		item.eat_duration = spec["dur"]
		item.required_size_tier = spec["req"]
		item.item_color = spec["col"]
		item.side_effect = spec["fx"]
		item.evidence_type = spec["ev"]
		item.position = spec["pos"]
		_items_container.add_child(item)

func add_evidence(ev: CrimeEvidence) -> void:
	_evidence_container.add_child(ev)
