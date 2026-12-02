# Manual Scene Layout Design

## Status

Design validated; fixed-layout migration is implemented. Visual review in the editor and smaller-window checks remain.

## Implementation progress

- Converted the main menu, shop, Star Store, audio settings, gameplay HUD and game-over overlay, and reusable shop/star-pack cards to scene-authored positions.
- Removed runtime sizing/position overrides for those fixed layouts.
- Retained containers only for scrollable, runtime-generated shop items and star packs.
- Godot 4.7.2 headless import and startup checks passed for the project and each migrated screen.
- The open editor still shows diagnostics from its stale in-memory scene/script state; reload the changed files before using its debugger as current validation.

## Understanding

- Make fixed visual elements freely movable and resizable in Godot's 2D scene editor.
- Apply this to all existing screens and reusable visual scenes, not only the main menu.
- Keep visible content authored in scenes; use scripts for runtime behavior, data, and interactions.
- Preserve the current artwork, text, controls, gameplay, audio, save data, and screen behavior.
- Prefer anchored, scene-authored placement that remains usable at different window sizes.
- Keep automatic placement only where runtime-generated, variable-length content requires it.

## Assumptions and constraints

- The game remains local and single-player.
- No new plugin, external service, or noticeable performance cost is introduced.
- Scene editing and preserving current behavior take priority; anchors and minimum sizes should retain usability across window sizes.
- Dynamic scrollable shop lists may retain a layout container for ordering and scrolling. Their reusable card scenes remain editable.
- Algorithms, save handling, and gameplay rules remain in scripts.

## Accepted design

For fixed screen content, replace positioning containers with scene-authored `Control` parents. Define anchors, offsets, and minimum sizes in the `.tscn` files so users can move and resize elements in the 2D editor. Runtime scripts may update dynamic text, visibility, and interactions, but should not reset ordinary editor-authored positions or sizes.

Apply the approach to the main menu, shop, Star Store, audio settings, gameplay HUD and overlays, and reusable visual components. Keep the existing art and behavior; this is a layout-authoring migration, not a visual redesign.

Retain list/scroll containers only for runtime-generated variable-length collections such as shop item cards. Edit the card's internal visual layout in its reusable scene; the list remains responsible for ordering and scrolling copies.

Migrate incrementally: convert the main menu first as a proof, then the shop, Star Store, and settings, then gameplay HUD/overlays and remaining reusable components. For each group, verify scene loading, that an editor-authored position survives runtime startup, and visual usability at the project's normal size and a smaller window size. Prefer anchors and minimum sizes when correcting smaller-window overlap.

## Decision log

| Decision | Alternatives considered | Reason |
|---|---|---|
| Use anchored, scene-authored placement for fixed UI | Keep containers or use absolute pixel positions | Enables direct dragging while retaining some size adaptability. |
| Keep containers for dynamic scrollable lists only | Manually place every runtime-generated item | Preserves variable counts, ordering, and scrolling. |
| Migrate incrementally, starting with the main menu | Rewrite all screens at once | Makes visual and behavior regressions easier to isolate. |
| Preserve existing presentation and runtime behavior | Redesign screens or change game logic | The request is about editability, not gameplay or visual redesign. |
| Keep scripts for behavior, data, and interactions | Remove scripts from scene nodes | Maintains existing gameplay and save behavior. |

## Validation

- Import and load each migrated scene.
- Confirm edited positions and sizes are not overwritten on runtime startup.
- Inspect the normal project window size and a smaller window size.
- Verify buttons, scrolling lists, gameplay HUD, overlays, audio settings, and save behavior remain functional.
