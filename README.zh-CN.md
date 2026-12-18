# 日蚀钟摆

[English](README.md) · **简体中文**

**[在线试玩](https://roguevariable.itch.io/solstice-pendulum)** · [下载](https://github.com/loaff123/solstice-pendulum/releases/latest) · [操作指南](#controls)

在彩窗黄铜星盘上掷出日蚀钟摆，借圣钟奏响五声音阶。等钟摆绕到盾后，再一把收回，击中敌人背部。

![日蚀钟摆标题画面](docs/screenshots/title_zh.png)

## 开始游玩

- **浏览器**　使用支持 WebGL 2 的浏览器打开 [itch.io 页面](https://roguevariable.itch.io/solstice-pendulum)，点击即可游玩 HTML5 版。游戏中随时按 **L** 切换简体中文与英文。
- **Windows 64 位**　解压 `SolsticePendulum-v1.0.0-win64.zip` 后双击 `SolsticePendulum.exe`。网页版压缩包名为 `SolsticePendulum-v1.0.0-web.zip`。可在 [GitHub 发布页](https://github.com/loaff123/solstice-pendulum/releases/latest) 和 itch.io 查看各版本。
- **从源码运行**　克隆仓库，用 Godot 4.7.2 或更高版本打开 `project.godot`。使用 Windows 版 Godot 4.7.2 稳定版时，也可在项目目录运行 `Godot_v4.7.2-stable_win64.exe --path .`。

## 战斗

**投掷连弹，召回背刺。** 按住鼠标左键，时间放慢到 0.22 倍速，瞄准线会预演前两次反弹。松手掷出，随时按右键或 **E** 直线召回。回程可穿盾，从背后命中必定暴击。

**完美接摆。** 在金色圆环内接住返回的钟摆，触发「日耀共鸣」。冲击波会清除来袭弹幕，恢复相位闪避和专注资源，并强化下一次投掷。

**五刻战役与无尽日蚀。** 战役中有四类敌人，分别是 Cinder Mote、Prism Lancer、正面装备镜盾的 Belfry Golem 和 Eclipse Cantor。最后迎战拥有两个阶段的大时计主宰。无尽日蚀模式的难度会随生存时间持续提升。

**九件时计遗物**

每次从三件遗物中选一件，候选来自以下九种。

- Prism Splitter · Quicksilver Tether · Resonant Chime
- Gravity Recall · Chrono Shard · Twin Pendulum
- Vesper Mines · Stained Aegis · Overclocked Mainspring

<a id="controls"></a>

## 操作指南

| 按键 | 操作 |
| --- | --- |
| **WASD** / **↑ ↓ ← →** | 移动持钟者 |
| 鼠标左键 | 按住慢放瞄准，松开发射钟摆 |
| 鼠标右键 / **E** | 强力召回，贯穿背刺 |
| **Space** / **Shift** | 相位闪避，短暂无敌 |
| **Space** / **E** / 鼠标左键或右键 | 金环内完美接摆，触发日耀共鸣 |
| **1** / **2** / **3** 或点击卡片 | 选择时计遗物 |
| **Esc** / **P** | 暂停，调整声音与语言 |
| **L** | 切换语言 |

游戏纪录与声音设置保存在本地的 `user://save.json` 中。

## 实机截图

| 时隙瞄准弹射 | 镜盾试炼激战 |
| :---: | :---: |
| ![时隙瞄准](docs/screenshots/chrono_aim.png) | ![战斗界面](docs/screenshots/combat_hud.png) |
| **彩窗遗物三选一** | **大时计主宰** |
| ![遗物选择](docs/screenshots/relic_draft.png) | ![首领战](docs/screenshots/boss_battle.png) |

## 美术、声音与验证

游戏使用 36 张经超采样生成的程序精灵图、5 个自定义 GLSL 着色器与 29 个合成 WAV 音效。三层自适应配乐以每分钟 108 拍同步播放，交织 D 小调与 D 多利亚调式。时间放慢时，低通滤波器会随之改变声音的明暗。

在 PowerShell 中依次执行以下命令，重新生成并校验素材，运行 1,005 项无界面测试断言，再导出 Windows 版。

```powershell
python -B tools/generate_art.py
python -B tools/generate_audio.py
python -B tools/verify_assets.py

Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/run_tests.gd

Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" "build/SolsticePendulum.exe"
```

## 联合创作

- **Antigravity** — 创意指导、游戏设计、规格与质量验收
- **GPT-6.3-Astra** — 美术流程、音频合成、着色器与 Godot 4.7.2 工程实现

设计与测试记录

`docs/GDD.md` · `docs/ART_AUDIO_SPEC.md` · `docs/DELIVERY_LOG.md` · `docs/QA_REVIEW_M1..M3.md`
