# Parent Garden learning and time controls

The controls from `claude/parent-garden-controls` (954a82b) appear in **For grown-ups → Settings**, alongside the gentle rest reminder. `scripts/ui/family_controls.gd` builds both cards. The interest selector uses the current gardener's work level and actual upcoming activities. It leaves the calendar and morning mail alone.

`PlaytimeGuard` belongs to Main. It counts active play only while the optional daily limit is on, stores time in the current garden and waits for an exploration break before stopping. The parent gate protects extensions. `Main` flushes on suspension, browser focus loss and exit. A session reminder is suppressed if the daily warning covers it.

The limit uses the device's local date and is a household routine aid. A changed device clock, a new garden or another browser can change which time is counted. Interests, limit, counted seconds and extra minutes live under `family.controls.*` in that garden. Family tree visibility and sibling connections are separate device preferences.

Run the normal test suite to exercise `tests/family_controls.gd` with isolated saves. For UI captures use `tools/family_controls_shots.tscn` as described in its script.
