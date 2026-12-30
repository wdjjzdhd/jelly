class_name GameHUD
extends CanvasLayer

## 白盒核心交互 HUD：
## - 顶部：Day X/7、今日偷吃进度条、体型分级、4 大基因分布
## - 左下：当前果冻颜色球 + 融景隐蔽度 + 闪冲/主动进化技冷却
## - 中下：按住吞咽进度条 / 被网住挣脱连点条 / 键位提示
## - 3D 空间投影搞笑对话气泡（法师破防吐槽 & 果冻卡屁股提示）

var player_ref: JellyPlayer = null
var camera_ref: Camera3D = null

var _day_label: Label
var _form_label: Label
var _hunger_bar: ProgressBar
var _hunger_label: Label
var _size_label: Label
var _genes_label: Label
var _color_swatch: ColorRect
var _stealth_label: Label
var _skill_label: Label
var _prompt_box: PanelContainer
var _prompt_label: Label
var _prompt_bar: ProgressBar
var _controls_label: Label
var _bubbles_root: Control
var _active_bubbles: Array[Dictionary] = []

func _ready() -> void:
	layer = 10
	_build_ui()
	GameState.state_changed.connect(_refresh_static_hud)
	GameState.bubble_requested.connect(_on_bubble_requested)
	_refresh_static_hud()

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_bubbles_root = Control.new()
	_bubbles_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bubbles_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_bubbles_root)

	# 顶部信息栏
	var top_panel := PanelContainer.new()
	top_panel.position = Vector2(16, 12)
	top_panel.custom_minimum_size = Vector2(640, 96)
	_style_panel(top_panel, Color(0.08, 0.06, 0.14, 0.84))
	root.add_child(top_panel)

	var top_vbox := VBoxContainer.new()
	top_panel.add_child(top_vbox)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 18)
	top_vbox.add_child(row1)

	_day_label = Label.new()
	_day_label.add_theme_font_size_override("font_size", 20)
	_day_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	row1.add_child(_day_label)

	_form_label = Label.new()
	_form_label.add_theme_font_size_override("font_size", 18)
	_form_label.add_theme_color_override("font_color", Color(0.75, 0.96, 0.88))
	row1.add_child(_form_label)

	_size_label = Label.new()
	_size_label.add_theme_font_size_override("font_size", 15)
	_size_label.add_theme_color_override("font_color", Color(0.95, 0.72, 0.55))
	row1.add_child(_size_label)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 12)
	top_vbox.add_child(row2)

	_hunger_label = Label.new()
	_hunger_label.custom_minimum_size = Vector2(190, 0)
	row2.add_child(_hunger_label)

	_hunger_bar = ProgressBar.new()
	_hunger_bar.custom_minimum_size = Vector2(360, 20)
	_hunger_bar.show_percentage = false
	row2.add_child(_hunger_bar)

	_genes_label = Label.new()
	_genes_label.add_theme_font_size_override("font_size", 14)
	_genes_label.add_theme_color_override("font_color", Color(0.84, 0.80, 0.96))
	top_vbox.add_child(_genes_label)

	# 左下角：吸色球 + 伪装隐蔽度 + 进化技状态
	var bl_panel := PanelContainer.new()
	bl_panel.position = Vector2(16, 594)
	bl_panel.custom_minimum_size = Vector2(350, 72)
	_style_panel(bl_panel, Color(0.08, 0.06, 0.14, 0.84))
	root.add_child(bl_panel)

	var bl_hbox := HBoxContainer.new()
	bl_hbox.add_theme_constant_override("separation", 12)
	bl_panel.add_child(bl_hbox)

	_color_swatch = ColorRect.new()
	_color_swatch.custom_minimum_size = Vector2(46, 46)
	bl_hbox.add_child(_color_swatch)

	var bl_vbox := VBoxContainer.new()
	bl_hbox.add_child(bl_vbox)

	_stealth_label = Label.new()
	_stealth_label.add_theme_font_size_override("font_size", 16)
	bl_vbox.add_child(_stealth_label)

	_skill_label = Label.new()
	_skill_label.add_theme_font_size_override("font_size", 14)
	_skill_label.add_theme_color_override("font_color", Color(0.74, 0.88, 1.0))
	bl_vbox.add_child(_skill_label)

	# 中下互动提示条（蓄力偷吃 / 被抓挣脱）
	_prompt_box = PanelContainer.new()
	_prompt_box.position = Vector2(440, 560)
	_prompt_box.custom_minimum_size = Vector2(400, 68)
	_style_panel(_prompt_box, Color(0.12, 0.07, 0.18, 0.92))
	_prompt_box.visible = false
	root.add_child(_prompt_box)

	var pv := VBoxContainer.new()
	_prompt_box.add_child(pv)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 16)
	pv.add_child(_prompt_label)

	_prompt_bar = ProgressBar.new()
	_prompt_bar.custom_minimum_size = Vector2(360, 18)
	_prompt_bar.max_value = 1.0
	_prompt_bar.show_percentage = false
	pv.add_child(_prompt_bar)

	# 底部键位常驻条
	_controls_label = Label.new()
	_controls_label.position = Vector2(16, 684)
	_controls_label.custom_minimum_size = Vector2(1248, 28)
	_controls_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_controls_label.add_theme_font_size_override("font_size", 14)
	_controls_label.add_theme_color_override("font_color", Color(0.86, 0.84, 0.92, 0.88))
	root.add_child(_controls_label)

func _style_panel(panel: PanelContainer, bg: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.45, 0.34, 0.65, 0.85)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)

func _refresh_static_hud() -> void:
	_day_label.text = GameState.t("day_fmt") % [GameState.current_day, GameConfig.MAX_DAYS]
	var form := GameState.get_active_form()
	_form_label.text = String(form["name_zh"] if GameState.language == "zh" else form["name_en"])
	var tier := GameState.get_size_tier()
	var size_key := "size_small" if tier == GameConfig.SizeTier.SMALL else ("size_medium" if tier == GameConfig.SizeTier.MEDIUM else "size_large")
	_size_label.text = GameState.t(size_key)

	_hunger_label.text = GameState.t("hunger_fmt") % [GameState.day_food_score, GameState.day_goal]
	_hunger_bar.max_value = GameState.day_goal
	_hunger_bar.value = GameState.day_food_score

	_genes_label.text = "%s:%d  |  %s:%d  |  %s:%d  |  %s:%d" % [
		GameState.t("gene_shadow"), int(GameState.genes[GameConfig.GENE_SHADOW]),
		GameState.t("gene_mimic"), int(GameState.genes[GameConfig.GENE_MIMIC]),
		GameState.t("gene_crystal"), int(GameState.genes[GameConfig.GENE_CRYSTAL]),
		GameState.t("gene_maiden"), int(GameState.genes[GameConfig.GENE_MAIDEN]),
	]
	_controls_label.text = GameState.t("controls_hint")

func _process(delta: float) -> void:
	if player_ref != null:
		_color_swatch.color = player_ref.current_color
		var pct := int(round(player_ref.stealth_score * 100.0))
		_stealth_label.text = GameState.t("stealth_fmt") % pct
		_stealth_label.add_theme_color_override("font_color", Color(0.45, 0.96, 0.65) if pct >= 65 else Color(1.0, 0.72, 0.45))

		var form := GameState.get_active_form()
		var sname := String(form["skill_name_zh"] if GameState.language == "zh" else form["skill_name_en"])
		if GameState.active_skill_id == "none":
			_skill_label.text = GameState.t("skill_none")
		elif player_ref.skill_cooldown_left <= 0.01:
			_skill_label.text = GameState.t("skill_ready") % sname
		else:
			_skill_label.text = GameState.t("skill_cd") % [sname, player_ref.skill_cooldown_left]

		if player_ref.is_caught:
			_prompt_box.visible = true
			_prompt_label.text = GameState.t("struggle_prompt") % [player_ref.struggle_clicks, player_ref.struggle_required]
			_prompt_bar.value = float(player_ref.struggle_clicks) / float(player_ref.struggle_required)
		elif player_ref.nearest_edible != null:
			_prompt_box.visible = true
			var nm := player_ref.nearest_edible.get_localized_name(GameState.language)
			if GameState.get_size_tier() < player_ref.nearest_edible.required_size_tier:
				_prompt_label.text = GameState.t("eat_too_small") % nm
			else:
				_prompt_label.text = GameState.t("eat_hold") % nm
			_prompt_bar.value = player_ref.nearest_edible.eat_progress
		else:
			_prompt_box.visible = false

	_update_bubbles(delta)

func _on_bubble_requested(text: String, world_pos: Vector3, color: Color) -> void:
	var panel := PanelContainer.new()
	_style_panel(panel, Color(0.08, 0.06, 0.14, 0.90))
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", color)
	panel.add_child(lbl)
	_bubbles_root.add_child(panel)
	_active_bubbles.append({
		"node": panel,
		"world_pos": world_pos,
		"life": 2.3,
	})

func _update_bubbles(delta: float) -> void:
	for i in range(_active_bubbles.size() - 1, -1, -1):
		var b: Dictionary = _active_bubbles[i]
		b["life"] = float(b["life"]) - delta
		var panel: PanelContainer = b["node"]
		if float(b["life"]) <= 0.0:
			panel.queue_free()
			_active_bubbles.remove_at(i)
			continue
		if camera_ref != null:
			var wp: Vector3 = b["world_pos"]
			wp.y += delta * 0.25
			b["world_pos"] = wp
			if not camera_ref.is_position_behind(wp):
				var sp := camera_ref.unproject_position(wp)
				panel.position = Vector2(clampf(sp.x - panel.size.x * 0.5, 16.0, 1264.0 - panel.size.x), clampf(sp.y - 36.0, 108.0, 520.0))
