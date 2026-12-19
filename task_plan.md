# Task Plan: Solstice Pendulum (《日蚀钟摆》)

Use this file as the durable roadmap for the task. Create it before complex work and keep it current as phases change.

## Goal

Build *Solstice Pendulum (《日蚀钟摆》)* in Godot 4.7.2. Test the art, audio and gameplay at each milestone and verify both Windows and Web releases.

## Next Step

All phases (1–8) complete. Live click-to-play HTML5 WebGL2 game and Windows release are published and verified on both itch.io and GitHub.

## Current Phase

Phase 8 (Complete)

## Phases

### Phase 1: Creative Pitch, Spec Authoring & Workspace Setup

- [x] Inspect environment (Godot 4.7.2, Python Pillow/NumPy/SciPy, Windows CJK fonts)
- [x] Initialize Git repository and planning files (`task_plan.md`, `findings.md`, `progress.md`)
- [x] Author Producer specs: `docs/GDD.md`, `docs/ART_AUDIO_SPEC.md`, `docs/MILESTONES.md`
- **Status:** complete

### Phase 2: Milestone 1 — Foundation, Art/Audio Pipeline & Core Vertical Slice (QA Gate 1)

- [x] Build the playable prototype and asset pipeline
- [x] Inspect generated art PNGs visually and audit WAV audio files programmatically
- [x] Run Godot 4.7.2 headless tests + render live gameplay screenshots and visually inspect
- [x] Review the build and resolve any blocking issues before approving Gate 1
- **Status:** complete

### Phase 3: Milestone 2 — Enemy Roster, 5 Waves, Grand Horologist Boss & 9 Relics (QA Gate 2)

- [x] Implement the campaign, enemies, boss and relics
- [x] Audit all 4 enemies, Boss phases, 9 relic mechanics, and headless combat simulations
- [x] Capture and visually inspect combat, shield/backstab, Relic Draft, and Boss Wave 5 screenshots
- [x] Review the build and resolve any blocking issues before approving Gate 2
- **Status:** complete

### Phase 4: Milestone 3 — Full Bilingual UI, Game Feel Juice, Adaptive Audio & Polish (QA Gate 3)

- [x] Add the bilingual interface and adaptive soundtrack
- [x] Conduct full visual inspection across Title (ZH/EN), Combat, Chrono-Aim, Recall/Chime, Relics, Boss, Pause, Victory/Defeat
- [x] Audit adaptive 3-layer BGM, musical chimes, save persistence, zero console errors/warnings
- [x] Reject & refine until Ship-Readiness Gate passes cleanly
- **Status:** complete

### Phase 5: Final Verification, Windows Export & Delivery

- [x] Verify the clean Windows export (`build/SolsticePendulum.exe`) and run final regression suite
- [x] Commit final clean repository state and verify zero stray temporary artifacts
- [x] Provide launch instructions and a summary of the QA results
- **Status:** complete

### Phase 6: Publish to GitHub (Repository + Release v1.0.0)

- [x] Prepare `README.md`, `docs/screenshots/`, `build/itch_cover.png`, and `build/SolsticePendulum-v1.0.0-win64.zip`
- [x] Create public GitHub repo `loaff123/solstice-pendulum` and push `main`
- [x] Create GitHub Release `v1.0.0` and upload Windows build ZIP (`70,491,118` bytes)
- **Status:** complete

### Phase 7: Publish to itch.io

- [x] Inspect itch.io authentication / browser access (connected to user's logged-in Chrome via Chrome DevTools MCP after user enabled remote debugging)
- [x] Create and publish public itch.io game page (`https://roguevariable.itch.io/solstice-pendulum`) with bilingual description, Action genre, 6 tags, Windows release download link, and custom dark indigo/brass theme
- [x] Verify live GitHub and itch.io URLs (all HTTP 200)
- **Status:** complete

### Phase 8: Milestone 4 — HTML5 WebGL2 Click-to-Play Build (QA Gate 4 + itch.io HTML5 Update)

- [x] Author Milestone 4 Web HTML5 specification (`docs/MILESTONE4_WEB_SPEC.md`)
- [x] Run QA Gate 4: verify headless tests (1,889/1,889 PASS), OpenGL3 Compatibility visuals, embedded CJK fonts, live Chrome WebGL2 playability (zero console/WebGL errors, zero tofu glyphs, RMB no context menu)
- [x] Publish HTML5 click-to-play build (`html5`, 23.20 MiB) + Windows native build (`win64`, 49.68 MiB) via official `butler` to itch.io & GitHub Release `v1.0.0`, and verify live Run Game iframe on `https://roguevariable.itch.io/solstice-pendulum`
- **Status:** complete

## Key Questions

1. What Godot version and local asset tools are installed?
   - **Resolved:** Godot `4.7.2.stable` at `D:\DevTools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe` (and GUI `.exe`) with Windows debug/release export templates installed. Python 3.11.9 has `PIL`, `numpy`, `scipy`, `matplotlib`. Windows has `NotoSerifSC-VF.ttf`, `NotoSansSC-VF.ttf`, `msyh.ttc`.

## Decisions Made

| Decision | Rationale |
|----------|-----------|
| Game concept: *Solstice Pendulum (《日蚀钟摆》)* — 2D top-down stained-glass clockwork ricochet-and-recall arena roguelite | Unmistakable visual identity, instant 5-second core hook (Launch → Ricochet → Snap Recall → Perfect Catch), deep tactical synergy (Belfry Golem shield backstabs, Sanctuary Bells, 9 relics, Boss phases), naturally musical SFX/BGM, and high visual & automated testability in Godot 4.7.2. |
| Review each milestone independently | Check the implementation against the specifications and report defects before the next milestone. |
| Default language 简体中文 with instant EN toggle + verified CJK font rendering | Matches user's language and eliminates missing-glyph tofu risks via explicit screenshot verification. |

## Errors Encountered

| Error | Attempt | Resolution |
|-------|---------|------------|
| `init-session.ps1` blocked by PowerShell ExecutionPolicy | 1 | Created the planning files manually from the templates without changing the system execution policy. |

## Notes

- Planning and review files include `task_plan.md`, `findings.md`, `progress.md`, and `docs/` spec/review files.
- Implementation files include `project.godot`, `scenes/`, `scripts/`, `shaders/`, `assets/`, `resources/`, `tests/`, `tools/`, `export_presets.cfg`, and `docs/DELIVERY_LOG.md`.
- Every QA gate requires concrete evidence: Godot test execution output + visual inspection of actual rendered PNGs + programmatic WAV audio checks.
