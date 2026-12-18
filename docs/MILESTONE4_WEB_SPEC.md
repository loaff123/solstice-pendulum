# Milestone 4 Specification — HTML5 / WebGL2 Click-to-Play Build (SOLSTICE PENDULUM)

**Producer / QA Gatekeeper:** Antigravity  
**Engineer:** GPT-6.3-Astra  

---

## Goal

Produce a fast-loading, visually faithful, zero-error **HTML5 / WebGL2 single-threaded build** (`build/web/index.html` + `build/SolsticePendulum-v1.0.0-web.zip`) of *Solstice Pendulum (《日蚀钟摆》)* engineered for instant **click-to-play** hosting inside an itch.io iframe, while preserving 100% compatibility and zero regressions on the Windows Desktop build.

---

## Required Deliverables

1. **Godot 4.7.2 Single-Threaded Web Export Templates Setup:**
   - Extract `templates/web_nothreads_release.zip` and `templates/web_nothreads_debug.zip` from `D:\DevTools\Godot\downloads\Godot_v4.7.2-stable_export_templates.tpz` into `D:\DevTools\Godot\4.7.2\templates\` (leaving existing Windows templates untouched).
   - Add a `"Web"` export preset in `export_presets.cfg` using `web_nothreads_release.zip` (`variant/thread_support=false` so it works everywhere on itch.io with ZERO `SharedArrayBuffer` / COOP-COEP failure!), `html/canvas_resize_policy=2` (Adaptive), dark abyssal-indigo `#0b0f1a` page background, and a clean custom head include if needed so right-click (`contextmenu`) on the `<canvas>` is suppressed.

2. **Bundled Subsetted CJK + Latin Fonts (`tools/subset_fonts.py` + `assets/fonts/`):**
   - Browser WebAssembly cannot access host OS fonts. Use Python `fontTools` to reproducibly subset the open-source SIL OFL 1.1 `C:\Windows\Fonts\NotoSerifSC-VF.ttf` and `C:\Windows\Fonts\NotoSansSC-VF.ttf` into compact embedded fonts under `assets/fonts/` (`noto_serif_sc.ttf`, `noto_sans_sc.ttf`, target `< 600 KB` each, static or cleanly instanced weights so Godot renders crisp bold/regular glyphs identically across browsers!).
   - Include ALL printable ASCII, digits, Roman numerals, symbols (`×`, `·`, `—`, `→`, `《`, `》`, `…`, `！`, `：`, `，`, `。`, `、`, `%`, `s`), and EVERY unique glyph present in `scripts/autoload/localization.gd` and UI scripts (plus a small safety buffer of common UI numerals/punctuation).
   - Update `Localization` to load these bundled `FontFile` resources as primary fonts (with graceful `SystemFont` fallback if desired) so both Web and portable Windows builds render 100% crisp Chinese & English with ZERO tofu glyphs (`□□□`) on any computer!

3. **GL Compatibility (WebGL2) Renderer & Shader Fidelity:**
   - Configure `rendering/renderer/rendering_method.web="gl_compatibility"` in `project.godot` (keeping Desktop `Forward+` or confirming parity across both).
   - Audit and adapt all 5 custom GLSL shaders (`chrono_screen.gdshader`, `tether_energy.gdshader`, `hit_flash.gdshader`, `shockwave_ring.gdshader`, `title_eclipse.gdshader`) and `WorldEnvironment` Glow so they compile cleanly and look vivid (NOT dark, NOT blown-out white, NOT pink/broken) under BOTH Vulkan Forward+ AND OpenGL3 / WebGL2 GL Compatibility!
   - Verify with `--rendering-driver opengl3` rendered captures in Godot AND inspect them visually!

4. **Web Audio Compression & Browser Autoplay Unlock:**
   - Reduce exported `.pck` audio payload cleanly for fast browser startup (e.g. Godot's native QOA compression `compress/mode=2` in `.wav.import` for the 3 large 35.56s BGM stems and long SFX — verify zero loop-seam pops, exact BGM synchronization, and healthy RMS/peak levels, keeping total `build/SolsticePendulum-v1.0.0-web.zip` compact, ideally `<= 25 MB`!).
   - Ensure browser Web Audio autoplay unlock works seamlessly: on Web (`OS.has_feature("web")`), if audio starts suspended before first user gesture, cleanly unlock/start/resync BGM on first mouse click or keypress without duplicating tracks or throwing errors.
   - Ensure `AudioManager` low-pass filter (`AudioEffectLowPassFilter`) and limiter work cleanly in WebGL/WebAudio without crashes.

5. **Web-Specific UX Polish:**
   - On Title Screen (`title_menu.gd` / `title_screen.gd`), hide or omit the `退出游戏 / Quit` button when `OS.has_feature("web")` (and adjust menu vertical spacing/focus cleanly so keyboard navigation skips it seamlessly!).
   - Ensure right-clicking (`RMB` Snap Recall) on the canvas NEVER triggers the browser context menu (`contextmenu` prevented on canvas).
   - Ensure `ProfileStore` (`user://save.json`) works cleanly on Web IndexedDB without crashing if atomic rename behaves differently on Emscripten FS (provide safe direct-write fallback if `rename_absolute` fails on Web!).

6. **Export Artifacts & Verification:**
   - Export clean Web build to `build/web/index.html` and package `build/SolsticePendulum-v1.0.0-web.zip` with `index.html` directly at the ZIP root (itch.io HTML5 requirement!).
   - Also refresh `build/SolsticePendulum.exe` and `build/SolsticePendulum-v1.0.0-win64.zip` so the Windows release includes the newly embedded subset fonts too.
   - Extend `tests/run_tests.gd` with Web-readiness checks (embedded font glyph coverage check verifying EVERY character in all 91+ ZH & EN localization strings exists in the bundled TTFs, Web-mode Quit button omission check, ProfileStore direct-write fallback test).
   - Run full headless tests (`tests/run_tests.gd`), run `--rendering-driver opengl3` capture verification, visually inspect OpenGL3 Compatibility renders (`qa_screenshots/m4_gl_*.png`), AND append Milestone 4 verification results to `docs/DELIVERY_LOG.md`.

---

## QA Gate 4 Acceptance Criteria (Antigravity Independent Audit)
- [ ] All headless assertions pass (`0` failures, `0` errors, `0` warnings), including 100% bundled-font glyph coverage for every ZH/EN localization string.
- [ ] `build/SolsticePendulum-v1.0.0-web.zip` exists with `index.html` at root, single-threaded (`nothreads`, no SharedArrayBuffer dependency), compact size (`<= 30 MB` target).
- [ ] Antigravity serves `build/web/` over local HTTP and opens it live in **real Chrome (WebGL2)**:
  - Zero console / WASM / WebGL / shader errors.
  - Title Screen renders crisp Chinese & English (zero tofu boxes!), no Quit button in Web mode, animated eclipse orrery runs smoothly.
  - Clicking `开始征程` enters gameplay cleanly, `RMB` does NOT open Chrome context menu, Chrono Aim / Recall / HUD render cleanly with zero visual corruption.
