# Scene-First Editing Design

## Status

Implementation complete; visual layout and audible playback still need manual runtime checks.

The catalog, remaining screen/effect scenes, and audio/progression settings are authored in scenes and read through the existing runtime logic.

## Understanding summary

- Make routine visual and content editing possible in Godot's Scene tree and Inspector, without needing to inspect scripts.
- Give each screen and reusable visual/UI component its own editable scene.
- Give every ship, skin, trail, and star pack its own `.tscn` scene.
- Expose gameplay tuning, progression values, audio assignments, and effect settings through scenes and Inspector properties.
- Keep GDScript for runtime behavior, purchases, saves, and gameplay rules; do not remove scripts or add unrelated features.
- Preserve the current look, gameplay, balance, controls, and save data.
- Keep the game local and single-player, avoid external plugins/services, and avoid noticeable performance regressions.

## Assumptions and constraints

- Catalog item scenes are instantiated by the existing shop/store flow, rather than manually placed in the running screen.
- Visible UI is authored in scenes. Scripts may instantiate whole authored scenes for repeated items, but should not build their visible child controls individually.
- Scene-based item properties retain the existing stable IDs used by saved progress.
- Catalog categories and screen visibility remain as they are today; creating scenes for all existing items does not add new shop categories or change what each screen displays.
- The project remains compatible with its current Godot version and existing save files.
- “Everything editable” means visual content, scene structure, and tuning can be changed in the editor; algorithms may remain in scripts.
- The workspace has no Git repository, so implementation must provide a separate project copy for rollback.

## Accepted design

### Scene structure and catalog authoring

Keep the current screen and gameplay scenes as entry points. Convert visible layouts and reusable components—including cards, dialogs, previews, and effects—to authored `.tscn` files. Runtime code may instance these scenes for repeated lists, but it should not construct their visible controls one-by-one.

Create one scene for every ship, skin, trail, and star pack. Each item scene exposes its existing stable ID and relevant properties in the Inspector, such as name, price, unlock requirement, and visual or gameplay references. Design the item's visual nodes in that scene.

Create one central catalog-registry scene with Inspector-editable, ordered item-scene lists grouped by category. Make it available before save validation runs, and have the shop/store, save manager, and gameplay read from this same registry. Screens display only the categories they currently expose; creating scenes for all existing catalog entries does not add new categories.

A reusable authored card scene displays an item and its actions. Scripts handle purchase/unlock rules and saves using properties on the item scenes, not a second hard-coded catalog. IDs remain unchanged and unique within their category; duplicate IDs across categories are valid where the existing save format already separates ownership by category. Adding an item should require creating its scene and adding it to the central registry, not editing catalog logic.

### Inspector settings and data flow

Keep settings with the scene or controller that owns them:

- Player movement settings stay on `Player.tscn`.
- Obstacle properties stay on `Obstacle.tscn`.
- Spawn, wave, and difficulty settings stay on the gameplay controller scene.
- Progression constants move to Inspector-exposed properties on a progression-settings scene.
- Keep the gameplay music player in the gameplay scene. Put the menu music player in the persistent AudioManager scene so the track continues across the main menu, shop, and star store; stop it when gameplay begins.
- Make the shared `AudioManager` an editable scene-based autoload for its existing bus, saved-volume, and shared-effects responsibilities; keep its name and load order compatible with `SaveManager`. It does not own the menu/game music players.
- Reusable visual effects become scenes with their visual settings exposed in the Inspector. The thruster trail keeps its original code-generated particle behavior at the user's request; its colors and trail entries remain scene-authored.

The user-facing audio sliders remain in the audio settings screen. Preserve existing audio buses, saved preferences, and save handling unless a specific reference must change to support scene assignment. Authored scenes supply values and visual nodes; runtime scripts read those values and enforce behavior.

### Migration and rollback

Migrate in small vertical slices:

1. Make a separate copy of the project before implementation.
2. Create the central catalog-registry scene and one representative item scene with an authored shop card; verify early save validation, preview, purchase/equip, and save/load behavior.
3. Migrate the remaining catalog entries, preserving category, IDs, values, and current screen visibility.
4. Convert script-built visible UI into authored screen/component scenes.
5. Expose remaining progression, audio, and effect settings through scenes.
6. Remove obsolete construction code only after its replacement passes checks.

Keep old scenes and paths until replacements are verified. If the result is not wanted, restore the separate project copy rather than relying on version control.

## Validation and acceptance checks

- Open/import all migrated scenes and run editor diagnostics.
- Compare the old and new catalog item counts, category-scoped IDs, prices, unlock conditions, and relevant visual references. Duplicate/empty ID checks apply within each category, not across the whole catalog.
- Browse and preview every catalog category; verify purchase/equip and save/reload.
- Verify current gameplay, controls, balance, pause behavior, and fullscreen/laptop layout remain usable.
- Verify menu/game audio assignment and independent volume controls with a real runtime listening check; headless startup alone cannot prove audible playback.
- Check that missing item scenes, duplicate/empty IDs, or missing required visuals produce clear errors rather than silently disappearing.
- Confirm no noticeable performance regression and no new service or plugin is required.

## Risks

- More scene files can make the project harder to navigate; mitigate with clear folder naming and reusable authored components.
- Moving resources can break scene references; preserve stable paths where practical and migrate incrementally.
- Autoload ordering can break catalog or audio initialization; preserve the `AudioManager` name and ensure the catalog is available before save validation.
- Replacing dynamically assembled UI may subtly change layout or behavior; validate each slice in the editor/runtime before removing its old implementation.
- Static or headless checks cannot fully verify layout, sound, or player experience; retain manual runtime checks for those.

## Decision log

| Decision | Alternatives considered | Reason |
|---|---|---|
| Author all visible screens and reusable components as scenes | Keep some visible UI construction in scripts | Matches the goal of manual visual editing in the Scene editor. |
| Give each ship, skin, trail, and pack its own scene | Keep catalog entries as data resources | The user explicitly prefers one editable scene per item. |
| Keep one central scene-based catalog registry | Let each screen own its own item list | Saves and gameplay also need the catalog before the shop screen is loaded; one registry avoids divergent sources of truth. |
| Keep runtime logic in scripts while exposing content and tuning in scenes | Move nearly all behavior into scene nodes | Preserves maintainable logic and avoids unnecessary scene complexity. |
| Use category-scoped IDs and preserve current category visibility | Require global uniqueness or add newly visible categories | Existing IDs may repeat across categories, and changing visibility would alter behavior. |
| Keep gameplay music scene-local and menu music persistent | Keep both players local to screens or move both into the manager | The menu/shop/store share one continuous track while gameplay retains its own track and audio lifecycle. |
| Restore the original code-generated thruster particle effect | Keep the migrated pre-authored particle-layer implementation | The user preferred the earlier trail behavior; restore its generator while keeping scene-authored trail catalog values. |
| Preserve item IDs and existing values | Replace identifiers or rebalance during migration | Keeps existing saves and gameplay behavior compatible. |
| Migrate incrementally and retain a separate project copy | Replace the project in one pass or rely on Git rollback | Limits risk and makes rollback possible without a Git repository. |
| Use no new plugins or services | Add editor tooling or external configuration | Not needed for the requested local editor workflow. |
