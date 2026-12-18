# Solstice Pendulum · 日蚀钟摆

**[Play in your browser · 在线试玩](https://roguevariable.itch.io/solstice-pendulum)** · [Download · 下载](https://github.com/loaff123/solstice-pendulum/releases/latest) · [Controls · 操作指南](#controls)

Throw a tethered Sun-Pendulum across a stained-glass clock face. Play a pentatonic melody as it ricochets off bronze Sanctuary Bells. Once it slips past an enemy’s shield, call it back for a strike from behind.

在彩窗黄铜星盘上掷出日蚀钟摆，借圣钟奏响五声音阶。等钟摆绕到盾后，再一把收回，击中敌人背部。

![Solstice Pendulum title screen · 日蚀钟摆标题画面](docs/screenshots/title_zh.png)

## Play · 开始游玩

- **Browser** — Open the [itch.io page](https://roguevariable.itch.io/solstice-pendulum) in a browser with WebGL 2 and click to start the HTML5 game. Press **L** to switch between English and Simplified Chinese at any time.
- **Windows x86-64** — Extract `SolsticePendulum-v1.0.0-win64.zip` and double-click `SolsticePendulum.exe`. The HTML5 archive is `SolsticePendulum-v1.0.0-web.zip`. See [GitHub Releases](https://github.com/loaff123/solstice-pendulum/releases/latest) and itch.io for builds.
- **Source** — Clone the repository and open `project.godot` in Godot 4.7.2 or newer. With the 4.7.2 stable Windows build, you can also run `Godot_v4.7.2-stable_win64.exe --path .` from the project directory.

- **浏览器**　使用支持 WebGL 2 的浏览器打开 [itch.io 页面](https://roguevariable.itch.io/solstice-pendulum)，点击即可游玩 HTML5 版。游戏中随时按 **L** 切换简体中文与英文。
- **Windows 64 位**　解压 `SolsticePendulum-v1.0.0-win64.zip` 后双击 `SolsticePendulum.exe`。网页版压缩包名为 `SolsticePendulum-v1.0.0-web.zip`。可在 [GitHub 发布页](https://github.com/loaff123/solstice-pendulum/releases/latest) 和 itch.io 查看各版本。
- **从源码运行**　克隆仓库，用 Godot 4.7.2 或更高版本打开 `project.godot`。使用 Windows 版 Godot 4.7.2 稳定版时，也可在项目目录运行 `Godot_v4.7.2-stable_win64.exe --path .`。

## Combat · 战斗

**Aim, ricochet, recall.** Hold the left mouse button to slow time to 0.22× and preview the first two bounces. Release to throw. Right-click or press **E** at any point to pull the pendulum straight back through shields. A hit from behind guarantees a critical strike.

**投掷连弹，召回背刺。** 按住鼠标左键，时间放慢到 0.22 倍速，瞄准线会预演前两次反弹。松手掷出，随时按右键或 **E** 直线召回。回程可穿盾，从背后命中必定暴击。

**Perfect Catch.** Catch the returning pendulum inside the golden ring to trigger Solar Chime. The shockwave clears incoming shots, restores your dash and Chrono Focus, and powers up the next throw.

**完美接摆。** 在金色圆环内接住返回的钟摆，触发「日耀共鸣」。冲击波会清除来袭弹幕，恢复相位闪避和专注资源，并强化下一次投掷。

**Five waves and Endless Eclipse.** Fight Cinder Motes, Prism Lancers, Belfry Golems with frontal mirror shields, and Eclipse Cantors. The campaign ends with a two-phase duel against the Grand Horologist. Endless Eclipse keeps raising the difficulty for as long as you survive.

**五刻战役与无尽日蚀。** 战役中有四类敌人，分别是 Cinder Mote、Prism Lancer、正面装备镜盾的 Belfry Golem 和 Eclipse Cantor。最后迎战拥有两个阶段的大时计主宰。无尽日蚀模式的难度会随生存时间持续提升。

**Nine Horology Relics · 九件时计遗物**

Each time you choose a relic, the game offers three of these nine. 每次从三件遗物中选一件，候选来自以下九种。

- Prism Splitter · Quicksilver Tether · Resonant Chime
- Gravity Recall · Chrono Shard · Twin Pendulum
- Vesper Mines · Stained Aegis · Overclocked Mainspring

<a id="controls"></a>

## Controls · 操作指南

| Input · 按键 | Action | 操作 |
| --- | --- | --- |
| **WASD** / **↑ ↓ ← →** | Move the Bellbearer | 移动持钟者 |
| Left mouse · 鼠标左键 | Hold for Chrono Aim, release to launch | 按住慢放瞄准，松开发射钟摆 |
| Right mouse · 鼠标右键 / **E** | Snap Recall | 强力召回，贯穿背刺 |
| **Space** / **Shift** | Phase Dash with brief invulnerability | 相位闪避，短暂无敌 |
| **Space** / **E** / either mouse button · 鼠标左键或右键 | Perfect Catch inside the gold ring | 金环内完美接摆，触发日耀共鸣 |
| **1** / **2** / **3** or click · 或点击卡片 | Choose a relic | 选择时计遗物 |
| **Esc** / **P** | Pause and change sound or language settings | 暂停，调整声音与语言 |
| **L** | Switch language | 切换语言 |

Records and audio settings are saved locally in `user://save.json`. 游戏纪录与声音设置保存在本地的 `user://save.json` 中。

## Screenshots · 实机截图

| Chrono Aim and ricochet · 时隙瞄准弹射 | Mirror shield battle · 镜盾试炼激战 |
| :---: | :---: |
| ![Chrono Aim](docs/screenshots/chrono_aim.png) | ![Combat HUD](docs/screenshots/combat_hud.png) |
| **Relic draft · 彩窗遗物三选一** | **The Grand Horologist · 大时计主宰** |
| ![Relic draft](docs/screenshots/relic_draft.png) | ![Boss battle](docs/screenshots/boss_battle.png) |

## Art, audio and verification · 美术、声音与验证

The game uses 36 supersampled procedural sprites, five custom GLSL shaders and 29 synthesized WAV effects. Three synchronized music layers share a 108 BPM pulse in D minor and D Dorian. A low-pass filter sweeps across the mix as time slows.

游戏使用 36 张经超采样生成的程序精灵图、5 个自定义 GLSL 着色器与 29 个合成 WAV 音效。三层自适应配乐以每分钟 108 拍同步播放，交织 D 小调与 D 多利亚调式。时间放慢时，低通滤波器会随之改变声音的明暗。

Run these commands in PowerShell to regenerate and check the assets, run 1,005 headless assertions and export the Windows build.

在 PowerShell 中依次执行以下命令，重新生成并校验素材，运行 1,005 项无界面测试断言，再导出 Windows 版。

```powershell
python -B tools/generate_art.py
python -B tools/generate_audio.py
python -B tools/verify_assets.py

Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/run_tests.gd

Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" "build/SolsticePendulum.exe"
```

## Credits · 联合创作

- **Antigravity** — Creative direction, game design, specifications and quality reviews · 创意指导、游戏设计、规格与质量验收
- **GPT-6.3-Astra** — Art pipeline, audio synthesis, shaders and Godot 4.7.2 engineering · 美术流程、音频合成、着色器与 Godot 4.7.2 工程实现

Design and QA records · 设计与测试记录

`docs/GDD.md` · `docs/ART_AUDIO_SPEC.md` · `docs/DELIVERY_LOG.md` · `docs/QA_REVIEW_M1..M3.md`
