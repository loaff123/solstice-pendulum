# Findings & Decisions

## Requirements

- Build *Solstice Pendulum* in Godot with custom art, audio and game logic.
- Define the game concept, requirements and acceptance criteria before implementation.
- Review each milestone and fix blocking issues before moving on.

## Research Findings

- **Workspace**: `c:\Users\X\Desktop\NewGame2` started completely empty; initialized as a Git repo.
- **Godot Installation**: `D:\DevTools\Godot\4.7.2\Godot_v4.7.2-stable_win64.exe` and `Godot_v4.7.2-stable_win64_console.exe` (`4.7.2.stable.official.ed1daf0bf`). Export templates (`windows_debug_x86_64.exe`, `windows_release_x86_64.exe`) are already present in `D:\DevTools\Godot\4.7.2\templates\`.
- **Asset Generation Tooling**: Python `3.11.9` installed with `PIL` (Pillow), `numpy`, `scipy`, `matplotlib` available natively for supersampled 2D sprite rendering and DSP audio synthesis.
- **CJK Fonts on Windows**: `NotoSerifSC-VF.ttf`, `NotoSansSC-VF.ttf`, `msyh.ttc`, `msyhbd.ttc`, `Deng.ttf`, `simhei.ttf` are installed in `C:\Windows\Fonts`.

## Technical Decisions

| Decision | Rationale |
|----------|-----------|
| Target Godot 4.7.2 Forward+/Compatibility 2D renderer with custom GLSL shaders and `WorldEnvironment` HDR glow | Guarantees smooth performance on RTX 5070 and clean windowed/automated screenshot capture for QA gates. |
| Use `SystemFont` (with `Noto Serif SC` / `Noto Sans SC` / `Microsoft YaHei UI` fallback) or bundled open font for bilingual ZH/EN UI | Prevents tofu `□□□` glyph errors on Chinese text while keeping repository clean. |
| Use deterministic tests and screenshots (`tests/run_tests.gd` and `tests/capture_qa_shots.gd`) | Check game logic in headless mode and inspect the rendered screens at each milestone. |

## Issues Encountered

| Issue | Resolution |
|-------|------------|
| `init-session.ps1` blocked by Windows PowerShell ExecutionPolicy | Created `task_plan.md`, `findings.md`, and `progress.md` directly from shipped templates without modifying system ExecutionPolicy. |

## Resources

- Godot 4.7.2 console binary: `D:\DevTools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe`
- Godot 4.7.2 GUI binary: `D:\DevTools\Godot\4.7.2\Godot_v4.7.2-stable_win64.exe`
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
