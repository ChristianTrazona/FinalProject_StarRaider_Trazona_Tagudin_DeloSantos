# Star Raiders

A 2D one-button space runner made in Godot 4.7 with GDScript. Fly the rocket through asteroid gaps,
collect stars, and spend them in the shop. The difficulty rises smoothly over about 90 seconds.

Team: Christian Jay Trazona, Lovely Jane A. Tagudin, Astro Santos

## How to run
1. Open Godot 4.7 and import `project.godot`.
2. Press F5. The game starts at `scenes/main_menu.tscn`.

## Folder guide
| Folder | What is inside |
|---|---|
| `scenes/` | Screens, reusable UI/effects, audio and progression settings, and scene-authored catalog items |
| `scripts/gameplay/` | `game_manager.gd` (run flow), `player.gd`, `obstacle_spawner.gd`, `obstacle.gd` |
| `scripts/ui/` | `main_menu.gd`, `shop.gd`, `star_store.gd`, `ui.gd` (HUD and Game Over), and the two card scripts |
| `scripts/data/` | Catalog item reading, difficulty math, and progression behavior; editable values live in scenes |
| `scripts/autoload/` | `save_manager.gd` (progress and audio settings) and `audio_manager.gd` (audio buses and UI clicks) |
| `themes/` | `ui_theme.tres`, the shared look of every menu |
| `assets/` | Images (`rocket.png`, `asteroid.png`) |
| `audio/` | Gameplay effects, menu click effect, and separate menu/game music tracks |

## Where to change things
| I want to change... | Open this scene / Inspector |
|---|---|
| How fast or hard the game gets | Select `DifficultyData` in `scenes/main.tscn` |
| Rocket gravity and jump strength | Select the Player node in `scenes/player.tscn` and use the Inspector |
| Prices, names, descriptions, skins, trails, and star packs | Edit the matching item scene under `scenes/catalog/items/`; change category order in `scenes/catalog/catalog_registry.tscn` |
| Score goals, run score awards, revive cost, and starting wallet | Select the `ProgressionSettings` autoload scene at `scenes/settings/progression_settings.tscn` |
| Main-menu buttons and tutorial dialog | `scenes/main_menu.tscn` |
| Audio settings controls | `scenes/audio_settings.tscn` |
| Shop tabs, preview artwork, and animation/layout tuning | `scenes/shop.tscn` and `scenes/ui/shop_preview.tscn` |
| Shop card rarity price bands, quick-buy limit, and colors | Select the Shop node in `scenes/shop.tscn` |
| Purchase celebration | `scenes/ui/purchase_celebration.tscn` |
| Trail colors and prices | Matching trail item scenes under `scenes/catalog/items/trails/` |
| Trail particle-generation behavior | `scripts/gameplay/trail_effect.gd` (restored to the original code-generated effect) |
| Obstacle drift and score-based waves | Select `ObstacleSpawner` in `scenes/main.tscn`; its movement and wave settings are in the Inspector |
| How far apart gaps may be | Select `ObstacleSpawner` in `scenes/main.tscn` and edit `safe_reach_fraction` or `comfortable_tap_interval` |
| Colours and button style | `themes/ui_theme.tres` |
| Shared click and menu music sounds | `scenes/autoload/audio_manager.tscn`; gameplay music and gameplay sound assignments stay in `scenes/main.tscn` |
| Saved music and effects volume | Open Audio Settings from the main menu or pause screen |

## Notes
- The Star Store is simulated. It never takes a real payment and never asks for payment details.
- Progress is saved in `user://savegame.json`. Use Reset Progress on the main menu to start over.
- The game HUD has a touch-friendly Pause button. The menu and Game Over screen show the next 25-point score goal and nearest ship/trail goal; Game Over separates collected stars from revive spending.
- Audio Settings has separate Main Menu Music, Gameplay Music, and Effects sliders; changes are saved automatically.
- The shop and Star Store switch to a single-column layout on narrow screens.
- AI assistance: GitHub Copilot wrote the first version of the code; Claude helped reorganize the project,
  tune the difficulty, and make the placeholder art and sounds. The team reviewed and tested the result.

## Credits
| Asset | Author | License |
|---|---|---|
| `assets/rocket.png`, `assets/asteroid.png` | Generated with AI assistance (Claude) | Free to use and change in this project |
| `assets/space_game_bg.jpg` | Made from the team's "Gemini Generated Image" space picture (dimmed, mirrored so it scrolls without a seam) | In-game scrolling background |
| `assets/asteroid_pillar.png` | Cut from the team's "Jagged Asteroid Spire in Darkness" image (rock slice, resized, with a jagged end added) | Top and bottom asteroid pillars |
| `assets/ships/cruiser.png` | Provided by the team ("Top-Down Battlecruiser With Twin Thrusters"), background removed and engine flames cut off | Default player rocket |
| `assets/ships/striker.png`, `azure.png`, `neon.png`, `violet.png`, `royal.png` | Provided by the team (starfighter images), backgrounds removed and engine flames cut off | Extra rocket models sold in the shop |
| `assets/space_bg.png` | Provided by the team ("Cinematic Nebula Vista with Planetary Horizon") | Used for the main menu, shop and star store backgrounds |
| Thruster trails | Made with Godot particles in `scripts/gameplay/trail_effect.gd` (no pictures) | Shop trails |
| `shaders/metal_text.gdshader` | Written for this project (chrome title text effect) | Title text on the menu, shop and star store |
| `audio/menu_music.wav`, `audio/ui_click.wav` | Generated procedurally with code for this project | Original project audio |
| Godot Engine | Godot contributors | MIT |
