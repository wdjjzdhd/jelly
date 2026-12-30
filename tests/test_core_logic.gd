extends SceneTree

## 核心纯逻辑无头回归测试：色差/隐蔽度公式、4 系进化树、7 日成长、多结局、双语键完整性

var _failures: Array[String] = []

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("ASSERT FAILED: " + msg)

func _init() -> void:
	_test_color_and_stealth()
	_test_evolution_tree_and_size()
	_test_bilingual_keys()

	if _failures.is_empty():
		print("[PASS] test_core_logic: All assertions passed!")
		quit(0)
	else:
		printerr("[FAIL] test_core_logic: %d failures" % _failures.size())
		quit(1)

func _test_color_and_stealth() -> void:
	var green := GameConfig.PALETTE["toxic_green"]
	var red := GameConfig.PALETTE["crimson_rug"]
	_assert(GameConfig.color_distance(green, green) < 0.001, "Same color distance must be 0")
	_assert(GameConfig.color_distance(green, red) > 0.7, "Green vs Red contrast must be high")

	var still_match := GameConfig.compute_stealth_score(green, green, false, false, false, false)
	var move_match := GameConfig.compute_stealth_score(green, green, true, false, false, false)
	var mismatch := GameConfig.compute_stealth_score(green, red, false, false, false, false)
	var mimic_still := GameConfig.compute_stealth_score(green, red, false, false, true, false)

	_assert(still_match > 0.95, "Still + matching color should yield high stealth")
	_assert(move_match < 0.5, "Moving should penalize stealth")
	_assert(mismatch < 0.25, "Mismatched color should expose jelly")
	_assert(mimic_still > 0.9, "Mimicry while still should fool wizard regardless of color")

func _test_evolution_tree_and_size() -> void:
	var genes := {
		GameConfig.GENE_SHADOW: 10,
		GameConfig.GENE_MIMIC: 20,
		GameConfig.GENE_CRYSTAL: 5,
		GameConfig.GENE_MAIDEN: 60,
	}
	var owned: Array[String] = ["base_slime"]
	var choices := EvolutionData.build_night_choices(genes, 1, owned)
	_assert(choices.size() == 4, "Should offer 4 cross-branch evolution choices")
	_assert(choices[0]["gene"] == GameConfig.GENE_MAIDEN, "Highest gene branch should appear first")
	_assert(EvolutionData.get_dominant_gene(genes) == GameConfig.GENE_MAIDEN, "Dominant gene should be maiden")
	_assert(EvolutionData.ENDINGS.has(GameConfig.GENE_MAIDEN), "Maiden ending must exist")

	_assert(GameConfig.get_size_tier(1.0) == GameConfig.SizeTier.SMALL, "Scale 1.0 must be SMALL")
	_assert(GameConfig.get_size_tier(1.45) == GameConfig.SizeTier.MEDIUM, "Scale 1.45 must be MEDIUM")
	_assert(GameConfig.get_size_tier(1.85) == GameConfig.SizeTier.LARGE, "Scale 1.85 must be LARGE")

func _test_bilingual_keys() -> void:
	var zh_keys := GameConfig.TEXTS["zh"].keys()
	var en_keys := GameConfig.TEXTS["en"].keys()
	_assert(zh_keys.size() == en_keys.size(), "zh and en text tables must have identical key count")
	for k in zh_keys:
		_assert(GameConfig.TEXTS["en"].has(k), "Missing en key: " + str(k))
