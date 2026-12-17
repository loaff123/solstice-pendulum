# Art, Shader & Audio Specification — SOLSTICE PENDULUM (《日蚀钟摆》)

**Creative Director:** Antigravity  
**Asset & Audio Author:** GPT-6.3-Astra  

---

## 1. Visual Art Direction: "Illuminated Celestial Horology"

Think *Hades* readability × *Hollow Knight* craft × *Monument Valley / Astrea* celestial stained glass.

### Strict Visual Quality Rules (Rejection Triggers)
- **NO raw untextured `ColorRect` / bare polygon placeholders** for gameplay entities, props, or icons.
- **NO generic pitch-black + harsh cyan/magenta programmer-art neon.**
- **NO blurry low-res nearest-upscaled blobs** and **NO broken CJK tofu boxes (`□□□`)**.
- **Strong Figure-Ground Separation:** The arena dial stays calm, dark-slate, and low-contrast (`#111726`–`#24304A`) so the Bellbearer (porcelain ivory + crimson scarf), Sun-Pendulum (radiant molten gold), enemies (high-contrast ember/crimson/bronze silhouettes), and telegraphs pop immediately at a glance!

### Official Color Palette
| Role | Hex Codes | Usage |
|------|-----------|-------|
| Abyssal Indigo Void | `#0B0F1A`, `#12192B` | Outer sanctuary background, dark UI frames |
| Engraved Slate Stone | `#1A2338`, `#25324D` | Clockface dial sectors, subtle stone engraving |
| Burnished Antique Brass | `#8B6224`, `#C99A49`, `#E8C67B` | Gears, dial rim, Roman numerals, bells, golem/boss armor |
| Radiant Solar Gold | `#FFB830`, `#FFE07D`, `#FFF7D6` | Sun-Pendulum, tether beam, Perfect Catch halo, chain sparks |
| Velvet Crimson | `#C93847`, `#F25C66` | Bellbearer scarf, attack telegraphs, Cantor orbs, Boss Phase 2 |
| Verdigris Patina Teal | `#2EBFA8`, `#7BF2E3` | Chrono Slow-Mo accent, Sanctuary Bell waves, Echo Pendulum, Aegis |
| Porcelain Ivory | `#F4EDE0`, `#D9CEBA` | Bellbearer mask/cloak, primary UI typography, Porcelain Hearts |

---

## 2. Procedural Supersampled 2D Asset Pipeline (`tools/generate_art.py`)

Build a reproducible Python script (`tools/generate_art.py` using `Pillow` + `numpy`) that renders all textures at **2×–4× supersampling** with LANCZOS downsampling, directional metallic shading, crisp bevels, radial glow falloffs, and fine clockwork geometry.

### Required Sprite & UI Asset Manifest
All outputs stored cleanly in `assets/sprites/` and `assets/ui/`:

1. **Arena & Environment (`assets/sprites/`):**
   - `arena_floor_dial.png` (`1024×1024`): Circular carved dark-slate celestial dial, concentric brass hairlines, 12 radial hour sectors, engraved brass Roman numerals `I–XII`, ornate beveled outer clock rim, subtle stone texture noise.
   - `gear_ring_outer.png` (`1024×1024` alpha): Delicate antique-brass filigree toothed gear ring for slow background parallax rotation.
   - `gear_ring_inner.png` (`768×768` alpha): Secondary counter-rotating astrolabe filigree ring.
   - `sanctuary_bell.png` (`128×128`): Top-down ornate hammered bronze bell resting on an engraved brass plinth with turquoise patina accents.
   - `pillar_obsidian.png` (`128×128`): Octagonal dark obsidian pillar capped with gilded brass filigree and a tiny stained-glass center jewel.
2. **Player & Weapon (`assets/sprites/`):**
   - `player_bellbearer.png` (`128×128`): Crisp top-down sentinel wearing an ivory porcelain hood/mantle, burnished brass pauldrons, crimson shoulder clasp, and glowing gold core. (Pair in-engine with an animated physics-trailed crimson scarf `Line2D`!)
   - `sun_pendulum.png` (`96×96`): Ornate brass armillary/astrolabe cage enclosing a radiant white-gold sun core.
   - `echo_pendulum.png` (`96×96`): Spectral verdigris-teal variant for Prism Splitter Echo.
   - `vesper_mine.png` (`64×64`): Glowing octagonal amber clockwork sigil mine.
3. **Enemies & Boss (`assets/sprites/`):**
   - `enemy_cinder_mote.png` (`96×96`): Sharp obsidian clockwork scarab with glowing ember carapace cracks & brass pincers.
   - `enemy_prism_lancer.png` (`128×128`): Sleek elongated stained-glass diamond lancer with crimson-gold lance tip and brass fins.
   - `enemy_belfry_golem.png` (`160×160`): Wide armored bronze sentinel with a visibly glowing amber **back core** so players immediately recognize its rear weakpoint!
   - `enemy_belfry_shield.png` (`160×160` arc overlay): Curved polished mirror-brass Aegis shield arc with rune etchings (clearly distinct from the exposed glowing back!).
   - `enemy_eclipse_cantor.png` (`128×128`): Levitating porcelain-ivory mask framed by broken gilded halo rings and crimson jewels.
   - `projectile_crescent.png` (`64×64`): Glowing vermilion-gold crescent moon blade.
   - `boss_horologist_core.png` (`256×256`): Colossal cathedral clockwork centerpiece—stained-glass rose window core, brass clockwork petals, molten central eye.
   - `boss_horologist_ring.png` (`320×320` alpha): Articulated outer gear-ring halo that rotates independently of the core.
   - `boss_mirror_shield.png` (`256×256` arc): Heavy stained-glass & brass orbital shield segment.
4. **UI & Particles (`assets/ui/` & `assets/sprites/`):**
   - **9 Bespoke Relic Icons** (`128×128` each, stained-glass medallion aesthetic): `relic_prism_splitter.png`, `relic_quicksilver_tether.png`, `relic_resonant_chime.png`, `relic_gravity_recall.png`, `relic_chrono_shard.png`, `relic_twin_pendulum.png`, `relic_vesper_mines.png`, `relic_stained_aegis.png`, `relic_overclocked_spring.png`.
   - `ui_heart_full.png` & `ui_heart_empty.png` (`64×64` porcelain-and-gold heart emblem).
   - `ui_aegis_icon.png` (`64×64` turquoise stained-glass shield).
   - `ui_dash_pip.png` (`48×48` golden diamond wing pip).
   - `particle_spark.png`, `particle_shard.png`, `particle_soft_glow.png`, `particle_ring.png` (clean alpha textures for juicy GPU/CPU particles and additive glows).

---

## 3. Custom Godot 4.7.2 GLSL Shaders (`shaders/`)

Must compile cleanly with **zero shader errors/warnings** on Godot 4.7.2:
1. `chrono_screen.gdshader`: Subtle full-screen bullet-time shader (`intensity` uniform `0..1`): gentle cool-teal shadow tint + warm brass highlights, soft radial vignette, faint concentric clock-dial shimmer at screen edges.
2. `tether_energy.gdshader`: Animated flowing golden plasma/chain energy along `Line2D` UV (`energy_boost` uniform intensifies brightness & pulse speed during Snap Recall or Quicksilver Tether).
3. `hit_flash.gdshader`: Crisp controllable metallic white-gold flash (`flash_amount` `0..1`) + optional stun/exposed tint (`tint_color`, `tint_amount`) on enemies and Boss.
4. `shockwave_ring.gdshader`: Expanding stained-glass acoustic ripple ring (`progress` `0..1`, `ring_color`) for Sanctuary Bells, Solar Chime, and Boss Phase transition.

---

## 4. Game Feel & Visual Juice Requirements

- **HDR Bloom (`WorldEnvironment`):** Subtle, tasteful glow (only molten gold cores, sparks, and beams bloom—never washes out UI text!).
- **Hitstop:** `35 ms` on normal heavy kills, `55 ms` on Snap-Recall Backstab Crits / Armor Breaks, `75 ms` on Boss Phase 2 fracture (implemented cleanly via brief unscaled timer without breaking time-scale recovery!).
- **Trauma Camera Shake:** Smooth damped trauma shake with directional kick on Launch, Recall Catch, Shield Clang, and Player Hurt (toggleable in Settings).
- **Floating Combat Numbers:** Crisp pop-up damage numbers (`white-gold` normal, larger pulsing `amber-crimson` with `背刺!` / `CRIT!` on Recall Backstab, `共鸣!` / `CHIME!` on Perfect Catch).
- **Typography:** Load clean CJK + Latin fonts via `SystemFont` (`["Noto Serif SC", "Noto Sans SC", "Microsoft YaHei UI", "Segoe UI"]`) or bundled open font; serif display font for titles/wave headers, crisp sans for HUD/numbers. Verify zero missing glyphs in screenshots!

---

## 5. Audio Design & Procedural Synthesis Pipeline (`tools/generate_audio.py`)

Build a reproducible Python DSP generator (`tools/generate_audio.py` using `numpy` + `scipy`) producing warm, musical, artifact-free **44.1 kHz, 16-bit WAV** files under `assets/audio/`.

### Strict Audio Quality Rules (Verified Programmatically in QA)
- **Zero silent/empty files** (every file RMS > `-42 dBFS`, sensible duration).
- **Zero clipping** (peak sample strictly `<= 0.96`, no harsh square-wave aliasing buzz).
- **Seamless BGM loop boundaries** (all 3 BGM stems have IDENTICAL exact sample count, tempo `108 BPM`, key `D Minor / D Dorian`, crossfaded tail-to-head so loop seam is completely inaudible!).
- **Warm Cathedral Space:** Apply subtle Schroeder/FDN reverb tail to chimes, bells, and organ pads so the sanctuary sounds lush and cohesive.

### Required Audio Asset Manifest (`assets/audio/`)
1. **3 Synchronized Adaptive BGM Stems** (same exact duration, e.g. `17.7778 s` = 8 bars at 108 BPM, played in sync and crossfaded via volume dB):
   - `bgm_layer_ambient.wav`: Warm D-minor cathedral string/glass pad + deep sub-bass drone + gentle antique clock escapement tick. Active everywhere (Title, Relic Draft, Combat).
   - `bgm_layer_combat.wav`: Rhythmic muted frame-drum / clockwork ticks + plucked celesta/harp rhythmic ostinato in D Dorian. Fades in smoothly during Waves 1–4.
   - `bgm_layer_boss.wav`: Majestic pipe-organ chords + deep orchestral timpani + shimmering high brass/bell harmonics. Fades in during Wave 5 Boss & high Harmonic Chains (`x5+`).
2. **8 Pentatonic Ricochet Chimes** (FM tubular bell / vibraphone hybrid with warm harmonic decay):
   - `sfx_chime_0.wav` (`D4`, 293.66 Hz)
   - `sfx_chime_1.wav` (`F4`, 349.23 Hz)
   - `sfx_chime_2.wav` (`G4`, 392.00 Hz)
   - `sfx_chime_3.wav` (`A4`, 440.00 Hz)
   - `sfx_chime_4.wav` (`C5`, 523.25 Hz)
   - `sfx_chime_5.wav` (`D5`, 587.33 Hz)
   - `sfx_chime_6.wav` (`F5`, 698.46 Hz)
   - `sfx_chime_7.wav` (`A5`, 880.00 Hz)
3. **Tactile Gameplay & UI SFX:**
   - `sfx_launch.wav`: Crisp air-snap whoosh + brass release click
   - `sfx_recall_zip.wav`: Rising harmonic whip-pull swoosh
   - `sfx_perfect_catch.wav`: Lush D-minor9 cathedral chime chord + shimmering air burst
   - `sfx_backstab_crit.wav`: Punchy sub-thump + bright crystalline glass shatter
   - `sfx_bell_sanctuary.wav`: Deep bronze sanctuary bell toll with rich overtones
   - `sfx_dash.wav`: Crisp silk-and-wind phase whoosh
   - `sfx_shield_clang.wav`: Sharp resonant bronze mirror ricochet clang
   - `sfx_chrono_enter.wav`: Downward filtered time-warp swell + deep tick
   - `sfx_chrono_exit.wav`: Upward crisp snap back to normal time
   - `sfx_enemy_hit.wav`: Tactile ceramic/stone impact thud
   - `sfx_enemy_shatter.wav`: Musical multi-shard crystalline shatter
   - `sfx_player_hurt.wav`: Low porcelain crack + warning bass thud
   - `sfx_boss_phase.wav`: Dramatic deep cathedral gong + glass fracture roar
   - `sfx_ui_hover.wav`: Subtle antique watch-gear tick
   - `sfx_ui_click.wav`: Crisp warm brass latch click
   - `sfx_relic_pick.wav`: Ascending 3-note golden harp/bell arpeggio
   - `sfx_victory.wav`: Triumphant resonant D-major/Dorian cathedral cadence
   - `sfx_defeat.wav`: Melancholic descending clockwind-down toll

### Godot AudioBus Layout (`default_bus_layout.tres`)
- `Master` (bus 0)
  - `BGM` (bus 1, routed to `Master`): Includes an `AudioEffectLowPassFilter` (bypassed/open at `20000 Hz` normally, smoothly swept down to `~950 Hz` during Chrono Slow-Mo Aim!).
  - `SFX` (bus 2, routed to `Master`): Includes a subtle `AudioEffectLimiter` to guarantee zero digital clipping even during crazy multi-chime chain reactions.
