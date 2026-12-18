extends Node

signal language_changed
# The vertical bar marks a deliberate line break shared by cards and tooltips.
const STRINGS := {
	"zh": {
		"wave1": "第一刻  ·  晨钟初鸣", "score": "得分", "chain": "谐振连锁",
		"wave2": "第二刻  ·  镜盾试炼", "wave3": "第三刻  ·  咏者回廊",
		"wave4": "第四刻  ·  齿轮狂潮", "wave5": "终刻  ·  大时计主宰",
		"endless": "无尽日蚀", "remaining": "剩余敌人", "cleared": "本刻完成",
		"exposed": "核心暴露", "fractured": "破碎表盘", "cracks": "破甲",
		"armor_break": "破甲！",
		"boss_hint": "敲响全部圣钟，或召回背刺 3 次",
		"damage_bonus": "首领受到的伤害提高 50%",
		"draft": "时计遗物", "draft_hint": "点击卡片或按 1、2、3 键，选择一件遗物",
		"start_run": "开始征程", "language_button": "语言：中文", "settings": "音效设置",
		"quit_game": "退出游戏", "records": "最佳纪录", "best_score": "最高得分",
		"best_wave": "最高刻数", "victories": "累计凯旋", "resume": "继续游戏",
		"restart": "重新开始", "master_volume": "主音量", "bgm_volume": "音乐音量",
		"sfx_volume": "音效音量", "shake_on": "震屏效果：开", "shake_off": "震屏效果：关",
		"title": "返回主界面", "close": "返回", "waves_cleared": "通过刻数",
		"final_score": "最终得分", "backstabs": "召回背刺", "elapsed": "用时",
		"new_best": "新纪录！", "relics": "已获遗物",
		"victory": "日蚀平息 · 凯旋", "defeat": "钟摆停驻 · 陨落", "best_chain": "最高谐振连锁",
		"perfects": "完美接摆", "retry": "再来一局", "beyond": "进入无尽日蚀",
		"confirm": "回车或点击继续", "owned": "已获遗物",
		"prism_splitter": "棱镜分身",
		"prism_splitter_effect": "每次投掷首次撞墙或击钟，|都会分出一枚回声钟摆。|伤害为 55%，可弹射 2 次。",
		"quicksilver_tether": "水银光链",
		"quicksilver_tether_effect": "钟摆飞行或锚定时，|光链每秒造成 18 点伤害，|并使敌人减速 25%。",
		"resonant_chime": "共鸣圣钟",
		"resonant_chime_effect": "共鸣冲击波半径增加 45%，|伤害增加 18 点。|每两次完美接摆恢复 1 颗心。",
		"gravity_recall": "引力回响",
		"gravity_recall_effect": "召回钟摆时产生引力漩涡，|将周围 165 像素内的敌人|拉向钟摆的回程轨迹。",
		"chrono_shard": "时隙水晶",
		"chrono_shard_effect": "专注上限增加 50%，|恢复速度提高 60%。|连锁 ×3 起，伤害提高 35%。",
		"twin_pendulum": "双生钟摆",
		"twin_pendulum_effect": "双摆各造成 72% 的伤害。|左键交替发射，|右键同时召回。",
		"vesper_mines": "暮星雷印",
		"vesper_mines_effect": "撞墙或击钟留下雷印，|最多 6 枚。召回或共鸣引爆|雷印，每枚造成 28 点伤害。",
		"stained_aegis": "彩窗圣盾",
		"stained_aegis_effect": "抵挡一次伤害并释放共鸣。|圣盾每 14 秒恢复，|每刻结束时立即补满。",
		"overclocked_spring": "超频发条",
		"overclocked_spring_effect": "钟摆初速提高 35%，|弹射次数增加 2 次，|闪避冷却时间缩短 25%。",
		"repair": "金缮", "repair_effect": "修补破裂的瓷心，|立即恢复 2 颗心。",
		"tempo": "急板", "tempo_effect": "本局余下时间内，|伤害提高 10%。",
		"heart": "瓷心", "heart_effect": "生命上限增加 1 颗心，|并立即恢复 1 颗心。",
		"dash": "相位闪避", "focus": "时隙专注", "slow": "时隙瞄准", "chime": "共鸣！",
		"charged": "日耀蓄能", "catch": "接摆", "crit": "背刺！", "paused": "时钟暂停",
		"continue": "按 Esc 继续", "language": "L  切换至 English",
		"move": "移动", "evade": "闪避 / 接摆", "launch": "按住瞄准，松开发射", "recall": "召回 / 接摆",
		"left": "左键", "right": "右键", "space": "空格", "anchor": "召回",
	},
	"en": {
		"wave1": "Hour I  ·  First Chime", "score": "SCORE", "chain": "Harmonic Chain",
		"wave2": "Hour II  ·  Aegis Trial", "wave3": "Hour III  ·  Cantor Choir",
		"wave4": "Hour IV  ·  Clockwork Surge", "wave5": "The Grand Horologist",
		"endless": "Endless Eclipse", "remaining": "Foes", "cleared": "Hour Complete",
		"exposed": "Exposed Core", "fractured": "Fractured Dial", "cracks": "Armor Break",
		"armor_break": "EXPOSED!",
		"boss_hint": "Ring all bells or land 3 backstabs",
		"damage_bonus": "The boss takes 50% more damage",
		"draft": "Horology Relics", "draft_hint": "Click a card or press 1, 2 or 3 to choose a relic",
		"start_run": "Start Run", "language_button": "Language: English", "settings": "Audio & Settings",
		"quit_game": "Quit", "records": "Best Record", "best_score": "Best Score",
		"best_wave": "Best Wave", "victories": "Total Victories", "resume": "Resume",
		"restart": "Restart Run", "master_volume": "Master", "bgm_volume": "BGM",
		"sfx_volume": "SFX", "shake_on": "Screen Shake: ON", "shake_off": "Screen Shake: OFF",
		"title": "Return to Title", "close": "Back", "waves_cleared": "Waves Cleared",
		"final_score": "Final Score", "backstabs": "Recall Backstabs", "elapsed": "Elapsed Time",
		"new_best": "NEW BEST!", "relics": "Acquired Relics",
		"victory": "ECLIPSE QUELLED · VICTORY", "defeat": "PENDULUM STILLED · DEFEAT", "best_chain": "Peak Harmonic Chain",
		"perfects": "Perfect Catches", "retry": "Play Again", "beyond": "Continue Endless",
		"confirm": "Press Enter or click to continue", "owned": "Relics",
		"prism_splitter": "Prism Splitter",
		"prism_splitter_effect": "First wall or bell hit per|throw creates a 2-bounce|echo with 55% damage.",
		"quicksilver_tether": "Quicksilver Tether",
		"quicksilver_tether_effect": "While flying or anchored,|the tether deals 18 DPS|and slows enemies by 25%.",
		"resonant_chime": "Resonant Chime",
		"resonant_chime_effect": "Solar Chime gains 45% radius|and 18 damage. Every two|Perfect Catches heal 1 heart.",
		"gravity_recall": "Gravity Recall",
		"gravity_recall_effect": "Snap Recall pulls enemies|within 165 pixels toward|the returning pendulum.",
		"chrono_shard": "Chrono Shard",
		"chrono_shard_effect": "Gain 50% more Focus and|60% faster recharge. Chains|of ×3 or more add 35% damage.",
		"twin_pendulum": "Twin Pendulum",
		"twin_pendulum_effect": "Alternate two pendulums|at 72% damage each. Recall|brings them both back.",
		"vesper_mines": "Vesper Mines",
		"vesper_mines_effect": "Wall and bell hits plant up to|6 mines. Recall or Chime sets|them off for 28 damage each.",
		"stained_aegis": "Stained Aegis",
		"stained_aegis_effect": "Block a hit and trigger Chime.|The barrier returns after|14 s or when the wave ends.",
		"overclocked_spring": "Overclocked Mainspring",
		"overclocked_spring_effect": "Throws gain 35% speed and|2 more bounces. Cut Dash|cooldown by 25%.",
		"repair": "Kintsugi", "repair_effect": "Mend the porcelain.|Recover 2 hearts now.",
		"tempo": "Allegro", "tempo_effect": "Deal 10% more damage for|the rest of this run.",
		"heart": "Porcelain Heart", "heart_effect": "Gain 1 maximum heart|and recover 1 heart now.",
		"dash": "Phase Dash", "focus": "Chrono Focus", "slow": "Chrono Aim", "chime": "CHIME!",
		"charged": "Solar Charged", "catch": "CATCH", "crit": "CRIT!", "paused": "Clock Paused",
		"continue": "Esc to resume", "language": "L  切换至中文",
		"move": "Move", "evade": "Dash / Catch", "launch": "Hold aim, release to fire", "recall": "Recall / Catch",
		"left": "LMB", "right": "RMB", "space": "Space", "anchor": "Recall",
	}
}
var language := "zh"
var serif: FontFile
var sans: FontFile

func _ready() -> void:
	# Autoloads are parsed before a fresh project imports its font resources.
	serif = load("res://assets/fonts/noto_serif_sc.ttf")
	sans = load("res://assets/fonts/noto_sans_sc.ttf")
	# Match the browser's portable repertoire on desktop, including in tests.
	for font in [serif, sans]:
		font.allow_system_fallback = false
		font.hinting = TextServer.HINTING_LIGHT
		font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY

func set_language(code: String) -> void:
	if STRINGS.has(code) and code != language:
		language = code
		language_changed.emit()

func toggle() -> void:
	set_language("en" if language == "zh" else "zh")

func get_text(key: String) -> String:
	return STRINGS[language].get(key, key)
