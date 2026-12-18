# Solstice Pendulum

**English** · [简体中文](README.zh-CN.md)

**[Play in your browser](https://roguevariable.itch.io/solstice-pendulum)** · [Download](https://github.com/loaff123/solstice-pendulum/releases/latest) · [Controls](#controls)

Throw a tethered Sun-Pendulum across a stained-glass clock face. Play a pentatonic melody as it ricochets off bronze Sanctuary Bells. Once it slips past an enemy’s shield, call it back for a strike from behind.

![Solstice Pendulum title screen](docs/screenshots/title_zh.png)

## Play

- **Browser** — Open the [itch.io page](https://roguevariable.itch.io/solstice-pendulum) in a browser with WebGL 2 and click to start the HTML5 game. Press **L** to switch between English and Simplified Chinese at any time.
- **Windows x86-64** — Extract `SolsticePendulum-v1.0.0-win64.zip` and double-click `SolsticePendulum.exe`. The HTML5 archive is `SolsticePendulum-v1.0.0-web.zip`. See [GitHub Releases](https://github.com/loaff123/solstice-pendulum/releases/latest) and itch.io for builds.
- **Source** — Clone the repository and open `project.godot` in Godot 4.7.2 or newer. With the 4.7.2 stable Windows build, you can also run `Godot_v4.7.2-stable_win64.exe --path .` from the project directory.

## Combat

**Aim, ricochet, recall.** Hold the left mouse button to slow time to 0.22× and preview the first two bounces. Release to throw. Right-click or press **E** at any point to pull the pendulum straight back through shields. A hit from behind guarantees a critical strike.

**Perfect Catch.** Catch the returning pendulum inside the golden ring to trigger Solar Chime. The shockwave clears incoming shots, restores your dash and Chrono Focus, and powers up the next throw.

**Five waves and Endless Eclipse.** Fight Cinder Motes, Prism Lancers, Belfry Golems with frontal mirror shields, and Eclipse Cantors. The campaign ends with a two-phase duel against the Grand Horologist. Endless Eclipse keeps raising the difficulty for as long as you survive.

**Nine Horology Relics**

Each time you choose a relic, the game offers three of these nine.

- Prism Splitter · Quicksilver Tether · Resonant Chime
- Gravity Recall · Chrono Shard · Twin Pendulum
- Vesper Mines · Stained Aegis · Overclocked Mainspring

<a id="controls"></a>

## Controls

| Input | Action |
| --- | --- |
| **WASD** / **↑ ↓ ← →** | Move the Bellbearer |
| Left mouse | Hold for Chrono Aim, release to launch |
| Right mouse / **E** | Snap Recall |
| **Space** / **Shift** | Phase Dash with brief invulnerability |
| **Space** / **E** / either mouse button | Perfect Catch inside the gold ring |
| **1** / **2** / **3** or click | Choose a relic |
| **Esc** / **P** | Pause and change sound or language settings |
| **L** | Switch language |

Records and audio settings are saved locally in `user://save.json`.

## Screenshots

| Chrono Aim and ricochet | Mirror shield battle |
| :---: | :---: |
| ![Chrono Aim](docs/screenshots/chrono_aim.png) | ![Combat HUD](docs/screenshots/combat_hud.png) |
| **Relic draft** | **The Grand Horologist** |
| ![Relic draft](docs/screenshots/relic_draft.png) | ![Boss battle](docs/screenshots/boss_battle.png) |

## Art, audio and verification

The game uses 36 supersampled procedural sprites, five custom GLSL shaders and 29 synthesized WAV effects. Three synchronized music layers share a 108 BPM pulse in D minor and D Dorian. A low-pass filter sweeps across the mix as time slows.

Run these commands in PowerShell to regenerate and check the assets, run 1,005 headless assertions and export the Windows build.

```powershell
python -B tools/generate_art.py
python -B tools/generate_audio.py
python -B tools/verify_assets.py

Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/run_tests.gd

Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" "build/SolsticePendulum.exe"
```

## Credits

- **Antigravity** — Creative direction, game design, specifications and quality reviews
- **GPT-6.3-Astra** — Art pipeline, audio synthesis, shaders and Godot 4.7.2 engineering

Design and QA records

`docs/GDD.md` · `docs/ART_AUDIO_SPEC.md` · `docs/DELIVERY_LOG.md` · `docs/QA_REVIEW_M1..M3.md`
