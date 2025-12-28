# Widgets (Planned)

WidgetKit support is planned but not required for the first compile.

## Concept

- A single widget that shows:
  - The **most recent doodle** for the active conversation.
- Two families:
  - Home Screen widget (systemSmall / systemMedium).
  - Lock Screen widget (accessoryRectangular or accessoryInline).

## Data Access Pattern

1. The main app keeps track of the latest doodle.
2. Whenever a new doodle is sent or received:
   - The app downloads its PNG (or reuses the one it just uploaded).
   - Saves it as `latest.png` to a shared App Group container.
   - Saves minimal metadata (e.g., sender, timestamp) in a small JSON file.
   - Calls `WidgetCenter.shared.reloadAllTimelines()`.
3. The widget's `TimelineProvider`:
   - Reads the JSON + PNG from the shared container.
   - Builds a single-entry `Timeline` with `.never` policy.

## App Group

- Define an app group identifier, e.g.:
`group.com.yourcompany.lovenote`

- Both the main app and widget extension must share this group.

This document just defines intent and interface; implementation is deferred until after v1 core is working.


