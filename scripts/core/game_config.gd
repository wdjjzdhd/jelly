class_name GameConfig
extends RefCounted

## 全局核心平衡常量、语义色板与中英双语字典（零渲染依赖，无头可测）

const MAX_DAYS: int = 7

## 体型分级：随着天数与进化体积增大，钻缝门槛同步提高
enum SizeTier {
	SMALL = 1,
	MEDIUM = 2,
	LARGE = 3,
}

## 4 大核心基因系
const GENE_SHADOW := "shadow"
const GENE_MIMIC := "mimic"
const GENE_CRYSTAL := "crystal"
const GENE_MAIDEN := "maiden"

const ALL_GENES: Array[String] = [
	GENE_SHADOW,
	GENE_MIMIC,
	GENE_CRYSTAL,
	GENE_MAIDEN,
]

## 阴郁哥特工坊的高对比语义色板（用于变色融合与色差计算）
const PALETTE: Dictionary = {
	"toxic_green": Color(0.24, 0.86, 0.42, 1.0),
	"crimson_rug": Color(0.76, 0.16, 0.24, 1.0),
	"arcane_purple": Color(0.56, 0.26, 0.86, 1.0),
	"parchment_gold": Color(0.84, 0.68, 0.30, 1.0),
	"strawberry_pink": Color(0.95, 0.46, 0.66, 1.0),
	"dark_wood": Color(0.32, 0.22, 0.18, 1.0),
	"shadow_slate": Color(0.18, 0.20, 0.28, 1.0),
}

## 基础操控常量
const BASE_MOVE_SPEED: float = 5.4
const DASH_SPEED: float = 14.5
const DASH_DURATION: float = 0.18
const DASH_COOLDOWN: float = 1.15
const CAMO_MATCH_THRESHOLD: float = 0.28 # 色差低于该值视为完美融景
const CAMO_PARTIAL_THRESHOLD: float = 0.55

## 法师追查参数
const WIZARD_PATROL_SPEED: float = 2.6
const WIZARD_INVESTIGATE_SPEED: float = 3.5
const WIZARD_CHASE_SPEED: float = 4.9
const WIZARD_VISION_RANGE: float = 8.8
const WIZARD_VISION_HALF_ANGLE_DEG: float = 34.0
const WIZARD_NET_WINDUP: float = 0.35
const WIZARD_NET_RADIUS: float = 1.65
const WIZARD_FACEPLANT_DURATION: float = 1.55
const WIZARD_SLIP_DURATION: float = 1.9
const WIZARD_INSPECT_DURATION: float = 2.1

## 每日饱食目标（吃满即可入夜 Shape Up 进化）
static func get_day_goal(day: int) -> int:
	return 85 + (day - 1) * 35

## 根据体积倍率映射体型分级
static func get_size_tier(scale_factor: float) -> int:
	if scale_factor < 1.32:
		return SizeTier.SMALL
	if scale_factor < 1.72:
		return SizeTier.MEDIUM
	return SizeTier.LARGE

## 感知色差（0.0 = 完全一致，~1.73 = 极端反差）
static func color_distance(a: Color, b: Color) -> float:
	var dr := a.r - b.r
	var dg := a.g - b.g
	var db := a.b - b.b
	return sqrt(dr * dr + dg * dg + db * db)

## 计算伪装隐蔽度 [0.0 ~ 1.0]，综合色差、是否静止、是否在阴暗区/拟态
static func compute_stealth_score(
	jelly_color: Color,
	env_color: Color,
	is_moving: bool,
	in_hiding_spot: bool,
	is_mimicking: bool,
	is_maiden_posing: bool
) -> float:
	if in_hiding_spot:
		return 0.96
	if is_mimicking and not is_moving:
		return 0.94
	if is_maiden_posing and not is_moving:
		return 0.88
	var dist := color_distance(jelly_color, env_color)
	var color_match := clampf(1.0 - (dist / 0.85), 0.0, 1.0)
	if is_moving:
		color_match *= 0.42
	return color_match

## 中英双语表（开发默认 zh，Web 打包或按 L 键切换 en）
const TEXTS: Dictionary = {
	"zh": {
		"title": "果冻：塑形大作战",
		"day_fmt": "第 %d / %d 天",
		"hunger_fmt": "今日偷吃进度：%d / %d",
		"size_small": "体型：小（可钻所有缝隙）",
		"size_medium": "体型：中（小缝钻不进！）",
		"size_large": "体型：巨（藏不住了！靠流派破局）",
		"stealth_fmt": "融景隐蔽度：%d%%",
		"controls_hint": "WASD 移动 | 按住 E/左键 偷吃 | 空格/K 闪冲 | Q/右键 吸色 | F 进化技 | L 切语言 | R 重开",
		"eat_hold": "按住 [E / 左键] 偷吃 %s",
		"eat_too_small": "太小了吞不动 %s！只能蹭一小口",
		"hide_stuck": "卡屁股了！体型太大钻不进小缝！",
		"absorb_ok": "吸色成功：%s",
		"struggle_prompt": "被网住了！疯狂连点 [空格 / 左键] 挣脱！(%d/%d)",
		"wizard_patrol": "嗯…我的宝贝们都在吧…",
		"wizard_missing": "？！谁动了我的%s？！",
		"wizard_footstep": "地上怎么有粉红奶油脚印？！",
		"wizard_heard": "刚才是什么咕叽咕叽的声音？！",
		"wizard_inspect": "奇怪…这块东西以前长这样吗？",
		"wizard_fooled": "老眼昏花了…原来是块装饰品",
		"wizard_maiden_confused": "我屋里啥时候多了个半透明美少女？！算了肯定不是偷吃怪…",
		"wizard_chase": "站住！别跑！你这坨实验废料！",
		"wizard_faceplant": "哎哟我的老腰！！扑空了！",
		"wizard_slip": "哇啊啊——谁乱丢肥皂/粘液！！",
		"wizard_poke": "给我出来！别躲在桌子底下！！",
		"wizard_caught": "抓到了！把偷吃的东西吐出来！！",
		"night_title": "夜晚：Shape Up 进化台",
		"night_sub": "根据你今天的偷吃配方，选择明天的进化形态（注意：体型会继续变大！）",
		"btn_evolve": "选择此进化",
		"btn_next_day": "进入明天",
		"btn_restart": "重新开始 7 日挑战",
		"ending_title": "第 7 天终极形态达成！",
		"gene_shadow": "暗影毒液",
		"gene_mimic": "家具拟态",
		"gene_crystal": "晶核暴走",
		"gene_maiden": "禁忌人形",
		"skill_none": "无主动进化技（第 1 晚解锁）",
		"skill_ready": "[F] %s (就绪)",
		"skill_cd": "[F] %s (%.1fs)",
		"color_toxic_green": "毒药绿",
		"color_crimson_rug": "法阵红",
		"color_arcane_purple": "魔晶紫",
		"color_parchment_gold": "古籍黄",
		"color_strawberry_pink": "草莓粉",
		"color_dark_wood": "暗木褐",
		"color_shadow_slate": "阴影灰",
	},
	"en": {
		"title": "JELLY: SHAPE UP!",
		"day_fmt": "DAY %d / %d",
		"hunger_fmt": "FEAST PROGRESS: %d / %d",
		"size_small": "SIZE: SMALL (Fits all gaps)",
		"size_medium": "SIZE: MEDIUM (Too big for small gaps!)",
		"size_large": "SIZE: HUGE (Use evolution skills!)",
		"stealth_fmt": "CAMO STEALTH: %d%%",
		"controls_hint": "WASD Move | Hold E/LMB Eat | Space/K Dash | Q/RMB Absorb Color | F Skill | L Lang | R Restart",
		"eat_hold": "Hold [E / LMB] to devour %s",
		"eat_too_small": "Too small for %s! Nibbling a bite...",
		"hide_stuck": "Butt stuck! Too big for this tiny gap!",
		"absorb_ok": "Absorbed color: %s",
		"struggle_prompt": "CAUGHT! Mash [SPACE / LMB] to break free! (%d/%d)",
		"wizard_patrol": "Hmm... let me check my precious loot...",
		"wizard_missing": "?! WHO ATE MY %s?!",
		"wizard_footstep": "Pink cream footprints on MY floor?!",
		"wizard_heard": "What was that squishy noise?!",
		"wizard_inspect": "Wait... was that shiny lump always there?",
		"wizard_fooled": "Must be my old eyes... just a decoration.",
		"wizard_maiden_confused": "A translucent gothic girl in my lab?! Surely NOT my slime...",
		"wizard_chase": "HOLD IT! YOU ROGUE EXPERIMENT!",
		"wizard_faceplant": "MY BACK!! MISSED AGAIN!",
		"wizard_slip": "WHOA—WHO DROPPED SOAP/SLIME HERE?!",
		"wizard_poke": "GET OUT FROM UNDER THERE!!",
		"wizard_caught": "GOTCHA! SPIT OUT MY STUFF!!",
		"night_title": "NIGHT: SHAPE UP EVOLUTION",
		"night_sub": "Choose your next form based on today's stolen diet (Warning: You grow larger!)",
		"btn_evolve": "SHAPE UP!",
		"btn_next_day": "START NEXT DAY",
		"btn_restart": "PLAY AGAIN",
		"ending_title": "DAY 7 ULTIMATE FORM REACHED!",
		"gene_shadow": "Shadow",
		"gene_mimic": "Mimic",
		"gene_crystal": "Crystal",
		"gene_maiden": "Maiden",
		"skill_none": "No Active Skill (Unlocks Night 1)",
		"skill_ready": "[F] %s (READY)",
		"skill_cd": "[F] %s (%.1fs)",
		"color_toxic_green": "Toxic Green",
		"color_crimson_rug": "Crimson Red",
		"color_arcane_purple": "Arcane Purple",
		"color_parchment_gold": "Parchment Gold",
		"color_strawberry_pink": "Strawberry Pink",
		"color_dark_wood": "Dark Wood",
		"color_shadow_slate": "Shadow Slate",
	},
}

static func t(lang: String, key: String) -> String:
	var table: Dictionary = TEXTS.get(lang, TEXTS["en"])
	return String(table.get(key, key))
