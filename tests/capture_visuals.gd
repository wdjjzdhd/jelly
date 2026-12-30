extends Node

## 非无头真实图形抓图验证脚本（通过 capture_visuals.tscn 启动，输出至 .scratch/）

func _ready() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var tree := get_tree()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.scratch"))
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	var main: MainController = main_scene.instantiate()
	add_child(main)

	for _i in range(12):
		await tree.process_frame

	# 1. 白盒 2.5D 阴郁工坊实机画面
	await _save_shot("res://.scratch/shot_01_workshop_25d.png")

	# 2. 法师举放大镜贴脸端详 + 搞笑气泡名场面
	main.player.global_position = Vector3(0.0, 0.0, 0.4)
	main.player.absorb_nearest_color()
	main.wizard.global_position = Vector3(0.0, 0.0, -1.6)
	main.wizard._face_dir(Vector3(0.0, 0.0, 1.0))
	main.wizard._change_state(WizardAI.State.SUSPICIOUS)
	GameState.bubble_requested.emit(GameState.t("wizard_inspect"), main.wizard.global_position + Vector3(0, 2.3, 0), Color(1.0, 0.92, 0.42))
	for _i in range(16):
		await tree.process_frame
	await _save_shot("res://.scratch/shot_02_wizard_inspect.png")

	# 3. 夜晚 Shape Up 进化台 4 系卡片界面
	GameState.genes[GameConfig.GENE_MAIDEN] = 55
	GameState.genes[GameConfig.GENE_SHADOW] = 35
	GameState.genes[GameConfig.GENE_MIMIC] = 28
	GameState.genes[GameConfig.GENE_CRYSTAL] = 20
	main.evo_panel.open_night_evolution()
	for _i in range(8):
		await tree.process_frame
	await _save_shot("res://.scratch/shot_03_shape_up_night.png")

	print("[PASS] capture_visuals: Saved 3 screenshots to .scratch/")
	tree.quit(0)

func _save_shot(res_path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(ProjectSettings.globalize_path(res_path))
	if err != OK:
		push_error("Failed to save screenshot: " + res_path)
