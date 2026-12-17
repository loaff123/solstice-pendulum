# Findings & Decisions

## Requirements

- Collaborate with **GPT-6.3-Astra** to create a complete game inside `c:\Users\X\Desktop\NewGame2`.
- **Antigravity (Producer / Creative Director / QA Gatekeeper)** owns: creative concept pitching (`创意立项`), requirement breakdown (`拆解需求`), and acceptance / rejection (`验收或者打回`).
- **GPT-6.3-Astra (Art / Audio / Code / Godot Engineer)** owns: art, audio, code, and Godot project construction inside `c:\Users\X\Desktop\NewGame2`.
- Use **persistent mode** and **ultra reasoning effort** for GPT-6.3-Astra.
- Do **not** ask the user any questions; deliver the finished result directly.

## Research Findings

- **Workspace**: `c:\Users\X\Desktop\NewGame2` started completely empty; initialized as a Git repo.
- **Godot Installation**: `D:\DevTools\Godot\4.7.2\Godot_v4.7.2-stable_win64.exe` and `Godot_v4.7.2-stable_win64_console.exe` (`4.7.2.stable.official.ed1daf0bf`). Export templates (`windows_debug_x86_64.exe`, `windows_release_x86_64.exe`) are already present in `D:\DevTools\Godot\4.7.2\templates\`.
- **Codex CLI & GPT-6.3-Astra**:
  - Binary: `C:\Program Files\WindowsApps\OpenAI.Codex_26.1212.5555.0_x64__2p2nqsd0c76g0\app\resources\codex.exe` (`codex-cli 0.178.0-alpha.5`).
  - Default user config (`C:\Users\X\.codex\config.toml`) has `model = "gpt-6.3-astra"`, `approval_policy = "never"`, `sandbox_mode = "danger-full-access"`.
  - Verified via `models_cache.json` and `codex debug prompt-input` + `codex app-server generate-json-schema`:
    - `gpt-6.3-astra` supports reasoning efforts: `low`, `medium`, `high`, `xhigh`, `max`, `ultra` ("Maximum reasoning with automatic task delegation"), and `persistent` ("Keep working on long-running tasks").
    - `persistent_mode` is NOT an independent CLI config key (`unknown configuration field persistent_mode`).
    - Persistent Codex threads (default `codex exec`, omitting `--ephemeral`, resumed via `codex exec resume <SESSION_ID>`) persist conversation state on disk across turns, while `-c model_reasoning_effort="ultra"` enables ultra reasoning + proactive multi-agent delegation.
- **Asset Generation Tooling**: Python `3.11.9` installed with `PIL` (Pillow), `numpy`, `scipy`, `matplotlib` available natively for supersampled 2D sprite rendering and DSP audio synthesis.
- **CJK Fonts on Windows**: `NotoSerifSC-VF.ttf`, `NotoSansSC-VF.ttf`, `msyh.ttc`, `msyhbd.ttc`, `Deng.ttf`, `simhei.ttf` are installed in `C:\Windows\Fonts`.

## Technical Decisions

| Decision | Rationale |
|----------|-----------|
| Target Godot 4.7.2 Forward+/Compatibility 2D renderer with custom GLSL shaders and `WorldEnvironment` HDR glow | Guarantees smooth performance on RTX 5070 and clean windowed/automated screenshot capture for QA gates. |
| Use `SystemFont` (with `Noto Serif SC` / `Noto Sans SC` / `Microsoft YaHei UI` fallback) or bundled open font for bilingual ZH/EN UI | Prevents tofu `□□□` glyph errors on Chinese text while keeping repository clean. |
| Require Astra to include a deterministic automated screenshot & test harness (`tests/run_tests.gd` + `tests/capture_qa_shots.gd`) | Enables Antigravity to execute real headless tests AND visually inspect every screen/state during QA gates rather than guessing from code alone. |

## Issues Encountered

| Issue | Resolution |
|-------|------------|
| `init-session.ps1` blocked by Windows PowerShell ExecutionPolicy | Created `task_plan.md`, `findings.md`, and `progress.md` directly from shipped templates without modifying system ExecutionPolicy. |
| `codex.exe` not in default PATH | Located exact installed WindowsApps binary path and verified `--version`, `exec`, and `exec resume`. |

## Resources

- Godot 4.7.2 console binary: `D:\DevTools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe`
- Godot 4.7.2 GUI binary: `D:\DevTools\Godot\4.7.2\Godot_v4.7.2-stable_win64.exe`
- Codex CLI binary: `C:\Program Files\WindowsApps\OpenAI.Codex_26.1212.5555.0_x64__2p2nqsd0c76g0\app\resources\codex.exe`
- Persistent GPT-6.3-Astra Thread ID (`ultra` reasoning): `01a2840d-2a8a-7603-9aef-b9bb7a83702e`
- Producer specs: `docs/GDD.md`, `docs/ART_AUDIO_SPEC.md`, `docs/MILESTONES.md`

## Visual/Browser Findings

- **QA Gate 1 (`qa_screenshots/assets.png`, `m1_arena_idle.png`, `m1_chrono_aim.png`, `m1_recall_chime.png`, `m1_arena_en.png`, `m1_bell.png`, `m1_catch.png`, `m1_dash.png`)**:
  - Commercial-grade stained-glass/brass sprite craft across all 36 PNGs (especially Grand Horologist rose-window core, Belfry Golem rear amber weakpoint, all 9 relic medallions, and ornate clockface dial).
  - Clean Noto Serif SC / Noto Sans SC rendering in both ZH and EN; zero tofu boxes, zero clipping, clear 2-bounce Chrono Aim preview and Solar Chime feedback.
- **QA Gate 2 (`m2_combat_golem_shield.png`, `m2_relic_draft.png`, `m2_draft_en.png`, `m2_boss_phase1.png`, `m2_boss_phase2.png`, `m2_backstab.png`, `m2_guard_aim.png`, `m2_hand.png`, `m2_all_relics.png`, `m2_cross_cleave.png`)**:
  - 860/860 headless assertions passing (including full input-driven Waves 1–5 live playtest + Endless Waves 6–12 + all 9 relics).
  - Cathedral-framed Relic Draft UI (`reliquary.gd`), Belfry Golem curved shield ricochet optics, and Grand Horologist Phase 2 Fractured Dial look extraordinary.
  - Mandatory M3 polish ticket: clamp stacked additive HDR bloom glare on 9-relic orb clusters and Boss Exposed Core so ornate details never wash out to solid white.
- **QA Gate 3 (`m3_title_zh.png`, `m3_title_en.png`, `m3_settings_en.png`, `m3_combat_hud.png`, `m3_chrono_aim.png`, `m3_recall_chime.png`, `m3_relic_draft.png`, `m3_boss_battle.png`, `m3_pause_menu.png`, `m3_pause_en.png`, `m3_victory_screen.png`, `m3_victory_en.png`, `m3_defeat_zh.png`)**:
  - 1,005/1,005 headless assertions passed; 16-frame Vulkan capture passed; standalone `build/SolsticePendulum.exe` (144 MB) smoke launch passed (`exit 0`).
  - Gate 2 HDR bloom glare ticket cleanly resolved (Boss rose-window core and 9-relic clusters stay sharp and legible). All ZH/EN screens pass typography, contrast, and layout checks with zero defects.
