# HINDERBLOB

A physics-based 2D obstacle course for PC and mobile, made in **Godot 4.3** (GDScript).
Swipe to fling a small blob through a randomly generated course and reach the finish as fast
as you can. Every new game is a new course; play it again to beat your time on that map.

## Getting started

1. Install [Godot 4.3](https://godotengine.org/download) or newer (the standard version, not .NET).
2. Open Godot → **Import** → choose `project.godot` in this folder.
3. Press **F5** (or ▶) to play.

The first time you open the project, Godot imports the sounds and the font (takes a few seconds).

### Exporting to mobile / PC
*Project → Export…* → add Android, iOS, Windows, macOS, Linux or Web.
The project uses the **Compatibility** renderer, so it runs on almost all phones and in the browser.
The screen can be rotated; the UI switches between landscape and portrait automatically.

### Web version
The web build is at <https://larskallerud.github.io/hinderblob/>. Export with the **Web**
preset (single-threaded, so it runs on GitHub Pages and iPhone Safari) and copy
`build/web/*` plus `tools/web/index.service.worker.js` into `hinderblob/` in the Pages repo.
That service worker only removes the old offline cache from earlier versions. Two web fixes are
built in: `TouchInput` (autoload) works around Safari's ever-growing touch indexes, and the
Web preset's head script unlocks sound on the first tap.

## How to play

| | PC | Mobile |
|---|---|---|
| Move / jump | Click, drag and release | Press, swipe and release |
| Direction | The direction you drag | The direction you swipe |
| Power | The length of the drag (max limit) | The length of the swipe |
| Cancel a drag | Right-click | Place a second finger |
| Pause | Esc / P / ⏸ button | ⏸ button |
| Restart | R / ↻ button | ↻ button |
| Fullscreen | F11 | – |

* On the ground (or against a wall) you get a full swipe. In the air you can steer **once** per jump, slightly weaker.
* A swipe you release just before landing is saved and fires as soon as you touch down.
* While you drag, a small arrow shows direction and power (white = full, yellow = air steering).
* The timer starts on your first swipe and shows minutes, seconds and milliseconds.
* Fall off the course? The run restarts from the start of the same map, with the clock reset.
* The blob's eyes follow your cursor (or finger).

## Random courses

Every course is built by `scripts/level/LevelGenerator.gd` from a five-digit **map code** (the
seed, shown as "Bane 48213"). The same code always gives the same course.

* **Spill** (menu) and **Ny bane** (results / pause) make a brand new course.
* **Dagens bane** (menu) opens today's course: the same map for everyone on the same date (UTC).
  Its seed is made from the date, so the course itself works offline. See *Daily course* below.
* **Spill igjen**, **R** and **↻** replay the course you are on.
* In **Rekorder** every recent run has a **Spill** button to play that map again.

A course is a start plateau, 5–9 random sections and a final jump to the finish (about 20–60 s).
The sections are:

| Section | What it is |
|---|---|
| gap | downhill run and a small gap |
| crate | a crate to hop over, then a climb |
| kicker | up a slope, off a ramp and over a big chasm |
| ice_pit | slide into a pit with a moving platform (ice in the Christmas world) |
| split | route choice: bounce pad to a high shortcut (3–4 floating platforms, different every time), or the valley with a spinner, a pendulum and a bounce pad back up |
| hills | 2–4 rolling bumps |
| double_gap | two gaps with a small island between them |
| drop | a cliff straight down, then a bump |
| dip | a dip down and back up |
| steps | a few steps down |
| ice_slide | a smooth slide (ice in the Christmas world) |
| spinner | a rotating bar |
| pendulum | a swinging pendulum |
| conveyor | a conveyor-belt bridge over a pit that pushes you backwards |
| crumble | a bridge of pink tiles that shake and fall when you land on them (they come back) |
| pistons | blocks that shoot up out of a pit, hold and sink again |
| seesaw | a plank over a pit that tips towards the side you're on; stay at one end and you slide off |

The last four are inspired by party-game obstacle courses (conveyors, falling tiles,
punching floors, tipping platforms).

Order, lengths, slopes, gap widths, obstacle speeds/timing and decorations are random within
ranges the CourseBot has checked are beatable. The generator keeps the course from drifting too
far up or down, never repeats a section back to back, and limits how often each appears
(the split appears in about a third of the courses, so they don't all look alike).
Medals are the same on every course: **gold** 10 s or less, **silver** 20 s or less,
**bronze** 30 s or less; slower gives no medal.

There are no checkpoints: if you fall, you start over.

## Coins, shop and worlds

* Courses have **coins** (arcs over gaps, rows on the ground, on high platforms). Roll over them
  to pick them up; the HUD counts them.
* Finishing gives coins too: the ones you picked up + 10 for finishing + medal bonus
  (gold 30, silver 15, bronze 5) + 5 for a new record + 20 for your first finish of the day's
  course. The results screen counts them up and shows what they were for. All amounts are in
  `scripts/Catalog.gd`.
* **Butikk** (shop) sells:
  * **Balls:** coral (free); orange, yellow, light green, dark green, light blue, dark blue,
    purple and pink (40 each); and expensive special balls with effects: ghost 800, lava 1200,
    gold 1500 (shiny), diamond 2000 (sparkles), galaxy 2500 (stars) and rainbow 3000 (changes
    colour all the time).
  * **Worlds:** meadow (free), autumn 250, desert 300 (cactuses, dunes), jungle 400 (palms,
    big trees, ferns) and **Christmas** 500 (snow, ice, snowmen, Christmas trees with lights,
    presents, candy canes and log cabins with smoke from the chimney) and **Storby** / Big city
    1000 (Dubai: a skyline with Burj Khalifa, Imperial Avenue, Burj Al Arab, the Dubai Frame,
    the Museum of the Future, the Emirates Towers, the twisting Cayan Tower and a mosque, desert
    dunes in the gaps; asphalt roads under a concrete kerb that wraps down where the road ends,
    with a yellow edge line and even lane dashes that follow the slopes; green motorway signs,
    camel warning signs, double street lamps, palms and traffic cones).
  * **Trails** (Spor) – the particles behind the ball when it goes fast: **Klassisk** (free,
    in the ball's own colour), **Stjernestøv** / Stardust 300 (twinkling gold sparkles) and
    **Regnbuespor** / Rainbow trail 600. See `scripts/TrailStyle.gd`.
* The chosen world is used in the game *and* on the menu; the chosen ball everywhere. The START
  and MÅL (finish) banners take the ball's colour (the rainbow ball's finish keeps changing).
* Clouds are drawn as puffy cartoon clouds with an outline and a soft shadow, and in the
  Christmas world Santa flies by in his sleigh with three reindeer (Rudolph in front).
  A course looks different in each world but has exactly the same shape and coins.
* **Ice only exists in the Christmas world.** In the other worlds those parts are normal ground.
* Coins, purchases and choices are saved with everything else (`user://hinderblob_save.cfg`,
  section `[wallet]`).

## Daily course

* The orange **Dagens bane** button at the top of the menu opens today's course; the green
  **Spill** under it is the normal game with a new random course every time.
* The daily screen shows three things: the **fastest** time, the **slowest** time (always under
  one minute) and the **map id** (the same for everyone today). There are no usernames: you just
  play, and the game sends your time with an anonymous random id. The server keeps only your
  best time of the day, so a better run replaces your old time and a worse one changes nothing.
* **One-minute limit:** on the daily course, if the clock passes 1:00 you are **out** (the clock
  turns orange at 45 s and red at 55 s). Other courses have no limit.

### Online leaderboard (free, Supabase)

This copy is already connected to a Supabase project (`online_config.cfg`) and the table is
created. To use your own project instead:

1. Create a free project at [supabase.com](https://supabase.com).
2. In the project, open **SQL Editor**, paste `docs/supabase_setup.sql` and run it.
   It creates the `daily_runs` table, keeps each player's best time per day and only allows
   times between 3 and 60 seconds for today's date.
3. In **Project Settings → API** copy the **Project URL** and the **anon public** key into
   `online_config.cfg`:
   ```ini
   [supabase]
   url="https://xxxxxxxx.supabase.co"
   anon_key="eyJ..."
   ```
4. Run the game. Daily times are sent when you finish; the daily screen and the results show
   the list.

The anon key is meant to be public (it only allows what the SQL rules allow), but anybody with
it could send fake times within those rules. That is fine for a fun leaderboard; for a serious
one, check times on a server.

## Sound
No music. A soft wind fades in when a course starts and fades out when you cross the finish
line; there is no wind in the menus.

| Sound | When |
|---|---|
| `jump.wav` | Swipe jumps (synthesised) |
| `boing.ogg` | Bounce pads |
| `impact.ogg` | Landings (louder for harder landings) |
| `yeah.ogg` / `yohoo.ogg` | Shouted at random moments while the blob is flying (at most once per jump) and at the finish |
| `applause.ogg` | At the finish |
| `pop.wav`, `whoosh.wav`, `respawn.wav`, `wind.wav` | Clicks, bounce-pad whoosh, respawn, background wind |

Every sound is played with a **random pitch**, so repeated sounds never sound identical.
The `.ogg` sounds are the project owner's own recordings (silence trimmed from start and end);
the `.wav` sounds are synthesised by `tools/gen_audio.py`.

The SFX and Ambience buses are defined in `default_bus_layout.tres`. Don't add buses from code:
in Godot 4.3 that cuts the Master bus off from the speakers in the web version (silent game).

## Languages

Norwegian (the source text), English, Danish, Swedish, German, Spanish, French, Portuguese
(Brazil), Indonesian, Chinese (Simplified), Japanese, Korean, Hindi, Bengali, Arabic, Urdu and
Hebrew (17 in all). Pick one in
**Innstillinger** (dropdown with flags); the first start uses the phone/PC language if it is
one of these. Arabic, Urdu and Hebrew switch the screens to right-to-left.

* English and Arabic are in `scripts/Localization.gd`; the others are `locale/<code>.json`
  (Norwegian text → translation, same keys). To add a language: copy one of the JSON files,
  translate it, add the code to `LANGUAGES`, `FILE_LANGUAGES` and `FLAGS`, and draw a flag in
  `tools/gen_flags.py`. Keep `%s`/`%d` in the same order – they are filled in that order.
* Fonts: **Poppins** for Latin letters, numbers and Hindi (bundled in `assets/fonts`, nothing is
  downloaded at runtime), with Noto Sans Arabic, Hebrew, Devanagari, Bengali, SC
  (Chinese), JP (Japanese) and KR (Korean) as fallbacks (all SIL Open Font License, see
  `assets/fonts/OFL_*.txt`). The Chinese, Japanese and Korean fonts are cut down to the common
  characters (plus every character the game's texts use) to keep the game small. When Japanese
  is chosen, the Japanese font is tried before the Chinese one so shared characters look right.
* The translations were made with AI help; a native speaker should check them.

## Settings
* **Sound effects** – volume slider for all effects.
* **Background sound** – volume slider for the wind.
* **Language** – a dropdown with flags for the 17 languages above (the game is called
  HINDERBLOB in all of them). By default it follows the device language.

Long screens (shop, settings, records) scroll by dragging anywhere with a finger, and keep
gliding a little after you let go; the scrollbar is wide enough to grab on a phone too.

## Project structure

```
scenes/
  Main.tscn            Root: switches screens with fades, shows overlays
  Game.tscn            Gameplay screen (level + player + camera + HUD)
  Player.tscn          The blob (RigidBody2D)
  MainMenu.tscn  ResultsScreen.tscn  Settings.tscn  Records.tscn  Shop.tscn  DailyScreen.tscn
scripts/
  Player.gd            Ball physics, swipe impulse, air steering, surfaces, bounce pads
  InputController.gd   Mouse and touch → one shared swipe gesture (signals)
  TimerManager.gd      Precise timer (physics steps + interpolated finish line)
  GameManager.gd       Game flow / states, pause, finish, map seeds (autoload)
  SaveManager.gd       Records, medals, history, stats, settings, coins, purchases (autoload, user://)
  Online.gd            Online daily leaderboard via Supabase REST (autoload)
  Catalog.gd           Shop items, prices and coin rewards
  Localization.gd      Norwegian / English / Arabic texts (autoload)
  AudioManager.gd      All sounds + wind, volume buses, random pitch (autoload)
  Game.gd  Main.gd  BlobVisual.gd  AimArrow.gd
  level/               LevelGenerator (random courses, coins), Level, Biome (world colours
                       and decorations), TerrainBlock (grass, soil, pebbles, snow, ice),
                       Coin, BouncePad, MovingPlatform, Spinner, Pendulum, FinishLine,
                       KillZone, Decor, Background, Hills
  ui/                  UITheme + GameStyleBox (the glossy buttons and framed panels),
                       OverlayScreen (ribbon title, fits any screen), Ribbon, StarRow,
                       CoinIcon, CoinPill, BallPreview, BiomePreview, HUD, Shop,
                       DailyScreen, ResultsScreen, menus
docs/    supabase_setup.sql (online leaderboard)
tools/   gen_audio.py (synthesised sounds), gen_flags.py (language flags)
tests/   automated tests (see below)
assets/  audio/*.ogg + *.wav, flags/*.png,
         fonts/Poppins-*.ttf + NotoSans{Arabic,Hebrew,Devanagari,Bengali,SC,JP,KR}.ttf (SIL Open Font License)
locale/  translations (JSON, one file per language)
```

The parts talk to each other through **signals**: `InputController` → `Game` → `Player`;
level events (fall, finish) → `Level` → `Game` → `TimerManager`/`HUD` → `GameManager`
→ `SaveManager`/`AudioManager`/`Main`.

### Adding a section
Write a `_section_<name>()` function in `LevelGenerator.gd` using the drawing helpers
(`_flat`, `_smooth`, `_bezier`, `_gap`, `_set_surface`, `_pad`, …), end it with `_add_test()`,
and add it to `SECTIONS` with a weight. Then run the CourseBot on many seeds to check it.

## Tests

```bash
godot --headless --script tests/test_physics.gd                  # basic ball physics
godot --headless res://tests/TestRunner.tscn                     # full game flow
godot --headless --fixed-fps 120 res://tests/CourseBot.tscn -- 40   # are 40 random courses beatable?
xvfb-run godot --rendering-driver opengl3 res://tests/Screenshots.tscn -- /tmp/shots
python3 tests/mock_supabase.py 8765 &                               # fake leaderboard server
godot --headless res://tests/OnlineTest.tscn -- 8765                # online leaderboard
xvfb-run godot --rendering-driver opengl3 --resolution 540x1200 res://tests/Screenshots.tscn -- /tmp/ui ui 8765
```

* **TestRunner** checks the generator (same seed → same course, different seeds → different
  courses, sensible lengths), then plays through the actual game: menu → swipe (mouse events) →
  fall → restart from the start → pause → finish (wind fades out) → results → map record →
  restart on the same map → slower run (no record) → faster run (new record) → medal limits →
  daily course → new course → settings (volume sliders, voices, language dropdown, Arabic) →
  records → coins and shop (can't buy without coins, buying, equipping, saved to disk) →
  worlds (no ice outside Christmas, same shape and coins in every world, decorations) →
  picking up a coin → daily course one-minute limit (out) → daily finish bonus → daily screen.
  It uses its own save file.
* **OnlineTest** runs the leaderboard code against `tests/mock_supabase.py` (a small fake
  Supabase): wrong key refused, fastest, slowest, best time kept, over a minute refused.
* **CourseBot** builds random courses and, for every section, tries simple swipe strategies
  (angle, power, rhythm, air nudge) until some reach the end of the section. It fails if any
  section of any course cannot be completed. `-- seeds 48213 10077` checks specific maps.

## Ready for later
* **Global leaderboard for all courses:** `SaveManager.submit_run()` is the single place a finished
  run is registered, and `Online.gd` shows how to talk to Supabase.
* **Ghost:** the timer and finish logic are deterministic (fixed physics steps), so a recorded
  sequence of positions per run can be played back.
* **More shop items / worlds:** add an entry to `Catalog.BALLS` (with an optional `special`
  effect drawn in `BlobVisual._draw_special`) or to `Catalog.BIOMES` + `Biome.DATA`.
