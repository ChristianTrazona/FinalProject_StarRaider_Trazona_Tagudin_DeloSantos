# Responsive UI Design

## Understanding summary

- Improve the shop layout, especially the large unused area below the preview and item list.
- Keep shop controls reachable and make longer item lists scroll.
- Keep the game fullscreen and make its UI adapt to the laptop's available screen size.
- Preserve gameplay proportions and the existing sci-fi visual style.
- Apply responsive behavior across the main menu, shop and store, gameplay HUD and overlays, and audio settings.
- Avoid gameplay changes, new assets, external dependencies, and a new global scaling system unless existing containers cannot meet the requirements.

## Assumptions and constraints

- The supplied screenshots represent the target layout problem.
- Fullscreen remains preferred; UI should reflow and resize rather than uniformly scale.
- Short screens should scroll content rather than clip controls.
- The existing single shop preview viewport remains the only live preview.
- Godot runtime visual validation may be unavailable; script and scene diagnostics remain possible.

## Accepted design

Retain the existing fullscreen setting and canvas stretch configuration. Preserve gameplay proportions and avoid intentional stretching or cropping. Make UI responsiveness depend on the visible viewport width and height.

In the shop, expand the main body and its preview and item-list columns into the available vertical space. Let the preview stage grow, and let the item scroll consume the remaining height in its column. Keep the purchase/navigation buttons and footer in a bottom row outside the expanding body. Retain the stacked layout on narrow screens and allow lists to scroll when space is limited.

Update the existing responsive handlers for the main menu, game HUD and overlays, star store, and audio settings so they account for compact widths and short heights. Prefer existing containers, anchors, and scene-specific sizing behavior. Keep the current controls, visual style, and navigation; add no global scaling system unless the existing scene layouts prove insufficient.

## Validation plan

- Check changed scripts and scenes for diagnostics.
- At compact and wide laptop sizes, verify fullscreen behavior, readable controls, and undistorted gameplay proportions.
- Verify that the shop body uses the available vertical space, its bottom controls remain visible, and the item list scrolls.
- Check that gameplay HUD and pause controls do not overlap and store/settings controls remain usable.
- Run Godot visual tests when a runtime is available.

## Risks

- Container minimum-size negotiation may require visual tuning after a runtime test.
- Screen dimensions and aspect ratios vary; breakpoints should be based on the visible viewport rather than a single laptop model.
- Static diagnostics cannot prove fullscreen appearance or usability.

## Decision log

| Decision | Alternatives considered | Reason |
|---|---|---|
| Adapt layouts responsively across all screens while keeping fullscreen | Change only the shop; uniformly scale all UI; letterbox a fixed 16:9 canvas | The user requested laptop adaptability for the full game. Reflow better preserves readability and uses available space. |
| Expand the shop preview and scrollable list; keep actions at the bottom | Leave content compact; replace the item list with a full-width grid | Directly uses the large empty area without changing the shop's organization. |
| Keep gameplay proportions and existing canvas configuration | Stretch or crop gameplay; change fullscreen mode | Avoids distorting gameplay and preserves the user's fullscreen preference. |
| Prefer existing scene containers and responsive handlers | Add a global scaling framework | Minimizes complexity and keeps behavior aligned with existing scenes. |
