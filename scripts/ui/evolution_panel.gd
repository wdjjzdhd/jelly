class_name EvolutionPanel
extends CanvasLayer

## 夜晚 Shape Up 进化台 & 第 7 天多结局结算界面

signal choice_selected(form_id: String)
signal restart_requested()

var _backdrop: ColorRect
var _title_label: Label
var _sub_label: Label
var _cards_row: HBoxContainer
var _ending_box: VBoxContainer
var _ending_title: Label
var _ending_desc: Label
var _restart_btn: Button

func _ready() -> void:
	layer = 20
	visible = false
	_build_ui()

func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.04, 0.03, 0.09, 0.88)
	add_child(_backdrop)

	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.offset_left = -560
	center.offset_right = 560
	center.offset_top = -270
	center.offset_bottom = 270
	center.add_theme_constant_override("separation", 20)
	_backdrop.add_child(center)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 34)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42))
	center.add_child(_title_label)

	_sub_label = Label.new()
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_label.add_theme_font_size_override("font_size", 17)
	_sub_label.add_theme_color_override("font_color", Color(0.84, 0.82, 0.94))
	center.add_child(_sub_label)

	_cards_row = HBoxContainer.new()
	_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_row.add_theme_constant_override("separation", 18)
	center.add_child(_cards_row)

	_ending_box = VBoxContainer.new()
	_ending_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_ending_box.add_theme_constant_override("separation", 18)
	_ending_box.visible = false
	center.add_child(_ending_box)

	_ending_title = Label.new()
	_ending_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_title.add_theme_font_size_override("font_size", 28)
	_ending_title.add_theme_color_override("font_color", Color(1.0, 0.58, 0.78))
	_ending_box.add_child(_ending_title)

	_ending_desc = Label.new()
	_ending_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ending_desc.custom_minimum_size = Vector2(780, 120)
	_ending_desc.add_theme_font_size_override("font_size", 19)
	_ending_box.add_child(_ending_desc)

	_restart_btn = Button.new()
	_restart_btn.custom_minimum_size = Vector2(260, 52)
	_restart_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_restart_btn.pressed.connect(func():
		visible = false
		restart_requested.emit()
	)
	_ending_box.add_child(_restart_btn)

func open_night_evolution() -> void:
	visible = true
	_ending_box.visible = false
	_cards_row.visible = true
	_title_label.text = GameState.t("night_title")
	_sub_label.text = GameState.t("night_sub")

	for c in _cards_row.get_children():
		c.queue_free()

	var choices := EvolutionData.build_night_choices(GameState.genes, GameState.current_day, GameState.owned_forms)
	for form in choices:
		_cards_row.add_child(_make_card(form))

func open_ending() -> void:
	visible = true
	_cards_row.visible = false
	_ending_box.visible = true
	_title_label.text = GameState.t("ending_title")
	_sub_label.text = ""
	var dom := EvolutionData.get_dominant_gene(GameState.genes)
	var ending: Dictionary = EvolutionData.ENDINGS[dom]
	_ending_title.text = String(ending["title_zh"] if GameState.language == "zh" else ending["title_en"])
	_ending_desc.text = String(ending["desc_zh"] if GameState.language == "zh" else ending["desc_en"])
	_restart_btn.text = GameState.t("btn_restart")

func _make_card(form: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(252, 330)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.08, 0.20, 0.96)
	var tint: Color = form.get("tint", Color(0.5, 0.8, 0.9))
	sb.border_color = tint
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(220, 44)
	swatch.color = tint
	vbox.add_child(swatch)

	var name_lbl := Label.new()
	name_lbl.text = String(form["name_zh"] if GameState.language == "zh" else form["name_en"])
	name_lbl.add_theme_font_size_override("font_size", 20)
	name_lbl.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(name_lbl)

	var size_lbl := Label.new()
	size_lbl.text = "+%d%% 体型 / Size" % int(round(float(form["scale_add"]) * 100.0))
	size_lbl.add_theme_font_size_override("font_size", 14)
	size_lbl.add_theme_color_override("font_color", Color(1.0, 0.68, 0.45))
	vbox.add_child(size_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = String(form["desc_zh"] if GameState.language == "zh" else form["desc_en"])
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_lbl.add_theme_font_size_override("font_size", 14)
	vbox.add_child(desc_lbl)

	var btn := Button.new()
	btn.text = GameState.t("btn_evolve")
	btn.custom_minimum_size = Vector2(0, 40)
	var fid := String(form["id"])
	btn.pressed.connect(func():
		visible = false
		choice_selected.emit(fid)
	)
	vbox.add_child(btn)

	return panel
