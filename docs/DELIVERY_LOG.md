# Solstice Pendulum · Engineering delivery

## Milestone 1 · Ready for QA Gate 1 · 18 December 2026

The project opens directly into [the arena](../scenes/game/arena.tscn). The full art and audio sets, four shaders, four autoloads, three audio buses, bilingual [HUD](../scenes/ui/hud.tscn), core mechanics and QA harness are in place. The next step is Antigravity’s Gate 1 review under [the Producer roadmap](../task_plan.md), phase 2.

### Play the slice

Run these commands in PowerShell from the directory containing `project.godot`. The import initializes the Godot cache on a fresh checkout.

```powershell
$g = 'D:\DevTools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe'
& $g --headless --path . --import
& $g --path .
```

Move with WASD or the arrows. Dash with Space or Shift. Hold the left mouse button and aim just to the right of the upper bell, then release. After the rim strike, recall with the right mouse button or E. Press Space, E or either mouse button again when the ring converges. A successful catch refunds one dash and 0.45 seconds of focus and charges the next throw for 2.6 seconds. Press L to switch languages, or Esc or P to pause.

The M1 scene is a practice arena with three live Sanctuary Bells. Enemy, shield, projectile, boss and relic artwork is included. Automated tests exercise piercing, knockback, projectile removal, attraction and stun with passive targets in the combat groups. The playable enemy roster, campaign and relic mechanics are scheduled for M2.

### Reproduction and verification

Windows, Godot `4.7.2.stable.official.ed1daf0bf`, Vulkan Forward+ on an RTX 5070, Python 3.11.9, Pillow 12.2.0, NumPy 1.26.4 and SciPy 1.17.1. Both generators ran locally. All commands below exited 0.

```powershell
python -B tools/generate_art.py
python -B tools/generate_audio.py
python -B tools/verify_assets.py
& $g --headless --path . --import
& $g --headless --path . --script res://tests/run_tests.gd
& $g --path . --quit-after 180
& $g --path . --script res://tests/capture_qa_shots.gd -- --extended
& $g --path . --script res://tests/capture_qa_shots.gd
```

Selected output from the final run

```text
PASS  36 unique PNGs, dimensions, color and alpha.
PASS  29 stereo PCM16 WAVs at 44100 Hz, min RMS -25.22 dBFS, max peak 0.84000.
PASS  3 stems, 16 bars at 108 BPM, 1568000 frames each.
PROOF 32 illustrations at native scale in qa_screenshots\assets.png
Changed hashes on regeneration out of 65 assets: 0
Ricochet · 72 two-bounce throws, max preview error 0.000000 px
Localization · 21 keys per language, Noto Serif SC / Noto Sans SC
Mixer · BGM  RMS -21.59 dBFS  peak 0.2698
Mixer · SFX  RMS -12.17 dBFS  peak 0.7943
Mixer · Master  RMS -11.98 dBFS  peak 0.9120
PASS · 288 assertions, 0 failures
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 5070
CAPTURE m1_arena_idle  (1280, 720)  time=2.742  chain=1  score=0
CAPTURE m1_chrono_aim  (1280, 720)  time=3.542  chain=1  score=0
CAPTURE m1_recall_chime  (1280, 720)  time=4.717  chain=4  score=1100
PASS rendered M1 sequence
```

The stems share a one-beat crossfade and exact forward loop points. Maximum adjacent sample differences across the three seams were 0.002106, 0.001343 and 0.001373 for ambient, combat and boss respectively. Measured chime fundamentals were 293.50, 349.25, 392.00, 440.00, 523.25, 587.38, 698.38 and 879.88 Hz. The mixer check played all eight chimes, the bell toll and the catch chord together over the three stems. Its RMS readings vary slightly with buffer timing.

### Visual evidence

The three required frames matched byte for byte on this machine across one extended and two standard runs. The harness uses the arena’s own simulation, event effects, shader clock and live viewport. No shader diagnostics, script errors, runtime warnings or leaks appeared in the final runs.

| Local image | Inspection | SHA-256 prefix |
|---|---|---|
| [Idle](../qa_screenshots/m1_arena_idle.png) | Ivory mask, crimson scarf, orbiting sun, three bells, readable numerals and Chinese HUD | `BD42241018A1A7DE` |
| [Chrono Aim](../qa_screenshots/m1_chrono_aim.png) | 0.22× time, teal vignette and two marked contacts on the upper bell and right rim | `3DBE41ECC821E402` |
| [Solar Chime](../qa_screenshots/m1_recall_chime.png) | Recall filament, sparks, expanded gold ring, ×4 chain and charge indicator | `64FD83230A1F48EA` |

Also inspected the dial, both gear layers, sky, [illustration proof](../qa_screenshots/assets.png), [English HUD](../qa_screenshots/m1_arena_en.png), [bell pulse](../qa_screenshots/m1_bell.png), [catch window](../qa_screenshots/m1_catch.png) and [dash](../qa_screenshots/m1_dash.png). No missing glyphs were visible. The project uses installed system fonts. The captures are local under the existing ignored `qa_screenshots/` directory and can be regenerated with the commands above.

### Tuning decisions

- The idle orbit radius is 34 px. Winding up brings the sun to the 56 px sight ring, shortened at nearby surfaces. The circular rim is 460 px, with the 14 px weapon center hitting at 446 px.
- Recall homes at 1,320 px/s until the final 64 px. It slows inside the halo to give the full 0.24 second catch window. The swept line fades over 0.42 seconds on a perfect catch.
- Bell cooldowns last 1.5 seconds. A muted bell still reflects the shot, spending one bounce with no reward. A ready bell adds two bounces and advances two chain steps. Score increases by 10 times the steps gained times the new chain value. A charged catch following a chain above ×1 adds 250 times the chain. Immediate unchained catches still refund resources.

### Integration notes

The first launch held the synchronized WAV playback objects through shutdown. The audio autoload now stops all voices and leaves the mixer a bounded drain interval at application exit. Both headless and Vulkan launch checks then exited cleanly. Initial captures were too dark because the viewport returns linear RGB half-floats. The capture harness now performs the sRGB transfer before PNG quantization. The first visual review also led to tuning the solar aura, small-sprite filtering and gear brightness.

A close angled launch could miss a bell when recalculating contact from a rounded surface point. A segment now retains its predicted contact. An early catch resolves the remaining sweep before the solar pulse. Both cases have regression tests. The second visual pass moved the catch prompt below players near XII and set a finite end to the badge animation so text settles on screen pixels.

All three design documents were reviewed. PowerShell blocked the planning helpers, so the single existing root plan and its five phase markers were checked directly. No execution policy or Producer document was edited by the implementation team.

## Milestone 2 · Phase 3

Gate 1 baseline `fcf66e8` was checked against the Producer review. The implementation is ready for Antigravity's QA Gate 2 review. Producer approval is pending. The roadmap remains in `task_plan.md` at Phase 3.

### Playable build

The project opens on Wave 1. Move with WASD or arrows, hold and release LMB to aim and fire, then press RMB or E to recall. Catch with LMB, RMB, E or Space inside the gold ring. Space or Shift dashes. The four tutorial prompts check off and fade. L changes language, Esc or P pauses. Click a relic or press 1–3. Press Enter or click on victory to enter Endless Eclipse, or on defeat to retry.

- Four enemies have distinct attack tells, collision radii and counters. The shared ricochet calculation covers bells, pillars, the Golem's 135° shield and the two 75° boss mirrors. The preview uses current shield poses. Each flight step rechecks moving mirrors, so movement after release can change a bank. Close throws resolve the shield before body damage. Dash ghosts now start at 42% opacity and fade.
- Two packs per campaign wave lead into the central boss. Summons announce themselves for 650 ms and repeat the warning if occupied. The fourth wave adds the sweep hand. The boss tracks distinct bells and recall strikes separately. Either route gives four seconds of exposure. At 55% the dial fractures, attacks change, reinforcements arrive every 12 world seconds and the boss stem rises from 67% to full gain. All three stems stay synchronized. Draft and clear play ambient alone.
- The nine relics use independent weapon contacts and shared chain, focus, barrier and collection state. The bilingual draft includes hover, hotkeys and tooltips in the owned strip. Glass fragments grant 10 extra points when collected, including via recall.
- Endless ordinary waves contain the wave number plus nine enemies. Groups stay at seven or fewer. HP increases by 9.5% of base per wave after Wave 5, with a boss every fifth wave. If fewer than three unowned relics remain, repeatable health, power and healing choices fill the empty slots. These are implementation choices for continuing past the nine unique relics.

### Verification on Windows · Godot 4.7.2.stable.official.ed1daf0bf

Commands ran from the project root. All final runs exited 0. Godot import, gameplay launch, simulation and Vulkan captures reported no script, shader, runtime or orphan diagnostics.

```powershell
$g = 'D:\DevTools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe'
python -B tools/generate_art.py
python -B tools/generate_audio.py
python -B tools/verify_assets.py
& $g --headless --path . --import
& $g --headless --path . --script res://tests/run_tests.gd
& $g --path . --script res://tests/capture_qa_shots.gd -- --extended
& $g --path . --script res://tests/capture_qa_shots.gd
& $g --path . --quit-after 300
```

Selected final output

```text
PASS  36 unique PNGs, dimensions, color and alpha.
PASS  29 stereo PCM16 WAVs at 44100 Hz, min RMS -25.22 dBFS, max peak 0.84000.
PASS  3 stems, 16 bars at 108 BPM, 1568000 frames each.
Ricochet · 72 two-bounce throws, max preview error 0.000000 px
Localization · 68 keys per language, Noto Serif SC / Noto Sans SC
Obsidian Pillars · movement and casts · point-blank mirrors
Enemy AI · pack / hop · lance lock / crashes · Aegis / flank · Cantor / Crescents
Horologist · twin optics · sweeping hands · volley · independent breaks · fracture · pulse
Relics · 9 individual powers · shared chains · joint recall · all-nine scene and wave clear
Campaign · 1–5 · victory · Endless 6–12 · reprise · late pool · defeat
Live campaign · movement and weapon inputs only
  Wave 1 at 0.00s · 5 HP · 0 points · []
  Wave 2 at 6.73s · 5 HP · 7505 points · ["chrono_shard"]
  Wave 3 at 19.47s · 5 HP · 25470 points · ["chrono_shard", "gravity_recall"]
  Wave 4 at 30.02s · 5 HP · 40355 points · ["chrono_shard", "gravity_recall", "stained_aegis"]
  Wave 5 at 40.06s · 3 HP · 58380 points · ["chrono_shard", "gravity_recall", "stained_aegis", "resonant_chime"]
  victory at 50.84s · 75 throws · 69 catches · 9 dashes · 74100 points
Mixer · BGM  RMS -21.06 dBFS  peak 0.2539
Mixer · SFX  RMS -12.11 dBFS  peak 0.7943
Mixer · Master  RMS -11.89 dBFS  peak 0.9120
PASS · 860 assertions, 0 failures
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 5070
CAPTURE m2_combat_golem_shield  (1280, 720)  time=0.767  chain=3  score=125
CAPTURE m2_relic_draft  (1280, 720)  time=4.1  chain=1  score=2385
CAPTURE m2_boss_phase1  (1280, 720)  time=5.7  chain=1  score=2445
CAPTURE m2_boss_phase2  (1280, 720)  time=8.417  chain=5  score=2595
PASS rendered M1 + M2 sequences
```

The live player used normal combat actions and draft choices without changing HP or directly damaging enemies. The separate progression test shortened fights with direct damage and protected the stationary player while measuring two reinforcement cycles. It reached Wave 12 through actual transitions, verified the Wave 10 reprise and tested later roster generation through Wave 101. The simulation verifies playability for a fixed seed. Human difficulty and pacing remain for Producer review.

### Render review

Viewed all four required 1280×720 PNGs under `qa_screenshots/`. Reduced the Golem's shield flash to preserve the engraved arc and amber core, separated Phase 2 adds from the bells in the capture, and kept HUD type pixel-aligned while the frames animate. Checked the draft in both languages, backstab and Crescent spread, alternate boss HUD, twin recall, exposed pulse, dash ghosts and victory. The captures stage real actors, shorten the reinforcement wait and render the live scene. The default sequence retains the three M1 frames. The extended run produced 20 frames in total.

| Required PNG | SHA-256, identical in default and extended runs |
|---|---|
| `m2_combat_golem_shield.png` | `DE8B08A9643FDF2F77ED76C38802D334E3CC9B71F6457AEFF7EED746FC9C0456` |
| `m2_relic_draft.png` | `EA795DB4281C5B0EB8CD3E448C99471EC714F2D137CFB0A3213B6A110E9496A4` |
| `m2_boss_phase1.png` | `CF9854F3A3D695FA348BC73D310954E266B3EFFBDA600600631F1CE8705380FA` |
| `m2_boss_phase2.png` | `4F4F30AF8CBEB80D00641D7E820D4CE21F93385C7869305B6E7A846FF0D56EB2` |
