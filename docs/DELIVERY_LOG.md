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

## Milestone 3 · Phase 4 and Windows export

Reviewed the Producer's `task_plan.md`, three specifications and QA Gate 2 review against approved baseline `09f1b69`. The implementation sequence covers the connected title, settings and run summaries, isolated save tests, glare control, rendered checks, then release export and verification. Producer-owned planning and review files remain read-only.

### Gate 3 handoff

Implementation and local verification are complete. Antigravity owns the QA verdict. The Windows game is ready to launch from [build/SolsticePendulum.exe](../build/SolsticePendulum.exe). The build stays on disk outside version control. No commit or change to the Producer's ignore rules was made.

- The main scene is `scenes/ui/title_screen.tscn`. The animated brass orrery, star chart, sun, eclipse, tether and dust frame a bilingual keyboard and mouse menu. The title reads the best-record plaque from the active profile. A 0.14 s fade on each side of a scene change locks input during the transition.
- Start Run enters Wave 1. Direct Endless starts a fresh run at Wave 6. Continue Endless keeps the campaign's four relics and cumulative stats. The summary clock measures combat time and excludes menus and wave interludes. Score and wave improve independently. The campaign victory increments the victory count once.
- Esc, P or the HUD pause button opens the shared settings panel. It freezes simulation, restores time scale to 1 and filters the music to 950 Hz. Live language, shake and three independent volume controls also work from the title. The enabled shake setting gates camera trauma. Wave 1 move, throw, recall and dash prompts check off and fade. The Wave 2 and later combat captures have no prompts.
- `user://save.json` stores language, Master/BGM/SFX gains, shake, best score, best wave and total victories. Writes use a temporary sibling and rename. Missing or invalid profiles recover with safe defaults. Scripted test trees use memory unless given an explicit test path. The suite created and removed disposable profiles under `qa_screenshots/`. The title capture uses an in-memory best record.
- Reduced stacked HDR highlights, tightened the precision of the boss flash and spaced nearby combat numbers. In the 108 × 108 center crop starting at (586, 306), pixels with all three channels at least 250 fell from 202 to 22 in `m2_all_relics` and from 305 to 25 in `m2_cross_cleave`. The exposed M3 boss shot has 25 such pixels out of 11,664. The eye and its surrounding glass facets remain visible. The firmament import supplies opaque alpha, removing a verbose RGB8 conversion warning on this GPU.

### Verification on Windows

Godot `4.7.2.stable.official.ed1daf0bf`, Forward+ on Vulkan 1.4.357, NVIDIA GeForce RTX 5070. The following PowerShell commands run from the project root.

```powershell
$g = 'D:\DevTools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe'
python -B tools/generate_art.py
python -B tools/generate_audio.py
python -B tools/verify_assets.py
& $g --headless --path . --import
& $g --headless --path . --script res://tests/run_tests.gd
& $g --path . --script res://tests/capture_qa_shots.gd
& $g --path . --script res://tests/capture_qa_shots.gd -- --extended
& $g --path . --quit-after 180
& $g --headless --path . --export-release "Windows Desktop" "build/SolsticePendulum.exe"
```

All commands exited 0. The final headless suite, normal project launch and rendered captures emitted no errors, parser warnings, runtime warnings or leak reports. The suite checked the orphan count after scene teardown. Selected output follows.

```text
PASS  36 unique PNGs, dimensions, color and alpha.
PASS  29 stereo PCM16 WAVs at 44100 Hz, min RMS -25.22 dBFS, max peak 0.84000.
PASS  3 stems, 16 bars at 108 BPM, 1568000 frames each.
Localization · 91 keys per language, Noto Serif SC / Noto Sans SC
  victory at 50.84s · 75 throws · 69 catches · 9 dashes · 74100 points
Mixer · BGM  RMS -22.12 dBFS  peak 0.2300
Mixer · SFX  RMS -12.17 dBFS  peak 0.7943
Mixer · Master  RMS -12.02 dBFS  peak 0.9120
PASS · 1005 assertions, 0 failures
PASS rendered M1 + M2 + M3 sequences, 16 frames
PASS rendered M1 + M2 + M3 sequences, 34 frames
```

- The integration run used real scene transitions, settings interactions, player actions and four drafts through the boss. The resulting victory panel shows 74,100 points, ×6 peak, 69 perfect catches, 16 backstabs and 00:45 combat time. It continued into Endless and tested pause, title return, direct Endless, restart, defeat and retry. Separate campaign checks cover Waves 6–12 including the Wave 10 reprise.
- Checked both localization key sets, live switching, the full eight-field round trip, malformed files, volume drag and mute, record updates, shake, particle shards, inscriptions and 35/55/75 ms hitstop. The audio checks include all eight ascending chimes, menu hover/click, relic confirmation, victory and defeat, synchronized layers, high-chain and boss gains, pause and Chrono low-pass sweeps, and the SFX limiter. The measured ambient/combat/boss loop seam steps were 0.002106, 0.001343 and 0.001373. Bus measurements are from the final headless run and vary with mixer timing.
- Reviewed all nine required 1280 × 720 PNGs at full resolution, plus alternate language, settings and defeat panels. Verified type, card boundaries, HUD, trajectory, backstab text and the exposed rose window. The final default and extended runs returned identical SHA-256 hashes for each required image on this system.

| Render | SHA-256 |
|---|---|
| [m3_title_zh.png](../qa_screenshots/m3_title_zh.png) | `76CC48BFB23C87F4362510010CE7F99E6E124F533361C7B2CAF02F2DFA290BF1` |
| [m3_title_en.png](../qa_screenshots/m3_title_en.png) | `AC43BEB62161598133B0C105FF2D0E49903339F94BA16D9CBDF65EE66AA3B792` |
| [m3_combat_hud.png](../qa_screenshots/m3_combat_hud.png) | `42DB5CBE7C9AC9B591AFA2CDFE20F5E3B9174BC50B63A5B1FF5006803451A3BD` |
| [m3_chrono_aim.png](../qa_screenshots/m3_chrono_aim.png) | `56681240A6753CCD0804CFDF36AA0460856050DDDD1FC8A2AD1D80D313CB48C7` |
| [m3_recall_chime.png](../qa_screenshots/m3_recall_chime.png) | `42A117EF1D0AEB09B487B49553121BC1DB988CA6B05BD4EFD9D2F1B754837F2A` |
| [m3_relic_draft.png](../qa_screenshots/m3_relic_draft.png) | `9C0E66334D999598E0FFE11EF6A4AE4AFC4A65BFFFB2D8E85A2BA53B977EA3D1` |
| [m3_boss_battle.png](../qa_screenshots/m3_boss_battle.png) | `A6BFE9E5E408C337826F549F84FF2781E26C7736561999C732362FA1AE5608F3` |
| [m3_pause_menu.png](../qa_screenshots/m3_pause_menu.png) | `AE364AE7D23E5A93F6DD2CB44B53FED4935BA2D44FB55DD00CF8C9EF6E70578E` |
| [m3_victory_screen.png](../qa_screenshots/m3_victory_screen.png) | `40EA8FE2FF86B5B05574B79CEE55D38858FF694B4FDCB1D433228E824FFFE8F4` |

### Standalone Windows release

`export_presets.cfg` selects the installed Godot 4.7.2 Windows x86_64 release and debug templates in `D:/DevTools/Godot/4.7.2/templates/`, with an embedded pack. The export manifest includes all 36 PNG imports, 29 WAV imports, five shaders and three scenes. Tests, tools, project documents and screenshots are excluded. The single unsigned EXE is **144,065,408 bytes**, SHA-256 `F3BCFCF9AE9585D225D60FFFC5ABCF90518126810DE01BF98F2296454B2013DC`.

- Ran `SolsticePendulum.exe --quit-after 180` from the build directory. Exit 0, zero bytes on stderr, no missing pack, resource, shader, font or audio errors. Log under `qa_screenshots/m3_launch.log`.
- The release template disallows direct scene overrides. A further `--verbose --quit-after 360` test launched the game normally and sent Enter to its own title window. The log confirms that the embedded title, HUD, arena and all five shaders completed loading. Exit 0. See `qa_screenshots/m3_arena_exe.log`.
- Verbose mode alone reports a Windows Vulkan loader registry lookup warning for layer manifests. Rendering and both EXE checks succeeded. No Windows registry or driver settings were changed. Rendering was verified on this machine with its installed CJK fonts. Other machines and independent human playtesting remain outside these local checks.

## Milestone 4 · WebGL2 and portable Windows builds

Phase 8 of the root Solstice plan covers the single-threaded Web export, bundled fonts, compact audio, browser controls and saves, GL visual checks and two release packages. The Producer retains the plan, reviews, live audit and publication.

### Gate 4 handoff · 18 December 2026

**Ready for independent QA.** The HTML5 upload is `build/SolsticePendulum-v1.0.0-web.zip`. The unpacked copy starts at `build/web/index.html` over HTTP. No publication or remote change was made.

#### Packaging and reproduction

- Extracted only `web_nothreads_release.zip` and `web_nothreads_debug.zip` from the existing Godot 4.7.2 TPZ to `D:\DevTools\Godot\4.7.2\templates`. Verified both against the TPZ and rechecked both Windows template hashes unchanged.
- Ran `python tools/subset_fonts.py` in the project environment with Python 3.11 and fontTools 4.62.1. A repeat run produced identical bytes. Static Serif 700 occupies 134,320 bytes and Sans 550 occupies 99,784 bytes. Both contain the full 447-code-point repertoire, including all printable ASCII, UI scripts and spare punctuation. Each build includes the OFL license and uses the two FontFiles without system fallback.
- An intermittent Windows cold import crash occurred while both fonts were being imported. Set `editor/import/use_multiple_threads=false` in this project. Two cold imports and a third cold import during the release build then passed in succession. Runtime simulation remains at 120 Hz.
- Ran `python tools/package_release.py all`. The helper stages only Solstice files under the local ignored `.godot` directory so Godot cannot generate sidecars in neighboring projects. From that clean project it runs the following commands with the installed 4.7.2 console binary, verifies the archives, then copies the results back into `build/`.

```powershell
$g = 'D:\DevTools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe'
& $g --headless --path . --import
& $g --headless --path . --export-release "Web" "build/web/index.html"
& $g --headless --path . --export-release "Windows Desktop" "build/SolsticePendulum.exe"
```

Both exports passed with no warnings or errors. Each manifest contains 36 texture imports, 29 audio imports, 2 font imports, 5 shaders, 3 scene remaps and the license. The manifests exclude tests, tools, project documentation and unrelated projects. Both ZIPs passed CRC and content checks. All 10 Web files are at archive root and match the unpacked copy byte for byte. The 14,901,328-byte pack and the 39,514,754-byte WebAssembly runtime compress into a **24.32 MB** upload with the other files. The runtime matches the single-threaded release template byte for byte. The Windows ZIP includes the existing bilingual control guide, license and verified embedded-pack EXE.

| Local file under `build/` | Bytes | SHA-256 |
| --- | ---: | --- |
| `SolsticePendulum-v1.0.0-web.zip` | 24,321,750 | `0a0fc33f8a1e1f5c929b3f25644da3cd2161ef27c645bb179d36143bce8e4557` |
| `SolsticePendulum-v1.0.0-win64.zip` | 52,090,331 | `135d0366a56e98b75bf0a3f0206abd55168b7e930cb5a2d16dd59a9f71e5017d` |
| `SolsticePendulum.exe` | 124,169,824 | `d7025a7201683ed99b234fa8a7eb39d8599c81c22f7701fd59729c111e484000` |

#### Godot gameplay, audio and rendering

```powershell
& $g --headless --path . --script res://tests/run_tests.gd
& $g --rendering-driver opengl3 --path . --script res://tests/capture_qa_shots.gd
& $g --path . --script res://tests/capture_qa_shots.gd
```

- **PASS · 1,889 assertions, 0 failures.** Exit 0 with no warnings or errors. The suite checked all 91 strings per language, 387 distinct required glyphs per font, keyboard wrapping and hit regions for four Web buttons and five desktop buttons, plus a forced rename failure using real isolated files. The direct Web write succeeded and removed the temporary file. Desktop preserved the previous record when replacement failed. The live campaign reached victory at 74,100 points after 75 throws, 69 catches and 9 dashes. The suite also covered Endless, defeat and retry.
- Godot decoded all 29 sounds. Seventeen longer assets use QOA and twelve short cues retain PCM. All were audible and under the 0.96 peak limit. The three forward loops repeated bit-identically at frame 1,568,000 at 44.1 kHz. Each seam step was below 0.02 and below its track's 99.5th percentile adjacent step. The measured master peak was 0.9120. Explicit stream playback keeps the synchronized score, low-pass filter and SFX limiter in Godot's mixer. Gesture checks cover mouse, keyboard, touch and duplicate starts.

| Stem | Frames | RMS in dBFS | Peak | Loop step |
| --- | ---: | ---: | ---: | ---: |
| Ambient | 1,568,000 | -16.71 | 0.49321 | 0.015595 |
| Combat | 1,568,000 | -17.69 | 0.84045 | 0.010956 |
| Boss | 1,568,000 | -16.19 | 0.61052 | 0.003021 |

- **PASS rendered M4 Web preview, 9 frames** and **PASS rendered M1 + M2 + M3 sequences, 16 frames**. Both renderers completed with HDR 2D on and no shader or runtime diagnostics on the RTX 5070. Forward+ keeps 2× MSAA. Compatibility uses feathered sprites for motes and trajectory dots. The eclipse and Chrono shaders account for GLES display encoding, and the capture harness avoids a second sRGB conversion. A batched tick-mark color count error found in the Web draft drawing path was corrected before the final captures.
- Inspected all nine 1280×720 `qa_screenshots/m4_gl_*.png` images individually, covering the ZH and EN titles, combat, Chrono shield-to-bell preview, recall, draft, pause, exposed nine-relic boss and victory. Compared the title, aim and boss to Vulkan. The Web preview retains legible lettering, a visible teal vignette, crisp amber details and a distinct central eye. Bloom is softer on GL.
- The refreshed `build/SolsticePendulum.exe --quit-after 180` booted under Vulkan Forward+ and exited 0 with empty stderr. Logs are in `qa_screenshots/m4_tests.log`, `m4_gl.log`, `m4_import.log`, `m4_web.log`, `m4_windows.log` and `m4_exe.log`.

#### Local Chrome WebGL2 smoke test

Used an isolated Chrome 159.0.8154.60 headless profile with hardware WebGL2 via ANGLE in a local HTTP iframe. No isolation headers were served. Chrome reported `crossOriginIsolated=false` and `typeof SharedArrayBuffer === "undefined"`. Godot reported single-threaded Emscripten. No console, WASM, shader or WebGL errors were recorded.

- Profiling initially exposed excessive per-frame buffer creation and audio gaps. Retaining the rotating ornament layers, caching unchanged HUD and card artwork and batching small particles removed that bottleneck. A short final 960×540 measurement on this machine observed about 61 animation callbacks per second on the title and 158 in early combat. Frame rates will vary with hardware and scene complexity.
- Checked the indigo loading screen with delayed pack delivery, bilingual four-row title, Start Run, Wave 1, held LMB preview, release, RMB Recall, checked-off hints and pause. The canvas context-menu event was prevented. Adaptive sizing followed a live 960×540 to 1024×640 resize. Also exercised 1280×720. The language choice survived a page reload with IndexedDB available.
- With document activation required, the single AudioContext started suspended at time zero. Both a first click and a first keypress after reload independently moved it to running at 48 kHz. All 60 analyzer readings per gesture were nonzero. Local Chrome captures are under `qa_screenshots/m4_adaptive_*.png` and `m4_chrome_*.png`.

**Next step** is Antigravity's independent Chrome audit under Phase 8 of `task_plan.md`. The iframe checks were local. Hosted itch.io storage policy, CDN behavior and publication remain with the Producer.
