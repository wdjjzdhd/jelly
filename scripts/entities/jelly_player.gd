class_name JellyPlayer
extends CharacterBody3D

## 真 2.5D 纸片果冻主角：
## - 丝滑移动 + 闪冲（可骗法师扑空 / 撞飞障碍）
## - 按住蓄力吞咽（发声波、留咬痕、留犯罪现场、触发即时搞笑副作用）
## - 主动吸色伪装（计算色差与静止隐蔽度）
## - 钻分级缝隙（体型变大后卡屁股！）
## - 4 大进化流派主动技（暗影粘液+压扁 / 家具拟态 / 晶爆震晕 / 美少女装无辜 Pose）
## - 被法师网住后疯狂连点挣脱

signal noise_emitted(world_pos: Vector3, radius: float)
signal evidence_spawned(evidence: CrimeEvidence)
signal skill_pulse_triggered(skill_id: String, world_pos: Vector3, radius: float)
signal stuck_in_gap(world_pos: Vector3)

var current_color: Color = GameConfig.PALETTE["toxic_green"]
var current_color_name_key: String = "color_toxic_green"
var stealth_score: float = 0.0
var is_in_hiding_spot: bool = false
var is_dashing: bool = false
var is_eating: bool = false
var eating_target: EdibleItem = null
var nearest_edible: EdibleItem = null
var is_mimicking: bool = false
var is_maiden_posing: bool = false
var is_flattened: bool = false
var is_caught: bool = false

var dash_cooldown_left: float = 0.0
var skill_cooldown_left: float = 0.0
var struggle_clicks: int = 0
var struggle_required: int = 7

# 即时食物副作用计时器
var _soap_timer: float = 0.0
var _soap_drop_cd: float = 0.0
var _sulfur_timer: float = 0.0
var _sulfur_sneeze_armed: bool = false
var _ice_timer: float = 0.0
var _cream_print_timer: float = 0.0
var _cream_print_cd: float = 0.0
var _flatten_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD
var _eat_noise_cd: float = 0.0
var _stuck_hint_cd: float = 0.0

var _visual_root: Node3D
var _card_mesh: MeshInstance3D
var _shader_mat: ShaderMaterial
var _stomach_orb: MeshInstance3D
var _col_shape: CollisionShape3D
var _shadow_disc: MeshInstance3D

# 由工坊注入的环境引用（只读查询，遵守单向依赖）
var color_zones: Array[Dictionary] = []
var hiding_spots: Array[Dictionary] = []

func _ready() -> void:
	add_to_group("player")
	_setup_collision()
	_setup_visuals()
	GameState.evolution_applied.connect(_on_evolution_applied)
	sync_from_state()

func _setup_collision() -> void:
	_col_shape = CollisionShape3D.new()
	var cap := CylinderShape3D.new()
	cap.radius = 0.42
	cap.height = 0.9
	_col_shape.shape = cap
	_col_shape.position.y = 0.45
	add_child(_col_shape)

func _setup_visuals() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)

	# 脚底柔和阴影
	_shadow_disc = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.52
	disc.bottom_radius = 0.56
	disc.height = 0.02
	_shadow_disc.mesh = disc
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.03, 0.02, 0.06, 0.48)
	_shadow_disc.material_override = smat
	_shadow_disc.position.y = 0.02
	_visual_root.add_child(_shadow_disc)

	# 2.5D 纸片立牌（面向透视相机略微仰角）
	_card_mesh = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.45, 1.45)
	_card_mesh.mesh = quad
	_card_mesh.position = Vector3(0.0, 0.68, 0.0)
	_card_mesh.rotation_degrees.x = -18.0

	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = load("res://assets/shaders/jelly_25d.gdshader")
	_shader_mat.set_shader_parameter("jelly_color", current_color)
	_card_mesh.material_override = _shader_mat
	_visual_root.add_child(_card_mesh)

	# 肚子里漂浮的消化物小剪影球
	_stomach_orb = MeshInstance3D.new()
	var orb := SphereMesh.new()
	orb.radius = 0.16
	orb.height = 0.32
	_stomach_orb.mesh = orb
	var omat := StandardMaterial3D.new()
	omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	omat.albedo_color = Color(1.0, 0.6, 0.8, 0.9)
	_stomach_orb.material_override = omat
	_stomach_orb.position = Vector3(0.0, 0.56, 0.08)
	_stomach_orb.visible = false
	_visual_root.add_child(_stomach_orb)

func sync_from_state() -> void:
	var s := GameState.jelly_scale
	_visual_root.scale = Vector3.ONE * s
	if _col_shape and _col_shape.shape is CylinderShape3D:
		(_col_shape.shape as CylinderShape3D).radius = 0.40 * clampf(s, 1.0, 1.85)
	var form := GameState.get_active_form()
	var sil := String(form.get("silhouette", "blob"))
	var mode := 0
	if sil in ["shadow_ooze", "abyss_tentacle"]:
		mode = 1
	elif sil in ["mimic_crate", "living_grimoire"]:
		mode = 2
	elif sil in ["crystal_breaker", "arcane_behemoth"]:
		mode = 3
	elif sil in ["jelly_twin_tails", "gothic_jelly_maiden"]:
		mode = 4
	_shader_mat.set_shader_parameter("silhouette_mode", mode)
	_update_stomach_visual()

func _on_evolution_applied(form_data: Dictionary) -> void:
	current_color = form_data.get("tint", current_color)
	_shader_mat.set_shader_parameter("jelly_color", current_color)
	sync_from_state()

func _update_stomach_visual() -> void:
	if GameState.stomach_loot.is_empty():
		_stomach_orb.visible = false
		return
	_stomach_orb.visible = true
	var latest: Dictionary = GameState.stomach_loot[GameState.stomach_loot.size() - 1]
	var mat := _stomach_orb.material_override as StandardMaterial3D
	mat.albedo_color = latest.get("color", Color.WHITE)

func _physics_process(delta: float) -> void:
	if GameState.is_night_phase or GameState.is_game_finished:
		velocity = Vector3.ZERO
		return

	dash_cooldown_left = maxf(0.0, dash_cooldown_left - delta)
	skill_cooldown_left = maxf(0.0, skill_cooldown_left - delta)
	_stuck_hint_cd = maxf(0.0, _stuck_hint_cd - delta)

	if is_caught:
		_process_caught_struggle()
		return

	_process_side_effects(delta)
	_process_movement(delta)
	_process_hiding_spots()
	_process_eating(delta)
	_process_absorb_and_skill()
	_update_stealth_and_shader(delta)
	_push_kickable_evidence()

func _process_caught_struggle() -> void:
	velocity = Vector3.ZERO
	if Input.is_action_just_pressed("action_dash") or Input.is_action_just_pressed("action_eat"):
		struggle_clicks += 1
		if struggle_clicks >= struggle_required:
			release_from_net(Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized())

func enter_caught_state() -> void:
	is_caught = true
	is_eating = false
	is_mimicking = false
	is_maiden_posing = false
	struggle_clicks = 0
	var dropped := GameState.shake_out_stomach_loot(2)
	_update_stomach_visual()
	if not dropped.is_empty():
		GameState.bubble_requested.emit(GameState.t("wizard_caught"), global_position + Vector3(0, 1.8, 0), Color(1.0, 0.35, 0.35))

func release_from_net(pop_dir: Vector3) -> void:
	is_caught = false
	struggle_clicks = 0
	is_dashing = true
	_dash_timer = GameConfig.DASH_DURATION * 1.1
	_dash_dir = pop_dir if pop_dir.length_squared() > 0.01 else Vector3.BACK

func _process_side_effects(delta: float) -> void:
	if _flatten_timer > 0.0:
		_flatten_timer = maxf(0.0, _flatten_timer - delta)
		is_flattened = _flatten_timer > 0.0
	if _soap_timer > 0.0:
		_soap_timer = maxf(0.0, _soap_timer - delta)
		_soap_drop_cd -= delta
		if _soap_drop_cd <= 0.0 and velocity.length() > 0.8:
			_soap_drop_cd = 0.65
			_spawn_evidence("slip_hazard", "肥皂泡", "Soap Suds", Color(0.66, 0.92, 1.0), 7.0, true, false)
	if _sulfur_timer > 0.0:
		_sulfur_timer = maxf(0.0, _sulfur_timer - delta)
		if _sulfur_timer <= 0.0 and _sulfur_sneeze_armed:
			_sulfur_sneeze_armed = false
			noise_emitted.emit(global_position, 11.0)
			GameState.bubble_requested.emit("阿嚏！！/ ACHOO!!", global_position + Vector3(0, 1.6, 0), Color(1.0, 0.55, 0.25))
	if _ice_timer > 0.0:
		_ice_timer = maxf(0.0, _ice_timer - delta)
	if _cream_print_timer > 0.0:
		_cream_print_timer = maxf(0.0, _cream_print_timer - delta)
		_cream_print_cd -= delta
		if _cream_print_cd <= 0.0 and velocity.length() > 0.8:
			_cream_print_cd = 0.45
			_spawn_evidence("footprint", "草莓蛋糕", "Strawberry Cake", GameConfig.PALETTE["strawberry_pink"], 8.0, false, false)

func _process_movement(delta: float) -> void:
	var input_vec := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)
	var move_dir := Vector3(input_vec.x, 0.0, input_vec.y)
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	if move_dir.length() > 0.15:
		is_mimicking = false
		is_maiden_posing = false

	# 闪冲触发（空格 / K）
	if Input.is_action_just_pressed("action_dash") and dash_cooldown_left <= 0.0 and not is_dashing:
		trigger_dash(move_dir if move_dir.length() > 0.1 else _dash_dir)

	if is_dashing:
		_dash_timer -= delta
		var dash_spd := GameConfig.DASH_SPEED * GameState.dash_multiplier * (1.35 if _ice_timer > 0.0 else 1.0)
		velocity = _dash_dir * dash_spd
		if _dash_timer <= 0.0:
			is_dashing = false
	else:
		var spd := GameConfig.BASE_MOVE_SPEED * GameState.speed_multiplier
		if _sulfur_timer > 0.0:
			spd *= 1.38
		if is_eating:
			spd *= 0.25 # 偷吃时可以极慢挪动，但松手就能跑
		var target_vel := move_dir * spd
		var accel := 3.5 if _ice_timer > 0.0 else 14.0 # 吃冰晶后刹车变滑！
		velocity = velocity.lerp(target_vel, minf(1.0, delta * accel))
		if move_dir.length() > 0.1:
			_dash_dir = move_dir.normalized()

	move_and_slide()
	global_position.y = 0.0
	global_position.x = clampf(global_position.x, -11.2, 11.2)
	global_position.z = clampf(global_position.z, -7.4, 7.4)

func trigger_dash(dir: Vector3) -> void:
	is_dashing = true
	is_eating = false
	is_mimicking = false
	is_maiden_posing = false
	_dash_dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	_dash_timer = GameConfig.DASH_DURATION
	var cd := GameConfig.DASH_COOLDOWN
	if GameState.active_form_id == "abyss_tentacle":
		cd *= 0.75
	dash_cooldown_left = cd
	noise_emitted.emit(global_position, 4.2)

func _process_hiding_spots() -> void:
	is_in_hiding_spot = false
	var my_tier := GameState.get_size_tier()
	if is_flattened:
		my_tier = GameConfig.SizeTier.SMALL

	for spot in hiding_spots:
		var pos: Vector3 = spot["pos"]
		var rad: float = spot["radius"]
		var max_tier: int = spot["max_tier"]
		var dist := global_position.distance_to(pos)
		if dist < rad:
			if my_tier <= max_tier:
				is_in_hiding_spot = true
				break
			else:
				# 体型太大钻不进小缝：卡屁股弹回！
				var push := (global_position - pos)
				push.y = 0.0
				push = push.normalized() if push.length() > 0.01 else Vector3.BACK
				global_position = pos + push * (rad + 0.18)
				if _stuck_hint_cd <= 0.0:
					_stuck_hint_cd = 1.6
					stuck_in_gap.emit(global_position)
					GameState.bubble_requested.emit(GameState.t("hide_stuck"), global_position + Vector3(0, 1.5, 0), Color(1.0, 0.78, 0.3))

func _process_eating(delta: float) -> void:
	nearest_edible = _find_nearest_edible(1.75)
	if nearest_edible == null or not Input.is_action_pressed("action_eat"):
		is_eating = false
		eating_target = null
		return

	is_eating = true
	eating_target = nearest_edible
	_eat_noise_cd -= delta
	if _eat_noise_cd <= 0.0:
		_eat_noise_cd = 0.45
		noise_emitted.emit(global_position, 4.8)

	var eat_speed := 1.8 if GameState.active_form_id == "arcane_behemoth" else 1.0
	var finished := eating_target.advance_eat(delta, GameState.get_size_tier(), eat_speed)
	if finished:
		_on_finish_eating(eating_target)
		is_eating = false
		eating_target = null

func _on_finish_eating(item: EdibleItem) -> void:
	GameState.record_eaten_item(
		item.name_zh,
		item.name_en,
		item.nutrition,
		item.gene_type,
		item.gene_amount,
		item.item_color
	)
	_update_stomach_visual()

	# 边吃边染色 + 即时搞笑副作用
	match item.side_effect:
		"glow":
			current_color = item.item_color
		"soap":
			_soap_timer = 5.5
			_soap_drop_cd = 0.05
		"sulfur":
			_sulfur_timer = 3.2
			_sulfur_sneeze_armed = true
			current_color = Color(0.95, 0.32, 0.22, 1.0)
		"ice":
			_ice_timer = 5.0
			current_color = Color(0.52, 0.88, 1.0, 1.0)
		"cream_prints":
			_cream_print_timer = 4.5
			_cream_print_cd = 0.1
			current_color = GameConfig.PALETTE["strawberry_pink"]

	# 在原地留下犯罪现场！
	var kickable := item.evidence_type == "empty_bottle"
	_spawn_evidence(
		item.evidence_type,
		item.name_zh,
		item.name_en,
		item.item_color,
		50.0,
		false,
		kickable,
		item.global_position
	)

func _spawn_evidence(
	ev_type: String,
	label_zh: String,
	label_en: String,
	col: Color,
	life: float,
	slip: bool,
	kickable: bool,
	at_pos: Vector3 = Vector3.INF
) -> void:
	var ev := CrimeEvidence.new()
	ev.evidence_type = ev_type
	ev.item_label_zh = label_zh
	ev.item_label_en = label_en
	ev.evidence_color = col
	ev.lifetime = life
	ev.is_slippery = slip
	ev.is_kickable = kickable
	ev.position = global_position if at_pos == Vector3.INF else at_pos
	evidence_spawned.emit(ev)

func _process_absorb_and_skill() -> void:
	if Input.is_action_just_pressed("action_absorb_color"):
		absorb_nearest_color()

	if Input.is_action_just_pressed("action_skill") and skill_cooldown_left <= 0.0:
		activate_evolution_skill()

func absorb_nearest_color() -> void:
	var zone := _get_nearest_color_zone()
	if zone.is_empty():
		return
	current_color = zone["color"]
	current_color_name_key = zone["name_key"]
	var msg := GameState.t("absorb_ok") % GameState.t(current_color_name_key)
	GameState.bubble_requested.emit(msg, global_position + Vector3(0, 1.5, 0), current_color)

func activate_evolution_skill() -> void:
	var sid := GameState.active_skill_id
	if sid == "none":
		return
	match sid:
		"shadow_goo":
			skill_cooldown_left = 4.5
			_flatten_timer = 3.2
			is_flattened = true
			_spawn_evidence("slip_hazard", "暗影粘液", "Shadow Goo", GameConfig.PALETTE["toxic_green"], 9.0, true, false)
			skill_pulse_triggered.emit(sid, global_position, 2.2)
		"mimic_prop":
			skill_cooldown_left = 1.5
			is_mimicking = not is_mimicking
			velocity = Vector3.ZERO
			skill_pulse_triggered.emit(sid, global_position, 1.5)
		"crystal_flash":
			skill_cooldown_left = 5.0
			skill_pulse_triggered.emit(sid, global_position, 4.8)
			noise_emitted.emit(global_position, 9.0)
		"maiden_pose":
			skill_cooldown_left = 3.5
			is_maiden_posing = not is_maiden_posing
			velocity = Vector3.ZERO
			skill_pulse_triggered.emit(sid, global_position, 5.2)

func _update_stealth_and_shader(delta: float) -> void:
	var zone := _get_nearest_color_zone()
	var env_col: Color = zone.get("color", GameConfig.PALETTE["shadow_slate"])
	var moving := velocity.length() > 0.35
	stealth_score = GameConfig.compute_stealth_score(
		current_color,
		env_col,
		moving,
		is_in_hiding_spot,
		is_mimicking,
		is_maiden_posing
	)

	var prev_col: Color = _shader_mat.get_shader_parameter("jelly_color")
	var smooth_col := prev_col.lerp(current_color, minf(1.0, delta * 9.0))
	_shader_mat.set_shader_parameter("jelly_color", smooth_col)

	var squash_y := 0.55 if is_flattened else (0.82 if is_dashing else 1.0)
	var stretch_x := 1.42 if is_flattened else (1.28 if is_dashing else 1.0)
	_shader_mat.set_shader_parameter("squash_y", squash_y)
	_shader_mat.set_shader_parameter("stretch_x", stretch_x)
	_shader_mat.set_shader_parameter("eat_pulse", 1.0 if is_eating else 0.0)
	_shader_mat.set_shader_parameter("stealth_alpha", 0.45 if is_in_hiding_spot else (0.62 if stealth_score > 0.72 else 0.90))

	if is_mimicking:
		_shader_mat.set_shader_parameter("silhouette_mode", 2)
	elif is_maiden_posing:
		_shader_mat.set_shader_parameter("silhouette_mode", 4)
	else:
		sync_from_state()

func _push_kickable_evidence() -> void:
	if velocity.length() < 0.6:
		return
	for node in get_tree().get_nodes_in_group("crime_evidence"):
		var ev := node as CrimeEvidence
		if ev != null and ev.is_kickable and global_position.distance_to(ev.global_position) < 0.85:
			ev.kick(velocity)

func _find_nearest_edible(max_dist: float) -> EdibleItem:
	var best: EdibleItem = null
	var best_d := max_dist
	for node in get_tree().get_nodes_in_group("edible_items"):
		var item := node as EdibleItem
		if item == null or item.is_consumed:
			continue
		var d := global_position.distance_to(item.global_position)
		if d < best_d:
			best_d = d
			best = item
	return best

func _get_nearest_color_zone() -> Dictionary:
	var best: Dictionary = {}
	var best_d := 999.0
	for z in color_zones:
		var d := global_position.distance_to(z["pos"])
		if d <= float(z["radius"]) and d < best_d:
			best_d = d
			best = z
	return best
