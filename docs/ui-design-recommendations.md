# Star Raiders UI Design Recommendations

## Understanding summary

- Recommend visual and progression improvements for the existing Star Raiders UI; no code changes are included here.
- Preserve the space/metallic sci-fi identity and the current one-button gameplay.
- Keep the main menu, gameplay HUD, shop, and simulated Star Store visually consistent.
- Make post-run rewards and the next player goal easier to understand.
- Keep the design practical for mobile/web as well as desktop.

## Assumptions

- Reuse existing backgrounds, fonts, button textures, and shop preview rather than requiring new art.
- Prefer a focused polish pass over a complete screen rewrite.
- Avoid adding large systems such as daily challenges until the game has more supporting content.

## Recommended design

### 1. Cohesive visual direction

Keep the existing space backgrounds, metal title treatment, and button assets. Establish consistent color roles across screens:

- Cyan for navigation and primary actions.
- Gold for stars, rewards, and progression.
- Red for destructive actions such as Reset.

Use a consistent type hierarchy for display titles, section headings, and body/help text. Keep gameplay HUD labels high-contrast and avoid adding large decorative panels over the action.

On the main menu, make **Play** the most prominent action. Group Shop/Hangar and Settings as secondary choices; move Reset and Quit into Settings/About to shorten the current vertical button stack. Keep the animated shop preview as the visual hero for cosmetic selection.

Use restrained, consistent transitions between the menu, shop, and game. Avoid adding more background motion where it competes with gameplay or text.

### 2. Run-end rewards and next goal

Make the final score the largest element on Game Over and show a **New Best** badge only when the run beats the previous best. Present star totals clearly as collected, spent on a revive, and added to saved progress. The current summary displays total stars and gross stars earned, which can be confusing after a revive deducts stars.

Add one “next goal” line to Game Over and the main menu. Prefer an existing, measurable goal, such as a score milestone or the number of additional stars needed for a selected ship/trail. Show a small progress indicator, but only one goal at a time.

### 3. Mobile and layout notes

- Add a visible touch-friendly Pause control during gameplay. The current pause flow is keyboard-Escape-only, so touch players cannot open it.
- The main menu’s fixed-size controls and dynamic How to Play/Sound buttons make its vertical stack crowded on short screens.
- The Star Store uses a horizontal row of three fixed-width pack cards; use a vertical or horizontally scrollable layout on narrow screens.
- The shop’s preview-plus-list columns should stack or collapse to tabs on narrow screens.

## Suggested order

1. Add the touch Pause control and make narrow-screen layouts usable.
2. Refine the shared visual hierarchy and reduce main-menu clutter.
3. Improve the Game Over summary and add the single next-goal indicator.
4. Tune transitions and decorative motion after the functional hierarchy is clear.

## Risks

- A full cockpit-style reskin could reduce readability if panels and effects become too decorative.
- Showing a next goal requires choosing a single target when multiple cosmetics are available.
- Narrow-screen layout changes should be checked in both portrait and landscape; the project currently uses a 960x540 canvas with expand stretching.

## Decision log

| Decision | Alternatives considered | Reason |
|---|---|---|
| Preserve the current sci-fi look while tightening hierarchy | Replace the visual identity or art assets | Keeps the recognizable style and minimizes art work. |
| Focus progression feedback on Game Over and one next goal | Add a full achievements/daily-challenge screen immediately | Gives each run clearer payoff without requiring a large content system. |
| Prioritize touch pause and narrow layouts | Treat mobile layout as later polish | The pause screen exists but currently has no touch entry point. |
