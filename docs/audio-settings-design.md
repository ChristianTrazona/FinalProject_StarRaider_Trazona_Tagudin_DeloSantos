# Audio Settings and Music Design

## Understanding summary

- Add a reusable Audio Settings panel accessible from the main menu and the in-game pause screen.
- Provide three independent sliders: Gameplay Music, Main Menu Music, and Effects.
- The Effects slider controls UI button clicks, jump, score, and hit sounds together.
- Keep `background_music.wav` for gameplay and add a distinct original menu track.
- Apply slider changes immediately and save them locally for future sessions.
- Remove the old global Sound On/Off toggle; setting one category to zero silences only that category.

## Assumptions and constraints

- All UI buttons use the shared click effect and route through Effects.
- No shared/master music slider and no external audio services.
- New menu music and a short UI click effect are original, local assets.
- Existing saves without audio levels use 100% defaults. Legacy `sound_enabled` will no longer mute all audio.
- The settings and audio system should remain lightweight and preserve the current game flow.

## Accepted design

Create three Godot audio buses—`MenuMusic`, `GameMusic`, and `Effects`—routed to Master. Assign the main-menu track to `MenuMusic`, the existing gameplay track to `GameMusic`, and all click/jump/score/hit players to `Effects`.

Add a small `AudioManager` autoload to apply bus levels and play the shared UI click effect. Persist three independent 0–100 values through `SaveManager`. Each slider updates its bus immediately; a zero value mutes only that bus. Defaults are 100%, preserving current gameplay music's authored player volume. Missing fields in older saves use those defaults; the old global mute flag is ignored.

Build one reusable Audio Settings panel with labeled percentage sliders and a Back button. Instance it in the main menu and gameplay UI. Main-menu Settings opens the panel there; an Audio button on the pause overlay opens the same panel without leaving or unpausing the run. Closing it returns to the prior menu/pause view.

Keep music players scene-local: the menu track starts on the main menu, and the gameplay track starts with the game scene. Changing scenes replaces the track; no crossfade is included. Gameplay music pauses with gameplay. UI and settings remain responsive while the game is paused.

## Validation plan

- Verify each slider changes only its own bus, including at 0% and 100%.
- Verify the Effects slider controls all UI clicks and jump, score, and hit sounds.
- Verify values persist after restarting and older saves load with 100% defaults.
- Verify the correct distinct loop plays on the main menu and gameplay scene.
- Verify Audio Settings opens and closes from both entry points without losing pause state.
- Run Godot editor diagnostics and a runtime listening/layout check.

## Risks

- The new menu loop and click sound need runtime listening to tune loudness and avoid irritating repetition.
- Every interactive button must route its click through the shared effect without double-playing.
- Old saves may contain `sound_enabled=false`; ignoring it is intentional so the removed global toggle does not mute all new audio categories.

## Decision log

| Decision | Alternatives considered | Reason |
|---|---|---|
| Use three independent buses and sliders | One shared music slider; per-player volume controls | Lets players change either track or all effects independently and centralizes routing. |
| Remove the global Sound toggle | Keep it as a mute-all control | The user prefers category sliders; zero on any slider mutes that category only. |
| Include all UI clicks and gameplay SFX on Effects | Separate UI and gameplay effect sliders | Keeps the selected controls simple while covering every requested effect. |
| Reuse one settings panel in the main menu and pause overlay | Separate scene requiring navigation away from the paused game | Preserves the current run and pause state. |
| Keep scene-local music players and omit crossfades | Add a persistent music service with transitions | Keeps the first implementation small; each scene starts its own track. |
| Keep the existing gameplay track and create a distinct menu loop | Reuse the same track or replace the gameplay track | Satisfies the requested menu/game distinction while preserving existing gameplay audio. |
