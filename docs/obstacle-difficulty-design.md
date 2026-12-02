# Obstacle Difficulty Design

## Understanding summary

- Add challenge variety to the existing one-button endless runner.
- Build on the current sinusoidal vertical motion and obstacle reach checks.
- Add short waves that alternate gap positions and briefly tighten obstacle spacing.
- Increase drift and wave frequency continuously with score.
- Keep the existing time-based speed and gap-size ramp.
- Do not rotate obstacle pairs, change controls, add save data, or add UI.

## Assumptions and constraints

- Keep the feature lightweight for desktop, mobile, and web.
- Keep wave and movement values adjustable in the existing Inspector workflow.
- Fairness means each gap transition accounts for the actual pair spacing, player reach, edge margins, and moving-pair reserves.
- Randomness may make patterns demanding, but must not bypass reach limits.
- Initial values are playtest defaults, not final balance targets.

## Accepted design

Keep obstacle scheduling in `ObstacleSpawner`. Continue using the current predictable sinusoidal motion, but interpolate its amplitude and frequency with score rather than changing them in abrupt score steps. Retain the current cadence for which pairs move.

At score 30, allow the spawner to start a three-pair wave. Within a wave, alternate requested gap positions and shorten pair spacing by no more than 15%. Increase wave frequency smoothly with score, targeting roughly one wave per ten pairs near unlock and one per four pairs by score 100. Outside a wave, retain the normal spacing.

For each new pair, calculate the reachable gap shift using the actual selected spacing and the existing physics/reach model. Reserve room for the previous and current pair movement, and preserve the screen edge margins. If the planned shift cannot fit safely, reduce the shift; if burst spacing still cannot support the transition, use normal spacing. A wave must not force a gap center outside the safe reachable interval.

Reset wave state at the beginning of a new run. Pausing, resuming, or reviving should preserve the current wave and its remaining pairs. Preserve existing star placement, collision behavior, scoring, and the time-based difficulty ramp.

## Initial Inspector-adjustable defaults

- Drift starts at score 25, beginning at about 16 px amplitude, and rises smoothly to about 32 px by score 100.
- Wave sequences contain 3 pairs and unlock at score 30.
- Average wave interval decreases from about 10 pairs at score 30 to about 4 pairs by score 100.
- Wave spacing is shortened by at most 15%, subject to the reach check.
- Drift frequency and all score ranges, wave length, interval/frequency, and spacing limits remain tunable.

## Validation plan

- Load the project headlessly with Godot if the executable is available.
- Play-test early, middle, and late scores: no waves at run start, increasingly common waves later, and normal spacing restored after each sequence.
- Verify gaps are reachable at the shortest burst interval and largest drift reserve.
- Verify stars are still collected once and pause/revive do not reset or skip wave state.
- Review the design in playtesting and tune the exported defaults if the challenge feels too abrupt or too easy.

## Risks

- Shorter spacing reduces the time available to move between gaps; the reach calculation must use the selected spacing, not the normal interval.
- Score can jump when a bonus star is collected, so score-scaled settings may rise in steps of one or three points even when their mapping is continuous.
- The proposed late-run cadence may be too frequent; all values are adjustable for playtesting.

## Decision log

| Decision | Alternatives considered | Reason |
|---|---|---|
| Use a score-scaled controller | Fixed score tiers; increasing random chance without a pacing controller | Matches the requested continuous scaling while allowing an adjustable late-run cadence. |
| Mix alternating-gap waves with brief bursts | Gap shifts only; bursts only | Adds pattern variety while retaining both behaviors the player asked about. |
| Keep vertical motion sinusoidal and capped | Random per-frame movement; rotating the entire obstacle pair | Predictable motion is easier to read; rotating the pair would rotate the gap and collision geometry. |
| Use a three-pair sequence and bounded spacing reduction | Longer waves; unrestricted spacing reduction | Keeps waves short and ensures actual obstacle spacing can be included in the existing reach check. |
| Preserve the current time ramp, controls, saves, and UI | Replace the difficulty system or add new progression/UI | Limits scope to obstacle behavior and avoids unrelated changes. |
