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
