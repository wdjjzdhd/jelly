class_name EvolutionData
extends RefCounted

## 4 大基因系多维脑洞进化树 + 6 大终极结局定义（纯数据与纯函数，无头可测）

const FORMS: Dictionary = {
	"base_slime": {
		"id": "base_slime",
		"gene": "none",
		"tier": 0,
		"name_zh": "逃逸实验果冻",
		"name_en": "Escaped Lab Jelly",
		"desc_zh": "刚打翻烧杯逃出来的小果冻，Q弹灵活，什么小缝都能钻。",
		"desc_en": "Tiny bouncy jelly freshly escaped from a beaker. Fits anywhere.",
		"skill_id": "none",
		"skill_name_zh": "无",
		"skill_name_en": "None",
		"scale_add": 0.0,
		"speed_mult": 1.0,
		"dash_mult": 1.0,
		"silhouette": "blob",
		"tint": Color(0.32, 0.92, 0.56, 1.0),
	},
	# --- 1. 暗影毒液系 ---
	"shadow_ooze": {
		"id": "shadow_ooze",
		"gene": GameConfig.GENE_SHADOW,
		"tier": 1,
		"name_zh": "暗影粘液团",
		"name_en": "Shadow Ooze",
		"desc_zh": "按 [F] 喷吐一滩暗影滑溜粘液让法师劈叉，并在 3 秒内强行压扁钻小缝！",
		"desc_en": "Press [F] to spit slippery shadow goo and flatten yourself to squeeze into tiny gaps!",
		"skill_id": "shadow_goo",
		"skill_name_zh": "暗影粘液+压扁",
		"skill_name_en": "Shadow Goo & Flatten",
		"scale_add": 0.16,
		"speed_mult": 1.08,
		"dash_mult": 1.05,
		"silhouette": "shadow_ooze",
		"tint": Color(0.20, 0.78, 0.48, 1.0),
	},
	"abyss_tentacle": {
		"id": "abyss_tentacle",
		"gene": GameConfig.GENE_SHADOW,
		"tier": 2,
		"name_zh": "深渊触须怪",
		"name_en": "Abyss Tentacle Jelly",
		"desc_zh": "强化 [F] 暗影粘液范围，隐蔽度提升，闪冲冷却缩短 25%。",
		"desc_en": "Wider [F] shadow goo, higher stealth, and 25% faster dash cooldown.",
		"skill_id": "shadow_goo",
		"skill_name_zh": "深渊粘液陷阱",
		"skill_name_en": "Abyss Goo Trap",
		"scale_add": 0.22,
		"speed_mult": 1.12,
		"dash_mult": 1.18,
		"silhouette": "abyss_tentacle",
		"tint": Color(0.14, 0.56, 0.42, 1.0),
	},
	# --- 2. 家具拟态系 ---
	"mimic_crate": {
		"id": "mimic_crate",
		"gene": GameConfig.GENE_MIMIC,
		"tier": 1,
		"name_zh": "方正拟态果冻",
		"name_en": "Boxy Mimic Jelly",
		"desc_zh": "按 [F] 原地拟态成魔导箱/古籍，只要不动，法师贴脸端详也认不出你！",
		"desc_en": "Press [F] to shape-shift into a prop crate. Stay still to fool the wizard point-blank!",
		"skill_id": "mimic_prop",
		"skill_name_zh": "家具拟态",
		"skill_name_en": "Prop Mimicry",
		"scale_add": 0.20,
		"speed_mult": 0.98,
		"dash_mult": 1.0,
		"silhouette": "mimic_crate",
		"tint": Color(0.76, 0.62, 0.30, 1.0),
	},
	"living_grimoire": {
		"id": "living_grimoire",
		"gene": GameConfig.GENE_MIMIC,
		"tier": 2,
		"name_zh": "活体大魔导书",
		"name_en": "Living Grimoire",
		"desc_zh": "拟态期间缓慢恢复体能并大幅降低声响，连魔法单眼镜都难识破。",
		"desc_en": "Mimicry silences your footsteps and resists even the wizard's arcane monocle.",
		"skill_id": "mimic_prop",
		"skill_name_zh": "魔导书拟态",
		"skill_name_en": "Grimoire Disguise",
		"scale_add": 0.24,
		"speed_mult": 1.02,
		"dash_mult": 1.05,
		"silhouette": "living_grimoire",
		"tint": Color(0.68, 0.42, 0.84, 1.0),
	},
	# --- 3. 晶核暴走系 ---
	"crystal_breaker": {
		"id": "crystal_breaker",
		"gene": GameConfig.GENE_CRYSTAL,
		"tier": 1,
		"name_zh": "晶化撞角果冻",
		"name_en": "Crystal Ram Jelly",
		"desc_zh": "体型明显变大，但按 [F] 释放晶爆闪光震晕法师，闪冲可撞飞路障！",
		"desc_en": "Grow bigger, but press [F] to flash-stun the wizard and ram through obstacles!",
		"skill_id": "crystal_flash",
		"skill_name_zh": "晶爆震晕",
		"skill_name_en": "Crystal Flash",
		"scale_add": 0.28,
		"speed_mult": 1.05,
		"dash_mult": 1.32,
		"silhouette": "crystal_breaker",
		"tint": Color(0.62, 0.34, 0.96, 1.0),
	},
	"arcane_behemoth": {
		"id": "arcane_behemoth",
		"gene": GameConfig.GENE_CRYSTAL,
		"tier": 2,
		"name_zh": "魔导晶核巨兽",
		"name_en": "Arcane Crystal Behemoth",
		"desc_zh": "不躲了！超远闪冲直接撞翻法师捕网，吞吃任意大件速度翻倍。",
		"desc_en": "No more hiding! Huge dash knocks the wizard back and devours big loot twice as fast.",
		"skill_id": "crystal_flash",
		"skill_name_zh": "超新星晶爆",
		"skill_name_en": "Supernova Flash",
		"scale_add": 0.32,
		"speed_mult": 1.08,
		"dash_mult": 1.48,
		"silhouette": "arcane_behemoth",
		"tint": Color(0.84, 0.28, 0.42, 1.0),
	},
	# --- 4. 禁忌人形系（果冻美少女） ---
	"jelly_twin_tails": {
		"id": "jelly_twin_tails",
		"gene": GameConfig.GENE_MAIDEN,
		"tier": 1,
		"name_zh": "双马尾果冻雏形",
		"name_en": "Twin-Tail Jelly Sprite",
		"desc_zh": "长出了半透明呆毛和双马尾！按 [F] 摆出无辜 Pose 迷惑法师陷入哲学思考。",
		"desc_en": "Grew translucent twin-tails! Press [F] to strike an innocent pose that baffles the wizard.",
		"skill_id": "maiden_pose",
		"skill_name_zh": "装无辜 Pose",
		"skill_name_en": "Innocent Pose",
		"scale_add": 0.22,
		"speed_mult": 1.10,
		"dash_mult": 1.12,
		"silhouette": "jelly_twin_tails",
		"tint": Color(0.98, 0.56, 0.74, 1.0),
	},
	"gothic_jelly_maiden": {
		"id": "gothic_jelly_maiden",
		"gene": GameConfig.GENE_MAIDEN,
		"tier": 2,
		"name_zh": "哥特果冻美少女",
		"name_en": "Gothic Jelly Maiden",
		"desc_zh": "完整半透明哥特小裙子形态！按 [F] 发动闪耀魅惑，让法师原地怀疑人生 3 秒。",
		"desc_en": "Full translucent gothic dress! Press [F] to dazzle the wizard into existential confusion.",
		"skill_id": "maiden_pose",
		"skill_name_zh": "闪耀魅惑",
		"skill_name_en": "Dazzling Charm",
		"scale_add": 0.26,
		"speed_mult": 1.16,
		"dash_mult": 1.22,
		"silhouette": "gothic_jelly_maiden",
		"tint": Color(0.96, 0.42, 0.68, 1.0),
	},
}

## 终极结局（第 7 天结束后根据主导基因结算）
const ENDINGS: Dictionary = {
	GameConfig.GENE_SHADOW: {
		"title_zh": "结局 A：工坊暗影之主",
		"title_en": "ENDING A: LORD OF LAB SHADOWS",
		"desc_zh": "你彻底融进了黑魔法工坊的每一道阴影，法师至今以为家里闹鬼，每天战战兢兢给你上贡魔药。",
		"desc_en": "You merged with every shadow in the lab. The wizard thinks the house is haunted and leaves potions as tribute.",
	},
	GameConfig.GENE_MIMIC: {
		"title_zh": "结局 B：百变拟态家具王",
		"title_en": "ENDING B: KING OF LIVING FURNITURE",
		"desc_zh": "屋里一半的书架、宝箱和魔导书全都是你变的。法师想找一张椅子坐下，结果椅子自己跑去偷吃蛋糕了。",
		"desc_en": "Half the furniture is now you. The wizard tried to sit on a chair and watched it steal his cake.",
	},
	GameConfig.GENE_CRYSTAL: {
		"title_zh": "结局 C：晶核史莱姆大魔王",
		"title_en": "ENDING C: ARCANE CRYSTAL OVERLORD",
		"desc_zh": "你长得比整个炼金台还大，直接一屁股坐碎了法师的捕蝶网，正式接管了这座哥特豪宅！",
		"desc_en": "You grew bigger than the alchemy table, sat on the wizard's net, and claimed the gothic mansion!",
	},
	GameConfig.GENE_MAIDEN: {
		"title_zh": "结局 D：反客为主的果冻美少女",
		"title_en": "ENDING D: THE GOTHIC JELLY MAIDEN",
		"desc_zh": "你完美进化成了半透明哥特果冻美少女！邪恶法师彻底沦陷，自愿交出所有草莓蛋糕并改行当你的管家。",
		"desc_en": "You became a full translucent gothic jelly maiden! The wizard surrendered all strawberry cakes and became your butler.",
	},
}

## 根据当前累计基因和已有形态，动态挑出 3~4 个跨分支进化选项（保证高自由度）
static func build_night_choices(genes: Dictionary, current_day: int, owned_forms: Array[String]) -> Array[Dictionary]:
	var target_tier := 1 if current_day <= 3 else 2
	var sorted_genes := GameConfig.ALL_GENES.duplicate()
	sorted_genes.sort_custom(func(a: String, b: String) -> bool:
		return int(genes.get(a, 0)) > int(genes.get(b, 0))
	)

	var choices: Array[Dictionary] = []
	for gene in sorted_genes:
		var candidate := _pick_form_for_gene(gene, target_tier, owned_forms)
		if not candidate.is_empty():
			choices.append(candidate)
		if choices.size() >= 4:
			break
	return choices

static func _pick_form_for_gene(gene: String, preferred_tier: int, owned_forms: Array[String]) -> Dictionary:
	var fallback: Dictionary = {}
	for form_id in FORMS.keys():
		var f: Dictionary = FORMS[form_id]
		if f["gene"] != gene:
			continue
		if f["tier"] == preferred_tier and not owned_forms.has(form_id):
			return f
		if fallback.is_empty() or int(f["tier"]) > int(fallback.get("tier", 0)):
			fallback = f
	return fallback

static func get_dominant_gene(genes: Dictionary) -> String:
	var best_gene := GameConfig.GENE_SHADOW
	var best_val := -1
	for g in GameConfig.ALL_GENES:
		var v := int(genes.get(g, 0))
		if v > best_val:
			best_val = v
			best_gene = g
	return best_gene
