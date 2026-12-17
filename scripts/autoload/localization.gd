extends Node

signal language_changed
const STRINGS := {
	"zh": {
		"wave1": "第一刻  ·  晨钟初鸣", "score": "得分", "chain": "谐振连锁",
		"dash": "相位闪避", "focus": "时隙专注", "slow": "时隙瞄准", "chime": "共鸣！",
		"charged": "日耀蓄能", "catch": "接摆", "crit": "背刺！", "paused": "时钟暂停",
		"continue": "按 Esc 继续", "language": "L  切换至 English",
		"move": "移动", "evade": "闪避 / 接摆", "launch": "按住瞄准，松开发射", "recall": "召回 / 接摆",
		"left": "左键", "right": "右键", "space": "空格", "anchor": "召回",
	},
	"en": {
		"wave1": "Hour I  ·  First Chime", "score": "SCORE", "chain": "Harmonic Chain",
		"dash": "Phase Dash", "focus": "Chrono Focus", "slow": "Chrono Aim", "chime": "CHIME!",
		"charged": "Solar Charged", "catch": "CATCH", "crit": "CRIT!", "paused": "Clock Paused",
		"continue": "Esc to resume", "language": "L  切换至中文",
		"move": "Move", "evade": "Dash / Catch", "launch": "Hold aim, release to fire", "recall": "Recall / Catch",
		"left": "LMB", "right": "RMB", "space": "Space", "anchor": "Recall",
	}
}
var language := "zh"
var serif := SystemFont.new()
var sans := SystemFont.new()

func _ready() -> void:
	serif.font_names = PackedStringArray(["Noto Serif SC", "Noto Sans SC", "Microsoft YaHei UI", "Georgia", "Segoe UI"])
	sans.font_names = PackedStringArray(["Noto Sans SC", "Microsoft YaHei UI", "Segoe UI", "Noto Serif SC"])
	serif.font_weight = 700
	sans.font_weight = 550
	for font in [serif, sans]:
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
