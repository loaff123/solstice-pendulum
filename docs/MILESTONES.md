# Milestone Breakdown & QA Acceptance Contract — SOLSTICE PENDULUM (《日蚀钟摆》)

**Producer / QA Gatekeeper:** Antigravity  
**Developer / Artist / Sound Designer:** GPT-6.3-Astra  

---

## Ownership & Workspace Boundaries

- **Antigravity owns:** `task_plan.md`, `findings.md`, `progress.md`, `docs/GDD.md`, `docs/ART_AUDIO_SPEC.md`, `docs/MILESTONES.md`, and QA review reports (`docs/QA_REVIEW_M*.md`). Do NOT modify these files.
- **GPT-6.3-Astra owns:** All Godot engineering, scripts, scenes, shaders, resources, asset generators, art PNGs, audio WAVs, tests, export presets, and `docs/DELIVERY_LOG.md` (where Astra summarizes each milestone/fix delivery).
- **Godot Binary for Self-Verification:** `D:\DevTools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe` (and GUI `.exe` for rendered screenshot capture).

---

## Milestone 1: Foundation, Art & Audio Pipeline, and Core Vertical Slice

### Scope Required from Astra
1. **Godot 4.7.2 Project Setup:** `project.godot` (`1280×720`, `canvas_items` + `expand`, clean input map, autoloads such as `GameState`, `AudioManager`, `Localization`, `VfxManager`), `default_bus_layout.tres` (`Master`, `BGM` with LowPassFilter, `SFX` with Limiter).
2. **Full Art Generator & Assets (`tools/generate_art.py`):** Run script to generate ALL sprites, arena dial, gear rings, player, pendulum, enemies, boss, 9 relic medallions, UI icons, and particles per `docs/ART_AUDIO_SPEC.md`.
3. **Full Audio Generator & Assets (`tools/generate_audio.py`):** Run script to generate ALL 3 synchronized BGM stems, 8 pentatonic chimes, and 18 gameplay/UI SFX WAVs per `docs/ART_AUDIO_SPEC.md`.
4. **Custom Shaders (`shaders/`):** Implement all 4 GLSL shaders (`chrono_screen.gdshader`, `tether_energy.gdshader`, `hit_flash.gdshader`, `shockwave_ring.gdshader`) with zero compile errors.
5. **Playable Core Vertical Slice (`scenes/game/arena.tscn` + scripts):**
   - Circular Celestial Clockface Arena with rotating brass parallax gears, `WorldEnvironment` HDR glow, and 3 interactive Sanctuary Bells.
   - Bellbearer movement (`WASD`), Phase Dash (`Space`/`Shift` with i-frames & afterimages), animated crimson scarf trail.
   - Sun-Pendulum full 4-state cycle (`ORBITING` → `FLYING` with physics-accurate wall/bell ricochets & Harmonic Chain → `ANCHORED` → `RECALLING` Snap Recall cleave + `SOLAR CHIME` Perfect Catch!).
   - Hold `LMB` Chrono Aim (`0.22×` time scale, Chrono Focus bar, 2-bounce dotted trajectory raycast preview, `BGM` low-pass filter sweep, `chrono_screen.gdshader`).
   - Core HUD showing Hearts, Dash pips, Chrono Focus, Harmonic Chain badge, Score.
6. **Automated Test & QA Capture Harness:**
   - `tests/run_tests.gd`: Headless unit/integration tests runnable via Godot `--headless --script res://tests/run_tests.gd` (tests ricochet physics, Harmonic Chain scaling, Snap Recall homing/piercing, Perfect Catch window, Sanctuary Bell bounce refill, localization keys).
   - `tests/capture_qa_shots.gd`: Deterministic visual capture script that launches scenes cleanly in Godot and saves PNGs into `qa_screenshots/` (for M1: `m1_arena_idle.png`, `m1_chrono_aim.png`, `m1_recall_chime.png`).

### QA Gate 1 Acceptance Criteria (Antigravity Audit)
- [ ] Zero Godot script parse errors, shader compile errors, or runtime errors in headless and rendered runs.
- [ ] Visual inspection of generated sprites (`arena_floor_dial.png`, `player_bellbearer.png`, `sun_pendulum.png`, enemies, boss, relic medallions) confirms high craft, crisp silhouettes, warm brass/indigo palette—zero raw placeholder slop.
- [ ] Programmatic WAV audit confirms ALL 29 audio files exist, non-empty, RMS healthy, peak <= `0.98`, and 3 BGM stems have identical exact sample length.
- [ ] `tests/run_tests.gd` exits `0` with all assertions passing.
- [ ] Visual inspection of rendered `m1_arena_idle.png`, `m1_chrono_aim.png`, and `m1_recall_chime.png` confirms clear figure-ground contrast, legible trajectory preview, glowing golden tether, visible HUD, and zero CJK tofu glyphs.

---

## Milestone 2: Enemy Roster, 5-Wave Campaign, Grand Horologist Boss & 9 Relics

### Scope Required from Astra
1. **All 4 Regular Enemies:**
   - `Cinder Mote` (pack swarmer + close leap + glass shatter)
   - `Prism Lancer` (telegraph laser + high-speed lunge + wall/pillar crash stun!)
   - `Belfry Golem` (rotating front Aegis Mirror Shield deflecting frontal throws for free ricochet bounces + glowing rear amber core taking Backstab Recall Crit!)
   - `Eclipse Cantor` (kiting mask + telegraphed sigil + 3-spread destructible Crescent Orbs)
2. **5 Distinct Campaign Waves + Endless Eclipse Wave Generator:**
   - Wave 1 (tutorial wave + 3 bells), Wave 2 (2 pillars + Golems), Wave 3 (3 pillars + 4 bells + Cantors), Wave 4 (rotating telegraphed Clock Sweep Hand + elite wave), Wave 5 (**The Grand Horologist** Boss).
   - Smooth wave clear celebration → Relic Draft transition → next wave morph/spawn telegraphing.
3. **Wave 5 Boss — The Grand Horologist:**
   - Colossal multi-part animated centerpiece with Twin Rotating Mirror Shields, Minute-Hand Sweep Beam, Radial Crescent Volleys, 3-Bell / 3-Backstab **Armor Break Exposed Core** window (`+50%` dmg), **Phase 2 (<55% HP)** crimson-gold fracture transition with Cross-Dial Twin Sweep & capped add spawns, Boss HP Bar with Phase-2 notch & armor crack pips, and slow-mo shatter victory finale.
4. **All 9 Horology Relics (`scripts/relics/` or modular registry + Relic Draft UI):**
   - Every single one of the 9 relics from `docs/GDD.md` fully wired into combat gameplay (including `Twin Pendulum` dual orbit/launch/recall, `Prism Splitter` echo orb, `Quicksilver Tether` scorching laser beam, `Gravity Recall` vortex pull, `Vesper Mines` drop & recall detonate, `Stained Aegis` regenerating shield, etc.).
   - Illustrated 3-card Relic Draft overlay (click or `1/2/3` keys) + HUD Relic icon bar with tooltips.
5. **Expanded Automated Tests & M2 QA Screenshots:**
   - Extend `tests/run_tests.gd` to test every enemy mechanic (including Belfry Golem front-block vs rear-recall backstab, Prism Lancer wall-stun, Cantor orb destruction), Boss Phase 1→2 transition + Armor Break, AND all 9 Relics individually!
   - Extend `tests/capture_qa_shots.gd` to capture: `m2_combat_golem_shield.png`, `m2_relic_draft.png`, `m2_boss_phase1.png`, `m2_boss_phase2.png`.

### QA Gate 2 Acceptance Criteria (Antigravity Audit)
- [ ] All 4 enemies, Boss Phases 1–2, and all 9 Relics verified via code inspection + passing headless simulation tests (no stubbed/no-op relics!).
- [ ] Visual inspection of `m2_combat_golem_shield.png`, `m2_relic_draft.png`, `m2_boss_phase1.png`, and `m2_boss_phase2.png` confirms unmistakable enemy silhouettes, readable telegraphs, crisp non-overlapping Relic cards with bespoke icons, clear Boss HP bar, and zero visual glitches.
- [ ] Zero runtime/script/orphan errors during full automated combat simulation.

---

## Milestone 3: Complete Game Loop, Bilingual Polish, Juice & Ship-Readiness

### Scope Required from Astra
1. **Animated Title Screen (`scenes/ui/title_screen.tscn`) as Project Main Scene:**
   - Live animated Celestial Orrery backdrop, refined title typography (**《日蚀钟摆》 · SOLSTICE PENDULUM**), Start Run, Endless Eclipse Mode, Language (`中文 / EN`), Settings, Quit, and Best Record display.
2. **Diegetic Wave-1 Control Prompts, Pause/Settings Menu & End Screens:**
   - Non-intrusive Wave-1 onboarding prompts that smoothly check off on player action.
   - `Esc` Pause Overlay with Resume, Restart, Master/BGM/SFX volume sliders, Screen Shake toggle, `中文 / EN` live language toggle (updates all visible UI immediately!), Return to Title.
   - Victory & Defeat screens with full run stats, persistent `user://save.json` high scores & settings, Play Again, Continue Endless (on Victory), Return to Title.
3. **Final Audio-Visual Juice Pass:**
   - Synchronized 3-layer adaptive BGM (Title/Calm = Ambient; Combat = Ambient+Combat; Boss/High Chain = all 3 layers; Chrono Slow-Mo smoothly sweeps BGM LowPassFilter).
   - Escalating 8-note pentatonic ricochet chimes, hitstop (`35/55/75 ms`), trauma camera shake, floating combat numbers (`背刺!`, `共鸣!`), glass-shard particles, smooth scene fades.
4. **Full End-to-End QA Verification & Windows Export:**
   - Full `tests/run_tests.gd` covering save/load persistence, localization parity (every ZH key has an EN key), full campaign flow (Title → Wave 1 → Relic Draft → Wave 5 Boss → Victory → Endless), and clean exit.
   - `tests/capture_qa_shots.gd` capturing the complete 8-shot visual suite (`m3_title_zh.png`, `m3_title_en.png`, `m3_combat_hud.png`, `m3_chrono_aim.png`, `m3_recall_chime.png`, `m3_relic_draft.png`, `m3_boss_battle.png`, `m3_pause_menu.png`, `m3_victory_screen.png`).
   - Configure `export_presets.cfg` and produce a verified standalone Windows build under `build/SolsticePendulum.exe` (using Godot 4.7.2's installed Windows export templates) + verify the exported `.exe` starts cleanly without missing resources!

### QA Gate 3 Final Ship Acceptance Criteria (Antigravity Audit)
- [ ] Full automated test suite passes `100%` with `0` script errors, `0` parser warnings, `0` null/orphan leaks.
- [ ] Visual inspection of ALL 9 rendered screenshots confirms museum-grade indie polish, crisp Chinese & English typography, zero overlapping/clipped text, vivid figure-ground contrast, and cohesive stained-glass brass aesthetic.
- [ ] Full WAV & bus audit confirms clean audio levels, seamless BGM loop sync, and working low-pass / limiter routing.
- [ ] Standalone Windows export (`build/SolsticePendulum.exe`) exists and launches cleanly, AND opening `project.godot` in Godot 4.7.2 launches cleanly directly to the Title Screen.
