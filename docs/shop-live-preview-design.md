# Shop Live Preview Design

## Understanding summary

- Improve the shop preview so players can see selected ships and trails in motion before buying.
- The shop already displays a static ship and animated trail particles; add a small animated gameplay-style scene.
- Use an isolated `SubViewportContainer` in the existing preview stage.
- Animate a ship, its thruster trail, drifting background stars, and one harmless looping asteroid pair.
- Preview the selected ship or trail with the equipped complementary cosmetics, and show the equipped paint.
- Keep the preview display-only, without gameplay state, collisions, score, sound, purchases, or save changes.

## Assumptions and constraints

- Target desktop, mobile, and web with a small viewport and a single preview instance.
- Reuse existing ship textures, paint material, `TrailEffect`, and shop item catalog.
- Do not assume ship sprite sheets exist; available ships are static PNG assets.
- The preview runs only while the shop scene is active and stops when it closes.
- Preserve existing item selection, preview title/description, and shield preview behavior.
- No external assets, network access, or saved settings are introduced.

## Accepted design

Add a `SubViewportContainer` to the existing `PreviewStage` in `shop.tscn`. The viewport renders a dedicated visual-only preview scene controlled by a small script. Keep the existing preview title and information label outside the viewport.

The preview scene uses the selected ship texture and shared paint shader, with the equipped paint/trail as the complementary loadout. When previewing a trail, keep the equipped ship and paint and apply the selected trail. When previewing a shield, show the equipped loadout with the existing shield-ring visual. Card selection updates the preview immediately; buying or equipping remains the only way to change the saved loadout.

Animate the ship with a subtle bob and tilt, drift a few small background stars, and move one top/bottom asteroid pair across the viewport before looping it back to the right. Attach the existing `TrailEffect` behind the ship. Use visuals only: no collision shapes, player physics, input, scoring, star collection, or audio. Do not instantiate the game manager or the real player controller.

Use the viewport at approximately the current preview-stage size, allowing it to stretch with the shop layout. The single preview updates only while the shop is open and is freed with the scene.

## Validation plan

- Run the project headlessly with Godot if available and open the shop scene in-game.
- Verify model, trail, and shield selections show the correct item with equipped complementary cosmetics.
- Verify the equipped paint appears on ship previews.
- Verify the trail animates behind the ship, stars drift, and the asteroid pair loops without visible popping.
- Verify repeated tab/card changes and purchases do not create extra preview instances or change gameplay/save state.
- Verify leaving the shop stops the preview and check the layout at small and wide window sizes.

## Risks

- SubViewport sizing may need adjustment to preserve visibility on narrow or short screens.
- Existing static ship art has no frame animation; motion is achieved through transforms rather than sprite animation.
- The animated asteroid pair is illustrative only and does not guarantee that its gap matches real-run difficulty.
- Trail particle load should remain small; avoid creating a new preview or effect on every UI refresh.

## Decision log

| Decision | Alternatives considered | Reason |
|---|---|---|
| Use an isolated visual-only SubViewport | Reuse the full player/game scenes; animate the existing panel without a viewport | Provides a mini-game-like view while avoiding gameplay physics, save signals, and unnecessary scene complexity. |
| Reuse PNG ships and `TrailEffect` | Add `AnimatedSprite2D` frames or generate new art | Existing assets are static PNGs and the current trail effect already animates. |
| Preview selected item with equipped complementary cosmetics | Preview only the equipped loadout | Lets players evaluate an item before spending while showing a coherent combination. |
| Keep the simulation harmless and automatic | Add controls, collision handling, or score | The feature is for visual comparison, not another playable mode. |
| Keep one small viewport active only in the shop | Multiple previews or always-on rendering | Limits performance cost and ensures the preview is cleaned up with the shop scene. |
