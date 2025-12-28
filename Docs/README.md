# LoveNote

LoveNote is a super simple iOS app that lets two people send each other hand-drawn doodles that show up in an inbox and, later, in a widget on their Home / Lock Screen.

This repo focuses on building the **core drawing trackpad and inbox**, with Supabase as the backend for storage + realtime sync.

## High-Level Features (v1)

- Home screen with:
  - An **inbox** showing a list of doodles in a single "conversation" (board).
  - A **New Doodle** button.
- Doodle screen with:
  - Full-screen drawing canvas.
  - Color palette (fixed colors).
  - Brush size control.
  - Undo last stroke.
  - Clear canvas.
  - Send button that:
    - Exports the drawing as PNG.
    - Uploads it to Supabase Storage.
    - Creates a `doodles` row in Supabase with metadata.
- Supabase Realtime subscription so both devices see new doodles instantly.
- Planned: WidgetKit extension that displays the latest doodle image (not required for the very first pass, but the codebase should be structured to support it easily).

## Tech Stack

- **Platform:** iOS 17+
- **Language:** Swift 5.x
- **UI:** SwiftUI
- **Drawing:** PencilKit (PKCanvasView) wrapped in SwiftUI
- **Architecture:** MVVM-ish (simple ViewModels, ObservableObjects)
- **Backend:** Supabase
  - Postgres + Realtime (for `doodles`)
  - Storage bucket for PNGs
  - Simple auth (anonymous or magic link TBD; v1 can use a static `conversation_id` for testing)

## Project Goals

- Keep UX extremely simple and delightful.
- Prioritize:
  1. Drawing experience (trackpad).
  2. Saving to Supabase.
  3. Inbox + realtime sync.
  4. Later: pairing, widgets, and polish.

See `ARCHITECTURE.md` and `SUPABASE_SCHEMA.md` for details.


