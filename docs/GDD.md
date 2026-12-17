# Game Design Document — SOLSTICE PENDULUM (《日蚀钟摆》)

**Producer / Creative Director:** Antigravity  
**Lead Implementation Partner (Art, Audio, Code, Godot Engineering):** GPT-6.3-Astra  
**Engine:** Godot `4.7.2-stable` (`D:\DevTools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe`)  
**Workspace Root:** `c:\Users\X\Desktop\NewGame2`

---

## 1. High Concept & Elevator Pitch

**SOLSTICE PENDULUM (《日蚀钟摆》)** is a 2D top-down kinetic tactical arena roguelite set inside an illuminated brass-and-stained-glass Celestial Orrery.

> **One-Sentence Hook:** *Launch a tethered Sun-Pendulum across a living celestial clockface, chain musical ricochets off bronze Sanctuary Bells, and Snap-Recall it violently through enemy backs in bullet-time.*

### Design Pillars
1. **Two-Beat Mastery (Launch → Snap Recall):** Throwing is only half the move. Repositioning so the high-speed returning Pendulum cleaves through enemy shields and clustered packs from behind is the core tactical fantasy.
2. **Musical Kinesthetics:** Every wall bounce, bell chime, and Perfect Catch ascends a live D-minor pentatonic scale layered over an adaptive 3-stem cathedral synth soundtrack.
3. **Illuminated Horology Craft:** Warm burnished antique brass, deep midnight indigo slate, molten solar amber, crimson velvet, turquoise verdigris patina, and cathedral glow—zero sterile untextured neon boxes.
4. **Fair, Readable, Skill-Rewarding Combat:** Crisp enemy telegraphs, generous bullet-time aim and Perfect Catch grace windows, 5 escalating waves ending in a multi-phase boss (**The Grand Horologist**), 9 transformative Horology Relics, plus **Endless Eclipse** mode.

---

## 2. Core Controls & Viewport

- **Base Resolution:** `1280×720`, `stretch/mode = "canvas_items"`, `stretch/aspect = "expand"`, crisp centering.
- **Primary Controls:**
  - `WASD` / Arrow Keys: 8-way responsive movement
  - `Space` / `Shift`: **Phase Dash** (with i-frames + afterimage trail)
  - **Hold `LMB`**: **Chrono Aim** (slows world time + renders 2-bounce dotted ricochet trajectory preview); **Release `LMB`** (or quick tap `LMB`): **Launch Sun-Pendulum**
  - `RMB` / `E`: **Snap Recall** (yank Pendulum directly back toward Bellbearer along live homing vector, cleaving & piercing all enemies)
  - **Perfect Catch Window**: Press `Space` / `RMB` / `E` / `LMB` as the returning Pendulum enters the golden convergence ring around the player
  - `Esc` / `P`: Pause Menu
- **Language Support:** Default **简体中文**, instant runtime switch to **English** (`中文 / EN`) on Title Screen and Pause Menu. Zero missing glyphs (`□□□`) anywhere.

---

## 3. Core Gameplay Mechanics & Tuning Targets

### 3.1 Bellbearer (Player)
- **Max HP:** `5` Porcelain Hearts (plus optional regenerating `Stained Aegis` barrier from Relic).
- **Movement:** Max speed `310 px/s`, acceleration `2400 px/s²`, friction `2600 px/s²`, collision radius `16 px`.
- **Phase Dash:** Distance `175 px`, duration `0.16 s`, invulnerability `0.22 s`, `2` base charges, cooldown `1.10 s` per charge. Leaves 4 fading crimson-gold ghost silhouettes.
- **Invulnerability on Hit:** `0.85 s` post-damage i-frames with crisp visual flicker + brief hitstop (`45 ms`) so player is never combo-melted unfairly.

### 3.2 Sun-Pendulum & Tether System
The Pendulum is always in one of 4 explicit states:
1. **`ORBITING`**: Softly orbits the Bellbearer at `34 px` radius; ready to launch.
2. **`FLYING`**: Launched at `980 px/s` (radius `14 px`, `max_bounces = 4` base).
   - Bounces crisply off circular arena rim, obsidian pillars, Sanctuary Bells, and Belfry Golem front mirror shields.
   - Pierces or damages normal enemies on contact (per-enemy brief hit cooldown `0.12 s` so it doesn't double-hit on the same frame; passes through lightweight Cinder Motes while bouncing off shields/pillars/walls cleanly).
   - Every wall bounce (`+1`), Sanctuary Bell hit (`+2`), or enemy strike (`+1`) advances the **Harmonic Chain** (`1 → 2 → 3 → 4 → 5 → 6 → 8 → 10 → 12`).
   - Damage formula: `base_damage = 24`, scaled by `1.0 + 0.24 * min(chain - 1, 8)`.
3. **`ANCHORED`**: Once remaining bounces reach `0` (or flight exceeds `2.2 s`), the Pendulum embeds in place as a pulsing golden sun beacon for up to `3.2 s` (auto-recalls smoothly after `3.2 s` if the player doesn't trigger Snap Recall earlier).
4. **`RECALLING` (Snap Recall)**:
   - Triggered anytime during `FLYING` or `ANCHORED` via `RMB` or `E`.
   - Flies straight toward the Bellbearer's live position at `1320 px/s`, **piercing ALL enemies and ignoring frontal shields!**
   - Deals **Backstab Recall Crit (`1.65×` damage)**, shatters shields/stance on Belfry Golems, triggers **55 ms hitstop** on crits/kills, emits golden cleave sparks, and vacuums nearby score/essence motes.
   - Destroys enemy crescent projectiles along its path!

### 3.3 Chrono Aim (Bullet-Time)
- Holding `LMB` while a Pendulum is `ORBITING` smoothly eases world time scale to `0.22×` (while mouse aim, UI, and trajectory preview stay 100% real-time responsive).
- **Chrono Focus Gauge:** Max `1.8 s` continuous real-time slow-mo, recharges at `0.75/s` when released, instant `+0.45 s` refund on Perfect Catch.
- **Trajectory Preview:** Casts physics-accurate **2-bounce ricochet raycast** against arena rim, obsidian pillars, Sanctuary Bells, and Belfry Golem shields, rendered as glowing dotted amber sightlines with bounce ring markers.
- **Audio & Visual Cue:** Subtle `BGM` low-pass filter sweep + `chrono_screen.gdshader` warm-teal radial vignette + soft clock-tick pulse.

### 3.4 Perfect Catch → Solar Chime
- When a `RECALLING` Pendulum enters `64 px` of the Bellbearer (roughly a `0.24 s` catch window, visually indicated by a shrinking golden halo ring around the player):
  - Pressing `Space`, `RMB`, `E`, or `LMB` triggers **SOLAR CHIME**:
    - Expanding `155 px` golden shockwave (`shockwave_ring.gdshader`) dealing `20` damage, knocking back enemies, and erasing enemy projectiles inside radius.
    - Refunds `+1` Dash charge and `+0.45 s` Chrono Focus.
    - Empowers next throw within `2.6 s` as **Solar-Charged** (`+35%` speed, `+1` bounce, `+30%` damage, blazing molten particle trail).
    - Plays lush cathedral chime chord + increments Perfect Catch stat.
  - Missing the timing simply returns the Pendulum cleanly to `ORBITING` with zero penalty.

### 3.5 Sanctuary Bells (Interactive Arena Props)
- `3–4` ornate bronze bells mounted on clock angles per wave.
- Struck by a `FLYING` or `RECALLING` Pendulum (`1.5 s` per-bell cooldown):
  - Plays resonant bell toll + animated bell recoil/glow + expanding turquoise-gold acoustic ring (`135 px` radius, `22` damage, `0.95 s` enemy stun).
  - Refills `+2` bounces to the Pendulum and adds `+2` Harmonic Chain!

---

## 4. Arena, Enemies, 5-Wave Campaign & Boss

### 4.1 Circular Celestial Clockface Arena
- Circular playfield (`radius = 460 px`, centered at `(0, 0)` in world space with smooth dynamic camera framing inside `1280×720`—subtle mouse/action camera offset keeping the full dial readable and dramatic!).
- Visual layers from bottom to top:
  1. Abyssal indigo backdrop + drifting golden dust motes
  2. Counter-rotating filigree brass gear rings (`gear_ring_outer.png`, `gear_ring_inner.png`)
  3. Engraved celestial clockface dial (`arena_floor_dial.png`) with brass bezel and Roman numerals `I–XII`
  4. Interactive props (Obsidian Pillars, Sanctuary Bells, Wave-4 sweeping Clock Hand)
  5. Ground telegraphs, tether energy beams, entities, Pendulum, projectiles, particles, floating combat text
  6. Screen-space Chrono Vignette & `WorldEnvironment` HDR Glow/Bloom

### 4.2 Enemy Roster (4 Regular Archetypes)
1. **Cinder Mote (`烬虫`)** — `HP: 24`, `Speed: 138 px/s`, radius `15 px`.
   - Obsidian-and-ember clockwork scarab; approaches in coordinated packs (`3–5`) with a quick short hop lunge when within `110 px`. Shatters into glowing ember shards on multi-bounce hits.
2. **Prism Lancer (`棱镜枪骑`)** — `HP: 56`, `Speed: 95 px/s`, radius `18 px`.
   - Crystalline stained-glass diamond spearman. Halts at medium range, locks a glowing crimson-amber telegraph laser for `0.85 s`, then rockets forward at `620 px/s`. Crashing into a pillar or arena wall **Stuns it for `1.2 s`** (vulnerable glow + `1.35×` damage taken).
3. **Belfry Golem (`钟楼重卫`)** — `HP: 115`, `Speed: 68 px/s`, radius `26 px`.
   - Heavy bronze automaton holding a sweeping **Front Aegis Mirror Shield (`135°` frontal arc)** that rotates smoothly toward the player.
   - **Signature Interaction:** Frontal `FLYING` Pendulum throws clang harmlessly off the shield with bright sparks, metallic clang SFX, and grant a **free ricochet bounce (`+1` chain)**! Players defeat it by throwing past it and triggering **Snap Recall from behind** (cleaving its exposed glowing amber back core) OR stunning it with a nearby **Sanctuary Bell**!
4. **Eclipse Cantor (`蚀影咏者`)** — `HP: 68`, `Speed: 88 px/s`, radius `20 px`.
   - Floating porcelain-and-brass choir mask keeping `230–310 px` distance. Charges a readable glowing sigil ring (`0.75 s` telegraph), then fires a 3-projectile spread of slow crimson **Crescent Orbs** (`225 px/s`). Orbs can be destroyed by Snap Recall cleave or Solar Chime shockwave.

### 4.3 Campaign Progression (5 Waves + Endless Eclipse)
- **Wave 1 — `第一刻 · 晨钟初鸣` (First Chime):** 3 Sanctuary Bells, 0 pillars. Composition: 2 sub-waves of Cinder Motes + 2 Prism Lancers. Displays non-intrusive diegetic control prompts (`WASD 移动`, `按住左键 慢放弹射`, `右键 召回背刺`, `空格 闪避/接球`) that softly check off and fade once performed.
- **Wave 2 — `第二刻 · 镜盾试炼` (Aegis Trial):** 3 Sanctuary Bells, 2 Obsidian Pillars. Introduces **Belfry Golems** + Cinder Motes + Prism Lancers.
- **Wave 3 — `第三刻 · 咏者回廊` (Cantor Choir):** 4 Sanctuary Bells, 3 Obsidian Pillars. Introduces **Eclipse Cantors** + mixed squads.
- **Wave 4 — `第四刻 · 齿轮狂潮` (Clockwork Surge):** 4 Sanctuary Bells, 2 Pillars + slow rotating golden-crimson **Sweep Hand** (telegraphed thin beam rotating slowly around the dial that the player can Phase Dash through!). Elite mixed encounter.
- **Wave 5 — `终刻 · 大时计主宰` (BOSS: THE GRAND HOROLOGIST):**
  - Anchored at arena center (`HP: 680`, radius `54 px`), surrounded by animated gear halo, **3 Sanctuary Bells** on outer clock positions, and **Twin Rotating Mirror Shields** (`2 × 75°` arcs leaving clear gaps + open backstab corridors).
  - **Phase 1 (100%–55% HP):**
    - Pattern A: Sweeping **Minute-Hand Solar Beam** (clear `0.95 s` telegraph line → `2.2 s` rotating sweep, dash-throughable).
    - Pattern B: Radial Crescent Volley (`8` slow orbs with wide dodge lanes).
    - **Armor Break Mechanic:** Ringing all 3 Sanctuary Bells OR landing 3 Snap-Recall Backstabs cracks the Horologist's carapace for `4.0 s` (**Exposed Core**: shields retract, `+50%` damage taken, dramatic gold shimmer!).
  - **Phase 2 (55%–0% HP — "FRACTURED DIAL"):**
    - Dramatic transition: brief `0.8 s` slow-mo gong burst, stained-glass fracture particles, arena ring glows crimson-gold, BGM escalates to full Boss intensity.
    - Patterns accelerate: Alternating **Cross-Dial Twin Sweep**, **Orbital Ring Pulse**, and summons `2 Cinder Motes + 1 Prism Lancer` reinforcements every `12 s` (capped at max 4 adds alive).
    - **Defeat Climax:** Slow-motion shatter cascade, multi-bell chime fanfare, golden shockwave, transition to Victory Screen (unlocking **Endless Eclipse** continuation).
- **Endless Eclipse (`无尽日蚀`):** Accessible from Title Screen (or "Continue into Endless" after Victory). Scales Waves `6, 7, 8...` with escalating enemy counts, periodic Boss reprises every 5th wave, and Relic drafts after every wave.

---

## 5. The 9 Horology Relics (Drafted 1-of-3 After Each Wave)

Every Relic MUST have a distinct bespoke icon (`assets/ui/relic_<id>.png`) and real, verified mechanical implementation:

| ID | Chinese Name | English Name | Gameplay Effect |
|----|--------------|--------------|-----------------|
| `prism_splitter` | 棱镜分身 | Prism Splitter | First wall/bell ricochet per throw spawns a turquoise **Echo Pendulum** (`55%` dmg, `2` bounces) at `+22°` reflection. |
| `quicksilver_tether` | 水银光链 | Quicksilver Tether | Active tether between Bellbearer and flying/anchored Pendulum scorches crossing enemies (`18 DPS` + `25%` slow) with glowing molten arcs. |
| `resonant_chime` | 共鸣圣钟 | Resonant Chime | Solar Chime shockwave radius `+45%`, damage `+18`; every `2` Perfect Catches restores `+1` Porcelain Heart. |
| `gravity_recall` | 引力回响 | Gravity Recall | Snap Recall emits a `165 px` vortex pulling nearby enemies toward the Pendulum's cleave line. |
| `chrono_shard` | 时隙水晶 | Chrono Shard | Chrono Focus max `+50%`, recharge `+60%`; Harmonic Chain `x3+` hits deal `+35%` bonus damage. |
| `twin_pendulum` | 双生钟摆 | Twin Pendulum | Gain a 2nd orbiting Sun-Pendulum (`72%` dmg each); `LMB` launches alternately and `RMB` Snap-Recalls BOTH simultaneously! |
| `vesper_mines` | 暮星雷印 | Vesper Mines | Each wall or bell bounce drops an amber sigil mine (max 6 active) that detonates (`28` AoE dmg) on Snap Recall or Solar Chime. |
| `stained_aegis` | 彩窗圣盾 | Stained Aegis | Gain a regenerating stained-glass barrier (`14 s` recharge, full on wave clear); absorbing a hit prevents HP loss and blasts a free Solar Chime! |
| `overclocked_spring` | 超频发条 | Overclocked Mainspring | Pendulum launch speed `+35%`, `+2` max bounces, Dash cooldown `-25%`. |

---

## 6. Full Game Loop, UI & Persistence

1. **Title Screen (`scenes/ui/title_screen.tscn`):**
   - Live animated Celestial Orrery in background (rotating gears, softly orbiting Sun-Pendulum, drifting golden embers, warm bloom).
   - Stylized serif title **《日蚀钟摆》 / SOLSTICE PENDULUM** with subtle golden filigree divider.
   - Clean buttons: `开始征程 (Start Run)`, `无尽日蚀 (Endless Mode)`, `语言: 中文 / EN`, `音效设置 (Audio & Settings)`, `退出 (Quit)`.
   - Displays Best Score & Best Wave loaded from `user://save.json`.
2. **In-Game HUD (`scenes/ui/hud.tscn`):**
   - Top-left: Porcelain Hearts (`ui_heart_full/empty`), Stained Aegis badge (when owned), Dash charge pips, Chrono Focus slim curved/horizontal bar.
   - Top-center: Ornate Wave banner & remaining enemy indicator (or **Grand Horologist Boss HP Bar** with Phase-2 `55%` notch & Armor Crack progress during Wave 5).
   - Top-right: Score, Live **Harmonic Chain badge** (scales up with punchy spring animation as chain climbs `x2 → x12`), and Pause icon.
   - Bottom-left: Acquired Relic medallion row with crisp hover tooltips.
   - Bottom-center (Wave 1 only, fades out cleanly after completion): Compact diegetic control strip.
3. **Relic Draft Overlay:** 3 tall cathedral-framed cards with glowing hover tilt, icon medallion, title, clear effect summary, and instant click or `1 / 2 / 3` hotkey selection.
4. **Pause & Settings Overlay (`Esc`):** Resume, Restart Run, Master / BGM / SFX sliders (persisted to `user://save.json`), Screen Shake toggle, Language toggle (`中文 / EN`), Back to Title.
5. **Victory / Defeat Summary Overlay:** Run stats (Waves Cleared, Final Score, Peak Harmonic Chain, Perfect Catches, Recall Backstabs, Elapsed Time, New Best badge), buttons for `再来一局 (Play Again)`, `进入无尽日蚀 (Continue Endless)` (on Victory), and `返回主界面 (Title Screen)`.
