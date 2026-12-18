# 《日蚀钟摆》 · SOLSTICE PENDULUM

> **Launch a tethered Sun-Pendulum across a living stained-glass clockface, chain musical ricochets off bronze Sanctuary Bells, and Snap-Recall it violently through enemy backs in bullet-time.**  
> **在彩窗黄铜星盘中投掷日蚀钟摆，借圣钟奏响五声音阶连弹，并在子弹时间内强力召回、贯穿背刺强敌。**

![Title Screen](docs/screenshots/title_zh.png)

---

## Download & Play / 在线试玩与下载

- **Play in Browser (HTML5 / WebGL2 Click-to-Play):** https://roguevariable.itch.io/solstice-pendulum
- **Windows (x86_64 Standalone) & Web ZIP:** Download `SolsticePendulum-v1.0.0-win64.zip` (or `SolsticePendulum-v1.0.0-web.zip`) from the [GitHub Releases](https://github.com/loaff123/solstice-pendulum/releases/latest) page or itch.io.
- **From Source (Godot 4.7.2+):** Clone this repository and open `project.godot` in Godot `4.7.2-stable` (or run `Godot_v4.7.2-stable_win64.exe --path .`).

---

## Key Features / 核心特色

- **Two-Beat Kinetic Mastery (投掷连弹 × 召回背刺):** Hold **LMB** to enter `0.22×` Chrono Aim with an exact 2-bounce ricochet preview; release to launch; press **RMB / E** at any instant to Snap-Recall the pendulum straight back toward you, cleaving shields and scoring guaranteed Backstab Crits.
- **Perfect Catch → Solar Chime (完美接摆 · 日耀共鸣):** Time **Space / RMB / E / LMB** inside the golden convergence ring to unleash a projectile-clearing Solar Chime shockwave, refund Dash + Chrono Focus, and supercharge your next throw.
- **5-Wave Campaign + Endless Eclipse (五刻战役 + 无尽日蚀):** Face 4 distinct enemy archetypes (*Cinder Mote*, *Prism Lancer*, *Belfry Golem* with frontal Aegis mirror shield, *Eclipse Cantor*) culminating in the two-phase Boss **The Grand Horologist (大时计主宰)**, plus infinite scaling Endless Eclipse mode.
- **9 Transformative Horology Relics (9 件时计遗物):** Draft from *Prism Splitter*, *Quicksilver Tether*, *Resonant Chime*, *Gravity Recall*, *Chrono Shard*, *Twin Pendulum*, *Vesper Mines*, *Stained Aegis*, and *Overclocked Mainspring*.
- **Illuminated Horology Art & Adaptive Cathedral Audio:** 36 supersampled procedural sprites, 5 custom GLSL shaders, 29 synthesized WAV sound effects & 3 synchronized 108 BPM D-minor/Dorian adaptive music stems with live slow-mo low-pass sweep.
- **Full Bilingual UI (简体中文 / English):** Instant live switching via `L` or the Settings menu, with persistent local records & audio settings (`user://save.json`).

---

## Screenshots / 实机截图

| Chrono Aim & Ricochet / 时隙瞄准弹射 | Active Combat / 镜盾试炼激战 |
| :---: | :---: |
| ![Chrono Aim](docs/screenshots/chrono_aim.png) | ![Combat HUD](docs/screenshots/combat_hud.png) |

| Horology Relic Draft / 彩窗遗物三选一 | Boss: The Grand Horologist / 大时计主宰 |
| :---: | :---: |
| ![Relic Draft](docs/screenshots/relic_draft.png) | ![Boss Battle](docs/screenshots/boss_battle.png) |

---

## Controls / 操作指南

| Input | Action (EN) | 操作说明 (中文) |
|---|---|---|
| `WASD` / Arrow Keys | Move Bellbearer | 移动持钟者 |
| Hold `LMB` → Release | Chrono Aim (Slow-Mo) & Launch Pendulum | 按住左键慢放瞄准，松开发射钟摆 |
| `RMB` / `E` | Snap Recall (Backstab Pierce) | 强力召回（贯穿背刺） |
| `Space` / `Shift` | Phase Dash (i-frames) | 相位闪避（无敌帧） |
| `Space` / `RMB` / `E` / `LMB` in gold ring | Perfect Catch → Solar Chime | 完美接摆 → 触发日耀共鸣冲击波 |
| `1` / `2` / `3` or Click | Select Horology Relic | 选择时计遗物 |
| `Esc` / `P` | Pause & Audio/Language Settings | 暂停与音效/语言设置 |
| `L` | Quick Toggle Language (中文 / EN) | 快速切换中英文 |

---

## Automated Verification / 自动化测试与构建

```powershell
# Regenerate all art & audio assets reproducibly
python -B tools/generate_art.py
python -B tools/generate_audio.py
python -B tools/verify_assets.py

# Run 1,005 automated Godot headless assertions
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/run_tests.gd

# Export Windows release
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" "build/SolsticePendulum.exe"
```

---

## Credits

Co-created by **Antigravity** (Creative Direction, Game Design, Specs & QA Gating) and **GPT-6.3-Astra** (Art Pipeline, Audio Synthesis, Shaders & Godot 4.7.2 Engineering). See `docs/GDD.md`, `docs/ART_AUDIO_SPEC.md`, `docs/DELIVERY_LOG.md`, and `docs/QA_REVIEW_M1..M3.md` for full design & QA records.
