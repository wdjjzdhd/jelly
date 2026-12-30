class_name MainController
extends Node3D

## 主场景编排器：串联 2.5D 工坊、果冻主角、搞笑法师、透视相机、HUD 与夜晚 Shape Up 进化台

var workshop: WorkshopLevel
var player: JellyPlayer
var wizard: WizardAI
var camera_rig: CameraRig
var hud: GameHUD
var evo_panel: EvolutionPanel

func _ready() -> void:
	GameState.reset_run()

	workshop = WorkshopLevel.new()
	workshop.name = "WorkshopLevel"
	add_child(workshop)

	player = JellyPlayer.new()
	player.name = "JellyPlayer"
	player.position = Vector3(-7.4, 0.0, -3.0)
	player.color_zones = workshop.color_zones
	player.hiding_spots = workshop.hiding_spots
	add_child(player)

	wizard = WizardAI.new()
	wizard.name = "WizardAI"
	wizard.position = Vector3(6.2, 0.0, -1.5)
	wizard.patrol_points = workshop.patrol_points
	wizard.player_ref = player
	add_child(wizard)

	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	camera_rig.target_node = player
	camera_rig.wizard_ref = wizard
	add_child(camera_rig)

	hud = GameHUD.new()
	hud.name = "GameHUD"
	hud.player_ref = player
	hud.camera_ref = camera_rig
	add_child(hud)

	evo_panel = EvolutionPanel.new()
	evo_panel.name = "EvolutionPanel"
	add_child(evo_panel)

	# 信号接线
	player.noise_emitted.connect(wizard.on_noise_heard)
	player.evidence_spawned.connect(workshop.add_evidence)
	player.skill_pulse_triggered.connect(wizard.on_player_skill_pulse)
	wizard.comedic_event.connect(_on_wizard_comedic_event)
	GameState.day_goal_reached.connect(_on_day_goal_reached)
	evo_panel.choice_selected.connect(_on_evolution_chosen)
	evo_panel.restart_requested.connect(_on_restart_run)

	_start_current_day()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_lang"):
		GameState.toggle_language()
	elif event.is_action_pressed("restart_game"):
		_on_restart_run()

func _start_current_day() -> void:
	workshop.spawn_daily_items(GameState.current_day)
	player.position = Vector3(-7.4, 0.0, -3.0)
	player.velocity = Vector3.ZERO
	player.is_caught = false
	player.sync_from_state()
	wizard.position = Vector3(6.2, 0.0, -1.5)
	wizard.suspicion = 0.0
	wizard.state = WizardAI.State.PATROL

func _on_wizard_comedic_event(event_type: String, _pos: Vector3) -> void:
	if event_type in ["faceplant", "slipped", "dazzled"]:
		camera_rig.trigger_shake(0.35)

func _on_day_goal_reached(_day: int) -> void:
	if GameState.current_day >= GameConfig.MAX_DAYS:
		GameState.is_game_finished = true
		evo_panel.open_ending()
	else:
		evo_panel.open_night_evolution()

func _on_evolution_chosen(form_id: String) -> void:
	GameState.apply_evolution(form_id)
	GameState.advance_to_next_day()
	if GameState.is_game_finished:
		evo_panel.open_ending()
	else:
		_start_current_day()

func _on_restart_run() -> void:
	evo_panel.visible = false
	GameState.reset_run()
	_start_current_day()
