extends Node

## 全局游戏状态（Autoload: GameState）
## 管理 7 日昼夜流转、基因累积、体型增长、技能解锁与中英双语切换

signal state_changed
signal day_goal_reached(day: int)
signal language_changed(lang: String)
signal evolution_applied(form_data: Dictionary)
signal bubble_requested(text: String, world_pos: Vector3, color: Color)

var language: String = "zh"
var current_day: int = 1
var day_food_score: int = 0
var day_goal: int = GameConfig.get_day_goal(1)
var is_night_phase: bool = false
var is_game_finished: bool = false

var genes: Dictionary = {
	GameConfig.GENE_SHADOW: 0,
	GameConfig.GENE_MIMIC: 0,
	GameConfig.GENE_CRYSTAL: 0,
	GameConfig.GENE_MAIDEN: 0,
}

var owned_forms: Array[String] = ["base_slime"]
var active_form_id: String = "base_slime"
var active_skill_id: String = "none"
var jelly_scale: float = 1.0
var speed_multiplier: float = 1.0
var dash_multiplier: float = 1.0
var caught_count: int = 0

## 肚子里尚未完全消化的战利品队列（被法师抓到摇晃时会震吐出来！）
var stomach_loot: Array[Dictionary] = []

func reset_run() -> void:
	current_day = 1
	day_food_score = 0
	day_goal = GameConfig.get_day_goal(1)
	is_night_phase = false
	is_game_finished = false
	genes = {
		GameConfig.GENE_SHADOW: 0,
		GameConfig.GENE_MIMIC: 0,
		GameConfig.GENE_CRYSTAL: 0,
		GameConfig.GENE_MAIDEN: 0,
	}
	owned_forms = ["base_slime"]
	active_form_id = "base_slime"
	active_skill_id = "none"
	jelly_scale = 1.0
	speed_multiplier = 1.0
	dash_multiplier = 1.0
	caught_count = 0
	stomach_loot.clear()
	state_changed.emit()

func toggle_language() -> void:
	language = "en" if language == "zh" else "zh"
	language_changed.emit(language)
	state_changed.emit()

func t(key: String) -> String:
	return GameConfig.t(language, key)

func get_size_tier() -> int:
	return GameConfig.get_size_tier(jelly_scale)

func get_active_form() -> Dictionary:
	return EvolutionData.FORMS.get(active_form_id, EvolutionData.FORMS["base_slime"])

func record_eaten_item(item_name_zh: String, item_name_en: String, nutrition: int, gene: String, gene_amount: int, item_color: Color) -> void:
	day_food_score += nutrition
	if genes.has(gene):
		genes[gene] = int(genes[gene]) + gene_amount
	stomach_loot.append({
		"name_zh": item_name_zh,
		"name_en": item_name_en,
		"nutrition": nutrition,
		"gene": gene,
		"gene_amount": gene_amount,
		"color": item_color,
	})
	if stomach_loot.size() > 6:
		stomach_loot.pop_front()
	state_changed.emit()
	if not is_night_phase and day_food_score >= day_goal:
		is_night_phase = true
		day_goal_reached.emit(current_day)

## 被法师抓到狠狠摇晃，震吐出 1~2 件未消化物品
func shake_out_stomach_loot(max_count: int = 2) -> Array[Dictionary]:
	caught_count += 1
	var dropped: Array[Dictionary] = []
	for _i in range(max_count):
		if stomach_loot.is_empty():
			break
		var item: Dictionary = stomach_loot.pop_back()
		day_food_score = maxi(0, day_food_score - int(item.get("nutrition", 10)))
		dropped.append(item)
	state_changed.emit()
	return dropped

func apply_evolution(form_id: String) -> void:
	var form_data: Dictionary = EvolutionData.FORMS.get(form_id, {})
	if form_data.is_empty():
		return
	active_form_id = form_id
	if not owned_forms.has(form_id):
		owned_forms.append(form_id)
	active_skill_id = String(form_data.get("skill_id", "none"))
	# 每次进化体型都会变大（核心张力！）
	jelly_scale = minf(2.25, jelly_scale + float(form_data.get("scale_add", 0.18)))
	speed_multiplier = float(form_data.get("speed_mult", 1.0))
	dash_multiplier = float(form_data.get("dash_mult", 1.0))
	stomach_loot.clear()
	evolution_applied.emit(form_data)
	state_changed.emit()

func advance_to_next_day() -> void:
	if current_day >= GameConfig.MAX_DAYS:
		is_game_finished = true
		is_night_phase = true
		state_changed.emit()
		return
	current_day += 1
	day_food_score = 0
	day_goal = GameConfig.get_day_goal(current_day)
	is_night_phase = false
	state_changed.emit()
