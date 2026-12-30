class_name WizardAI
extends CharacterBody3D

## 搞笑邪恶法师 AI：
## - PATROL: 提灯巡逻清点宝贝
## - INVESTIGATE: 看到空盘/空瓶/奶油脚印或听到吞咽声，炸毛查案
## - SUSPICIOUS: 举大号放大镜弓腰贴脸端详 2 秒，判定变色/拟态/美少女 Pose
## - CHASE: 高举捕蝶网小碎步疯追
## - LUNGE_NET: 0.35s 预警红圈扣网 -> 若被玩家闪冲躲开则扑空摔个狗吃屎 (FACEPLANT)
## - FACEPLANT / SLIPPED / DAZZLED: 各种物理出糗硬直窗口
## - POKE_HIDING: 果冻钻进桌底小缝时，气呼呼拿法杖往里乱捅

enum State {
	PATROL,
	INVESTIGATE,
	SUSPICIOUS,
	CHASE,
	LUNGE_NET,
	FACEPLANT,
	SLIPPED,
	POKE_HIDING,
	DAZZLED,
}

signal state_changed(new_state: int)
signal caught_player()
signal comedic_event(event_type: String, world_pos: Vector3)

var state: int = State.PATROL
var suspicion: float = 0.0 # [0.0 ~ 1.0]
var facing_dir: Vector3 = Vector3.BACK
var patrol_points: Array[Vector3] = []
var _patrol_idx: int = 0
var _target_pos: Vector3 = Vector3.ZERO
var _state_timer: float = 0.0
var _slip_vel: Vector3 = Vector3.ZERO
var _lunge_center: Vector3 = Vector3.ZERO
var _lunge_cooldown: float = 0.0

var player_ref: JellyPlayer = null

# 视觉组件
var _body_root: Node3D
var _robe_mesh: MeshInstance3D
var _hat_mesh: MeshInstance3D
var _lantern_light: SpotLight3D
var _vision_cone_mesh: MeshInstance3D
var _net_telegraph_mesh: MeshInstance3D
var _magnifier_mesh: MeshInstance3D
var _status_mark: Label3D

func _ready() -> void:
	add_to_group("wizard")
	_setup_collision()
	_setup_visuals()

func _setup_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CylinderShape3D.new()
	cap.radius = 0.48
	cap.height = 1.9
	col.shape = cap
	col.position.y = 0.95
	add_child(col)

func _setup_visuals() -> void:
	_body_root = Node3D.new()
	add_child(_body_root)

	# 2.5D 纸片感哥特法师长袍主体
	_robe_mesh = MeshInstance3D.new()
	var robe := CylinderMesh.new()
	robe.top_radius = 0.34
	robe.bottom_radius = 0.56
	robe.height = 1.45
	_robe_mesh.mesh = robe
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.20, 0.12, 0.28, 1.0)
	_robe_mesh.material_override = rmat
	_robe_mesh.position.y = 0.75
	_body_root.add_child(_robe_mesh)

	# 标志性歪尖顶邪恶法师帽
	_hat_mesh = MeshInstance3D.new()
	var hat := CylinderMesh.new()
	hat.top_radius = 0.04
	hat.bottom_radius = 0.52
	hat.height = 0.82
	_hat_mesh.mesh = hat
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.14, 0.08, 0.22, 1.0)
	_hat_mesh.material_override = hmat
	_hat_mesh.position = Vector3(0.0, 1.72, 0.0)
	_hat_mesh.rotation_degrees.z = -12.0
	_body_root.add_child(_hat_mesh)

	# 超大号放大镜（贴脸端详时显形！）
	_magnifier_mesh = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.24
	ring.outer_radius = 0.32
	_magnifier_mesh.mesh = ring
	var mmat := StandardMaterial3D.new()
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmat.albedo_color = Color(0.95, 0.82, 0.34, 1.0)
	_magnifier_mesh.material_override = mmat
	_magnifier_mesh.position = Vector3(0.0, 1.15, 0.75)
	_magnifier_mesh.rotation_degrees.x = 90.0
	_magnifier_mesh.visible = false
	_body_root.add_child(_magnifier_mesh)

	# 真实 3D 暖黄提灯聚光灯
	_lantern_light = SpotLight3D.new()
	_lantern_light.light_color = Color(1.0, 0.82, 0.45, 1.0)
	_lantern_light.light_energy = 5.5
	_lantern_light.spot_range = GameConfig.WIZARD_VISION_RANGE + 2.5
	_lantern_light.spot_angle = GameConfig.WIZARD_VISION_HALF_ANGLE_DEG + 4.0
	_lantern_light.position = Vector3(0.0, 1.25, 0.35)
	_lantern_light.rotation_degrees = Vector3(-16.0, 180.0, 0.0)
	_body_root.add_child(_lantern_light)

	# 地面提灯视野锥（清晰可读，让潜行博弈极度直观）
	_vision_cone_mesh = MeshInstance3D.new()
	_vision_cone_mesh.mesh = _build_cone_mesh(GameConfig.WIZARD_VISION_RANGE, GameConfig.WIZARD_VISION_HALF_ANGLE_DEG)
	var vmat := StandardMaterial3D.new()
	vmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	vmat.albedo_color = Color(1.0, 0.84, 0.38, 0.22)
	_vision_cone_mesh.material_override = vmat
	_vision_cone_mesh.position.y = 0.05
	_body_root.add_child(_vision_cone_mesh)

	# 捕蝶网扣下红圈预警（挂在世界坐标，独立更新）
	_net_telegraph_mesh = MeshInstance3D.new()
	var net_disc := CylinderMesh.new()
	net_disc.top_radius = GameConfig.WIZARD_NET_RADIUS
	net_disc.bottom_radius = GameConfig.WIZARD_NET_RADIUS
	net_disc.height = 0.04
	_net_telegraph_mesh.mesh = net_disc
	var nmat := StandardMaterial3D.new()
	nmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nmat.albedo_color = Color(1.0, 0.18, 0.22, 0.48)
	_net_telegraph_mesh.material_override = nmat
	_net_telegraph_mesh.top_level = true
	_net_telegraph_mesh.visible = false
	add_child(_net_telegraph_mesh)

	# 头顶情绪图标（? / ?! / ! / 💫）
	_status_mark = Label3D.new()
	_status_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_status_mark.font_size = 56
	_status_mark.outline_size = 10
	_status_mark.position = Vector3(0.0, 2.45, 0.0)
	_status_mark.text = ""
	add_child(_status_mark)

func _build_cone_mesh(radius: float, half_angle_deg: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 14
	var half_rad := deg_to_rad(half_angle_deg)
	for i in range(steps):
		var a0 := -half_rad + (2.0 * half_rad) * float(i) / float(steps)
		var a1 := -half_rad + (2.0 * half_rad) * float(i + 1) / float(steps)
		var p0 := Vector3.ZERO
		var p1 := Vector3(sin(a0) * radius, 0.0, cos(a0) * radius)
		var p2 := Vector3(sin(a1) * radius, 0.0, cos(a1) * radius)
		st.add_vertex(p0)
		st.add_vertex(p1)
		st.add_vertex(p2)
	return st.commit()

func _physics_process(delta: float) -> void:
	if GameState.is_night_phase or GameState.is_game_finished:
		velocity = Vector3.ZERO
		_net_telegraph_mesh.visible = false
		return

	_lunge_cooldown = maxf(0.0, _lunge_cooldown - delta)
	_check_slip_hazards()

	match state:
		State.PATROL:
			_tick_patrol(delta)
		State.INVESTIGATE:
			_tick_investigate(delta)
		State.SUSPICIOUS:
			_tick_suspicious(delta)
		State.CHASE:
			_tick_chase(delta)
		State.LUNGE_NET:
			_tick_lunge_net(delta)
		State.FACEPLANT:
			_tick_stun_like(delta, true)
		State.SLIPPED:
			_tick_slipped(delta)
		State.POKE_HIDING:
			_tick_stun_like(delta, false)
		State.DAZZLED:
			_tick_stun_like(delta, false)

	_update_visual_feedback(delta)

func _change_state(new_state: int) -> void:
	if state == new_state:
		return
	state = new_state
	_net_telegraph_mesh.visible = (state == State.LUNGE_NET)
	_magnifier_mesh.visible = (state == State.SUSPICIOUS)
	state_changed.emit(state)

func _tick_patrol(delta: float) -> void:
	suspicion = maxf(0.0, suspicion - delta * 0.35)
	if not patrol_points.is_empty():
		var wp := patrol_points[_patrol_idx % patrol_points.size()]
		_move_toward_xz(wp, GameConfig.WIZARD_PATROL_SPEED + (GameState.current_day - 1) * 0.16)
		if global_position.distance_to(wp) < 0.75:
			_patrol_idx = (_patrol_idx + 1) % patrol_points.size()
	_scan_crime_evidence()
	_scan_player(delta)

func _tick_investigate(delta: float) -> void:
	_state_timer -= delta
	_move_toward_xz(_target_pos, GameConfig.WIZARD_INVESTIGATE_SPEED)
	if global_position.distance_to(_target_pos) < 0.9 or _state_timer <= 0.0:
		_change_state(State.PATROL)
	_scan_player(delta)

func _tick_suspicious(delta: float) -> void:
	if player_ref == null or player_ref.is_caught:
		_change_state(State.PATROL)
		return
	# 举着放大镜一步步贴近端详！
	var to_p := player_ref.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()
	if dist > 1.85:
		_move_toward_xz(player_ref.global_position, GameConfig.WIZARD_PATROL_SPEED * 0.85)
	else:
		velocity = Vector3.ZERO
		if dist > 0.01:
			_face_dir(to_p.normalized())

	_state_timer -= delta
	# 如果玩家沉不住气动了、正在偷吃、或者伪装隐蔽度太低 -> 当场识破追捕！
	var moving := player_ref.velocity.length() > 0.45
	if moving or player_ref.is_eating or player_ref.stealth_score < 0.58:
		_enter_chase()
		return

	if _state_timer <= 0.0:
		# 端详结束，老头被完美骗过！
		var msg_key := "wizard_maiden_confused" if player_ref.is_maiden_posing else "wizard_fooled"
		GameState.bubble_requested.emit(GameState.t(msg_key), global_position + Vector3(0, 2.2, 0), Color(0.85, 0.92, 1.0))
		comedic_event.emit("fooled", global_position)
		suspicion = 0.0
		_change_state(State.PATROL)

func _tick_chase(delta: float) -> void:
	if player_ref == null or player_ref.is_caught:
		_change_state(State.PATROL)
		return

	# 如果果冻钻进了桌底小缝 -> 法师趴地上拿法杖乱捅骂街！
	if player_ref.is_in_hiding_spot:
		_state_timer = 1.65
		velocity = Vector3.ZERO
		GameState.bubble_requested.emit(GameState.t("wizard_poke"), global_position + Vector3(0, 2.2, 0), Color(1.0, 0.62, 0.3))
		comedic_event.emit("poke_hiding", global_position)
		_change_state(State.POKE_HIDING)
		return

	var dist := global_position.distance_to(player_ref.global_position)
	if dist > GameConfig.WIZARD_VISION_RANGE * 1.45:
		suspicion = 0.35
		_target_pos = player_ref.global_position
		_state_timer = 3.0
		_change_state(State.INVESTIGATE)
		return

	var chase_spd := GameConfig.WIZARD_CHASE_SPEED + (GameState.current_day - 1) * 0.18
	_move_toward_xz(player_ref.global_position, chase_spd)

	# 靠近后进入 0.35s 扣网前摇（给玩家闪冲骗摔跤的操作爽点！）
	if dist <= 1.75 and _lunge_cooldown <= 0.0:
		_lunge_center = player_ref.global_position
		_lunge_center.y = 0.04
		_net_telegraph_mesh.global_position = _lunge_center
		_state_timer = GameConfig.WIZARD_NET_WINDUP
		velocity = Vector3.ZERO
		_change_state(State.LUNGE_NET)

func _tick_lunge_net(delta: float) -> void:
	velocity = Vector3.ZERO
	_state_timer -= delta
	if _state_timer > 0.0:
		return

	_lunge_cooldown = 1.2
	if player_ref != null and not player_ref.is_caught and not player_ref.is_in_hiding_spot:
		var d := player_ref.global_position.distance_to(_lunge_center)
		if d <= GameConfig.WIZARD_NET_RADIUS:
			# 扣网命中！
			player_ref.enter_caught_state()
			caught_player.emit()
			_state_timer = 1.1
			_change_state(State.PATROL)
			return

	# 一网扣空！法师整个人扑倒摔个狗吃屎！
	_state_timer = GameConfig.WIZARD_FACEPLANT_DURATION
	GameState.bubble_requested.emit(GameState.t("wizard_faceplant"), global_position + Vector3(0, 2.0, 0), Color(1.0, 0.86, 0.35))
	comedic_event.emit("faceplant", global_position)
	_change_state(State.FACEPLANT)

func _tick_slipped(delta: float) -> void:
	_state_timer -= delta
	velocity = _slip_vel
	_slip_vel = _slip_vel.lerp(Vector3.ZERO, minf(1.0, delta * 2.6))
	move_and_slide()
	global_position.y = 0.0
	if _state_timer <= 0.0:
		_change_state(State.PATROL)

func _tick_stun_like(delta: float, is_faceplant: bool) -> void:
	velocity = Vector3.ZERO
	_state_timer -= delta
	if _state_timer <= 0.0:
		if is_faceplant and player_ref != null and not player_ref.is_in_hiding_spot and global_position.distance_to(player_ref.global_position) < 6.0:
			_enter_chase()
		else:
			_change_state(State.PATROL)

func _scan_crime_evidence() -> void:
	for node in get_tree().get_nodes_in_group("crime_evidence"):
		var ev := node as CrimeEvidence
		if ev == null or ev.investigated_by_wizard or ev.is_slippery:
			continue
		if _is_point_in_vision(ev.global_position, 0.9):
			ev.investigated_by_wizard = true
			_target_pos = ev.global_position
			_state_timer = 4.0
			var msg := GameState.t("wizard_footstep") if ev.evidence_type == "footprint" else (GameState.t("wizard_missing") % ev.get_localized_label(GameState.language))
			GameState.bubble_requested.emit(msg, global_position + Vector3(0, 2.3, 0), Color(1.0, 0.72, 0.25))
			comedic_event.emit("found_evidence", ev.global_position)
			_change_state(State.INVESTIGATE)
			return

func _scan_player(delta: float) -> void:
	if player_ref == null or player_ref.is_caught or player_ref.is_in_hiding_spot:
		return
	if not _is_point_in_vision(player_ref.global_position, 1.0):
		return

	# 后期法师戴上魔法单眼镜，识破速度加快；但伪装隐蔽度越高，涨得越慢
	var day_bonus := 1.0 + (GameState.current_day - 1) * 0.10
	var visibility := clampf(1.0 - player_ref.stealth_score, 0.08, 1.0)
	if player_ref.is_eating:
		visibility = 1.0
	suspicion = minf(1.0, suspicion + delta * visibility * 1.45 * day_bonus)

	if suspicion >= 0.45 and player_ref.stealth_score >= 0.58 and not player_ref.is_eating:
		# 怀疑过半且玩家在装死/变色/拟态/美少女 Pose -> 举放大镜贴脸端详！
		_state_timer = GameConfig.WIZARD_INSPECT_DURATION
		GameState.bubble_requested.emit(GameState.t("wizard_inspect"), global_position + Vector3(0, 2.3, 0), Color(1.0, 0.92, 0.42))
		_change_state(State.SUSPICIOUS)
	elif suspicion >= 0.85:
		_enter_chase()

func _enter_chase() -> void:
	suspicion = 1.0
	GameState.bubble_requested.emit(GameState.t("wizard_chase"), global_position + Vector3(0, 2.3, 0), Color(1.0, 0.28, 0.28))
	_change_state(State.CHASE)

func _check_slip_hazards() -> void:
	if state in [State.SLIPPED, State.FACEPLANT, State.DAZZLED]:
		return
	for node in get_tree().get_nodes_in_group("slip_hazards"):
		var hz := node as CrimeEvidence
		if hz == null:
			continue
		if global_position.distance_to(hz.global_position) < 1.15:
			_slip_vel = facing_dir * 7.8
			_state_timer = GameConfig.WIZARD_SLIP_DURATION
			GameState.bubble_requested.emit(GameState.t("wizard_slip"), global_position + Vector3(0, 2.2, 0), Color(0.55, 0.95, 1.0))
			comedic_event.emit("slipped", global_position)
			_change_state(State.SLIPPED)
			return

func on_noise_heard(world_pos: Vector3, radius: float) -> void:
	if state in [State.CHASE, State.LUNGE_NET, State.FACEPLANT, State.SLIPPED, State.DAZZLED]:
		return
	if global_position.distance_to(world_pos) <= radius:
		_target_pos = world_pos
		_state_timer = 3.5
		GameState.bubble_requested.emit(GameState.t("wizard_heard"), global_position + Vector3(0, 2.2, 0), Color(1.0, 0.82, 0.35))
		_change_state(State.INVESTIGATE)

func on_player_skill_pulse(skill_id: String, world_pos: Vector3, radius: float) -> void:
	if global_position.distance_to(world_pos) > radius:
		return
	if skill_id == "crystal_flash":
		_state_timer = 2.4
		GameState.bubble_requested.emit("好晃眼！！/ MY EYES!!", global_position + Vector3(0, 2.2, 0), Color(0.85, 0.65, 1.0))
		comedic_event.emit("dazzled", global_position)
		_change_state(State.DAZZLED)
	elif skill_id == "maiden_pose":
		_state_timer = 2.6
		GameState.bubble_requested.emit(GameState.t("wizard_maiden_confused"), global_position + Vector3(0, 2.3, 0), Color(1.0, 0.65, 0.85))
		comedic_event.emit("dazzled", global_position)
		_change_state(State.DAZZLED)

func _is_point_in_vision(point: Vector3, range_mult: float) -> bool:
	var to_pt := point - global_position
	to_pt.y = 0.0
	var dist := to_pt.length()
	if dist > GameConfig.WIZARD_VISION_RANGE * range_mult or dist < 0.05:
		return false
	var angle := rad_to_deg(facing_dir.angle_to(to_pt.normalized()))
	return angle <= GameConfig.WIZARD_VISION_HALF_ANGLE_DEG

func _move_toward_xz(target: Vector3, speed: float) -> void:
	var diff := target - global_position
	diff.y = 0.0
	if diff.length() < 0.1:
		velocity = Vector3.ZERO
		return
	var dir := diff.normalized()
	_face_dir(dir)
	velocity = dir * speed
	move_and_slide()
	global_position.y = 0.0
	global_position.x = clampf(global_position.x, -10.8, 10.8)
	global_position.z = clampf(global_position.z, -7.0, 7.0)

func _face_dir(dir: Vector3) -> void:
	facing_dir = Vector3(dir.x, 0.0, dir.z).normalized()
	var yaw := atan2(facing_dir.x, facing_dir.z)
	_body_root.rotation.y = yaw

func _update_visual_feedback(delta: float) -> void:
	# 摔倒/劈叉/贴脸端详的肢体喜剧倾角！
	var target_pitch := 0.0
	var target_roll := 0.0
	match state:
		State.SUSPICIOUS:
			target_pitch = 0.35 # 弓腰凑近看
		State.FACEPLANT:
			target_pitch = 1.45 # 整个人脸朝下扑倒！
		State.SLIPPED:
			target_pitch = -1.25 # 四脚朝天劈叉滑倒！
			target_roll = 0.35
		State.POKE_HIDING:
			target_pitch = 0.55 + sin(Time.get_ticks_msec() * 0.025) * 0.18
		State.DAZZLED:
			target_roll = sin(Time.get_ticks_msec() * 0.018) * 0.25

	_body_root.rotation.x = lerpf(_body_root.rotation.x, target_pitch, minf(1.0, delta * 10.0))
	_body_root.rotation.z = lerpf(_body_root.rotation.z, target_roll, minf(1.0, delta * 10.0))

	# 视野锥颜色随警觉态实时变化
	var vmat := _vision_cone_mesh.material_override as StandardMaterial3D
	match state:
		State.CHASE, State.LUNGE_NET:
			vmat.albedo_color = Color(1.0, 0.22, 0.22, 0.34)
			_status_mark.text = "!"
			_status_mark.modulate = Color(1.0, 0.25, 0.25)
		State.SUSPICIOUS, State.INVESTIGATE:
			vmat.albedo_color = Color(1.0, 0.78, 0.22, 0.30)
			_status_mark.text = "?!" if state == State.INVESTIGATE else "?"
			_status_mark.modulate = Color(1.0, 0.88, 0.25)
		State.FACEPLANT, State.SLIPPED, State.DAZZLED:
			vmat.albedo_color = Color(0.55, 0.85, 1.0, 0.14)
			_status_mark.text = "@_@"
			_status_mark.modulate = Color(0.65, 0.92, 1.0)
		State.POKE_HIDING:
			vmat.albedo_color = Color(1.0, 0.55, 0.22, 0.26)
			_status_mark.text = "#@%!"
			_status_mark.modulate = Color(1.0, 0.55, 0.22)
		_:
			vmat.albedo_color = Color(1.0, 0.86, 0.45, 0.20)
			_status_mark.text = ""
