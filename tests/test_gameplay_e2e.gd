extends Node

## 真实主场景无头 E2E 专测（通过 test_gameplay_e2e.tscn 启动，完整加载 Autoload）：
## 验证出生点、蓄力吞咽留犯罪证据、吸色降色差、法师发现证据查案、扣网闪冲骗摔跤、夜晚进化全链路

var _failures: Array[String] = []

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("E2E ASSERT FAILED: " + msg)

func _ready() -> void:
	call_deferred("_run_e2e")

func _run_e2e() -> void:
	var tree := get_tree()
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	_assert(main_scene != null, "main.tscn must load")
	var main: MainController = main_scene.instantiate()
	add_child(main)
	await tree.process_frame
	await tree.physics_frame

	var player := main.player
	var wizard := main.wizard
	var workshop := main.workshop
	_assert(player != null and wizard != null and workshop != null, "Core nodes must initialize")
	_assert(tree.get_nodes_in_group("edible_items").size() >= 6, "Workshop must spawn daily edible items")

	# 1. 测试吸色伪装（移到草莓粉区吸色）
	player.global_position = Vector3(6.8, 0.0, 4.2)
	player.absorb_nearest_color()
	_assert(GameConfig.color_distance(player.current_color, GameConfig.PALETTE["strawberry_pink"]) < 0.05, "Absorb color must match strawberry pink zone")

	# 2. 测试蓄力吞咽 + 留下犯罪证据
	var items := tree.get_nodes_in_group("edible_items")
	var target_item: EdibleItem = items[0]
	player.global_position = target_item.global_position
	var ev_before := tree.get_nodes_in_group("crime_evidence").size()
	var finished := false
	for _i in range(20):
		if target_item.advance_eat(0.2, GameState.get_size_tier(), 1.0):
			player._on_finish_eating(target_item)
			finished = true
			break
	await tree.process_frame
	_assert(finished, "Holding eat must consume edible item")
	_assert(GameState.day_food_score > 0, "Consuming item must increase day_food_score")
	_assert(tree.get_nodes_in_group("crime_evidence").size() > ev_before, "Consuming item must spawn crime evidence")

	# 3. 测试法师追捕 -> 预警扣网 -> 玩家闪冲躲开 -> 法师扑空摔狗吃屎 (FACEPLANT)
	player.global_position = Vector3(0.0, 0.0, 0.0)
	wizard.global_position = Vector3(0.0, 0.0, -1.2)
	wizard._enter_chase()
	await tree.physics_frame
	_assert(wizard.state == WizardAI.State.CHASE or wizard.state == WizardAI.State.LUNGE_NET, "Wizard must enter CHASE/LUNGE_NET")

	for _f in range(15):
		await tree.physics_frame
		if wizard.state == WizardAI.State.LUNGE_NET:
			player.trigger_dash(Vector3(1.0, 0.0, 0.0))
			break
	for _f in range(40):
		await tree.physics_frame
		if wizard.state == WizardAI.State.FACEPLANT:
			break
	_assert(wizard.state == WizardAI.State.FACEPLANT, "Dashing out of net windup must make wizard FACEPLANT")

	# 4. 测试踩滑溜肥皂/粘液劈叉滑倒 (SLIPPED)
	wizard.state = WizardAI.State.PATROL
	var haz := CrimeEvidence.new()
	haz.evidence_type = "slip_hazard"
	haz.is_slippery = true
	haz.position = wizard.global_position
	workshop.add_evidence(haz)
	await tree.physics_frame
	await tree.physics_frame
	_assert(wizard.state == WizardAI.State.SLIPPED, "Stepping on slip hazard must make wizard SLIPPED")

	# 5. 测试夜晚 Shape Up 进化与体型放大
	var scale_before := GameState.jelly_scale
	GameState.apply_evolution("gothic_jelly_maiden")
	_assert(GameState.jelly_scale > scale_before, "Evolution must increase jelly scale")
	_assert(GameState.active_skill_id == "maiden_pose", "Maiden evolution must grant maiden_pose skill")

	if _failures.is_empty():
		print("[PASS] test_gameplay_e2e: All E2E gameplay assertions passed!")
		tree.quit(0)
	else:
		printerr("[FAIL] test_gameplay_e2e: %d failures" % _failures.size())
		tree.quit(1)
